//! Checks `spatial::ray_query` against hand-computed hits and separate
//! searches that test every triangle or shape. Shape hits are also compared
//! with `bvh_ray`. Every test builds its scenes on the GPU.
//!
//! If the selected adapter lacks ray queries, the tests print `SKIP` and
//! return successfully without checking any rays. Run with `--nocapture`
//! to see the adapter and any skip messages.

mod common;

use common::{dispatch, link_fixture, read_words};
use wgpu::{AccelerationStructureFlags as BuildFlags, BufferUsages, util::DeviceExt};

type Triangle = [[f32; 3]; 3];
/// Maps mesh coordinates to world coordinates using three rows of four
/// numbers. The last number in each row gives the translation on that axis.
type Transform = [f32; 12];

/// Leaves the mesh in its original position, orientation and size.
const IDENTITY: Transform = [1., 0., 0., 0., 0., 1., 0., 0., 0., 0., 1., 0.];
/// Rotates the mesh 90 degrees about the z-axis, then adds 3 to x.
const TURNED: Transform = [0., -1., 0., 3., 1., 0., 0., 0., 0., 0., 1., 0.];
/// Negates x and scales y by 1.5, then shifts the mesh by `(-3, 0.5, 0)`.
const MIRRORED: Transform = [-1., 0., 0., -3., 0., 1.5, 0., 0.5, 0., 0., 1., 0.];

/// A ray and the range of `t` to search along `origin + t * direction`.
#[derive(Clone, Copy)]
struct Ray {
    origin: [f32; 3],
    t_min: f32,
    direction: [f32; 3],
    t_max: f32,
}

/// One ray's result, decoded from the output of either shader entry point.
#[derive(Debug, Clone, Copy, PartialEq)]
struct Found {
    weights: [f32; 3],
    t: f32,
    hit: bool,
    front: bool,
    ids: [u32; 4],
    near_ties: u32,
    /// The result of `trace_any` for a ray query. The separate triangle
    /// search uses its own hit flag here.
    blocked: bool,
}

/// The minimum and maximum corner of a bounding box.
type Bounds = [[f32; 3]; 2];

/// Groups of triangles or of bounding boxes. A group's position in the list
/// gives its geometry index.
enum Mesh {
    Triangles(Vec<Vec<Triangle>>),
    Boxes(Vec<Vec<Bounds>>),
}

/// The buffers and sizes that describe a mesh to wgpu, one pair per group.
enum MeshInput {
    Triangles(Vec<(wgpu::BlasTriangleGeometrySizeDescriptor, wgpu::Buffer)>),
    Boxes(Vec<(wgpu::BlasAABBGeometrySizeDescriptor, wgpu::Buffer)>),
}

/// One copy of a mesh in the scene, with its own transform and custom data.
struct Instance {
    mesh: usize,
    transform: Transform,
    data: u32,
    /// Rays reach the instance unless this is zero.
    mask: u8,
    /// Marks the instance opaque or non-opaque. The library must give the
    /// same results either way.
    opaque: bool,
}

/// The device and shaders shared by every way of searching a scene.
struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    shader: wgpu::ShaderModule,
    shapes: wgpu::ShaderModule,
}

impl Gpu {
    /// Opens a device and loads the test shader. Returns `None` if the
    /// selected adapter lacks ray queries. Failing to find an adapter or
    /// open the device fails the test.
    fn new() -> Option<Self> {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        // On systems with multiple GPUs, `WGPU_POWER_PREF` lets the caller
        // request a low-power or high-performance adapter.
        let options = wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::from_env().unwrap_or_default(),
            ..Default::default()
        };
        let adapter = pollster::block_on(instance.request_adapter(&options)).unwrap();
        println!("GPU: {:?}", adapter.get_info());
        let features = wgpu::Features::EXPERIMENTAL_RAY_QUERY;
        if !adapter.features().contains(features) {
            println!("SKIP: the adapter does not support ray queries");
            return None;
        }
        let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
            required_features: features,
            required_limits:
                wgpu::Limits::default().using_minimum_supported_acceleration_structure_values(),
            // SAFETY: The tests opt into wgpu's experimental features, which
            // may contain bugs, and run only the shaders supplied here.
            experimental_features: unsafe { wgpu::ExperimentalFeatures::enabled() },
            ..Default::default()
        }))
        .unwrap();
        let load = |fixture| {
            device.create_shader_module(wgpu::ShaderModuleDescriptor {
                label: Some(fixture),
                source: wgpu::ShaderSource::Wgsl(link_fixture(fixture, false).into()),
            })
        };
        let shader = load("ray_query");
        let shapes = load("ray_query_shapes");
        Some(Self {
            device,
            queue,
            shader,
            shapes,
        })
    }

    /// Builds a scene by placing each instance of a mesh at its specified
    /// transform.
    fn scene(&self, meshes: &[Mesh], instances: &[Instance]) -> wgpu::Tlas {
        // Give each group its own buffer. Leaving the opaque flag unset
        // lets each instance choose whether its geometry is opaque.
        let flags = wgpu::AccelerationStructureGeometryFlags::empty();
        let geometry: Vec<_> = meshes
            .iter()
            .map(|mesh| match mesh {
                Mesh::Triangles(groups) => {
                    let input = groups.iter().map(|triangles| {
                        let size = wgpu::BlasTriangleGeometrySizeDescriptor {
                            vertex_format: wgpu::VertexFormat::Float32x3,
                            vertex_count: 3 * triangles.len() as u32,
                            index_format: None,
                            index_count: None,
                            flags,
                        };
                        let values = triangles.iter().flatten().flatten().copied();
                        (size, self.upload(values, BufferUsages::BLAS_INPUT))
                    });
                    MeshInput::Triangles(input.collect())
                }
                Mesh::Boxes(groups) => {
                    let input = groups.iter().map(|boxes| {
                        let size = wgpu::BlasAABBGeometrySizeDescriptor {
                            primitive_count: boxes.len() as u32,
                            flags,
                        };
                        let values = boxes.iter().flatten().flatten().copied();
                        (size, self.upload(values, BufferUsages::BLAS_INPUT))
                    });
                    MeshInput::Boxes(input.collect())
                }
            })
            .collect();

        // Each mesh gets one search structure. Instances can share it
        // even when they place the mesh at different world positions.
        let blases: Vec<_> = geometry
            .iter()
            .map(|mesh| {
                self.device.create_blas(
                    &wgpu::CreateBlasDescriptor {
                        label: None,
                        flags: BuildFlags::PREFER_FAST_TRACE,
                        update_mode: wgpu::AccelerationStructureUpdateMode::Build,
                    },
                    match mesh {
                        MeshInput::Triangles(input) => {
                            wgpu::BlasGeometrySizeDescriptors::Triangles {
                                descriptors: input.iter().map(|(size, _)| size.clone()).collect(),
                            }
                        }
                        MeshInput::Boxes(input) => wgpu::BlasGeometrySizeDescriptors::AABBs {
                            descriptors: input.iter().map(|(size, _)| size.clone()).collect(),
                        },
                    },
                )
            })
            .collect();
        let mut tlas = self.device.create_tlas(&wgpu::CreateTlasDescriptor {
            label: None,
            max_instances: instances.len() as u32 + 1,
            flags: BuildFlags::PREFER_FAST_TRACE,
            update_mode: wgpu::AccelerationStructureUpdateMode::Build,
        });
        // Leave slot 0 empty to check that empty slots don't count towards an
        // instance's position.
        for (slot, instance) in (1..).zip(instances) {
            tlas[slot] = Some(wgpu::TlasInstance::new(
                &blases[instance.mesh],
                instance.transform,
                instance.data,
                instance.mask,
                0,
                if instance.opaque {
                    wgpu::AccelerationStructureInstanceFlags::FORCE_OPAQUE
                } else {
                    wgpu::AccelerationStructureInstanceFlags::FORCE_NO_OPAQUE
                },
            ));
        }

        // Submit the mesh builds together with the scene that uses them.
        let entries: Vec<_> = blases
            .iter()
            .zip(&geometry)
            .map(|(blas, mesh)| wgpu::BlasBuildEntry {
                blas,
                geometry: match mesh {
                    MeshInput::Triangles(input) => wgpu::BlasGeometries::TriangleGeometries(
                        input
                            .iter()
                            .map(|(size, buffer)| wgpu::BlasTriangleGeometry {
                                size,
                                vertex_buffer: buffer,
                                first_vertex: 0,
                                vertex_stride: 12,
                                index_buffer: None,
                                first_index: None,
                                transform_buffer: None,
                                transform_buffer_offset: None,
                            })
                            .collect(),
                    ),
                    MeshInput::Boxes(input) => wgpu::BlasGeometries::AabbGeometries(
                        input
                            .iter()
                            .map(|(size, buffer)| wgpu::BlasAabbGeometry {
                                size,
                                stride: wgpu::AABB_GEOMETRY_MIN_STRIDE,
                                aabb_buffer: buffer,
                                primitive_offset: 0,
                            })
                            .collect(),
                    ),
                },
            })
            .collect();
        let mut encoder = self.device.create_command_encoder(&Default::default());
        encoder.build_acceleration_structures(entries.iter(), [&tlas]);
        self.queue.submit([encoder.finish()]);
        tlas
    }

    /// Packs the values as little-endian floats in a GPU buffer for `usage`.
    fn upload(&self, values: impl Iterator<Item = f32>, usage: BufferUsages) -> wgpu::Buffer {
        let bytes: Vec<u8> = values.flat_map(f32::to_le_bytes).collect();
        self.device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: &bytes,
                usage,
            })
    }

    /// Runs the shader entry point `entry` once per ray and reads one result
    /// per ray from binding `output`. The `extra` binding supplies the scene
    /// or the list of triangle vertices.
    fn run(
        &self,
        entry: &str,
        rays: &[Ray],
        output: u32,
        extra: wgpu::BindGroupEntry<'_>,
    ) -> Vec<Found> {
        let input = self.upload(
            rays.iter().flat_map(|r| {
                let ([ox, oy, oz], [dx, dy, dz]) = (r.origin, r.direction);
                [ox, oy, oz, r.t_min, dx, dy, dz, r.t_max]
            }),
            BufferUsages::STORAGE,
        );
        let results = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 64 * rays.len() as u64,
            usage: BufferUsages::STORAGE | BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        let pipeline = self
            .device
            .create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(entry),
                layout: None,
                module: &self.shader,
                entry_point: Some(entry),
                compilation_options: Default::default(),
                cache: None,
            });
        let group = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &[
                extra,
                wgpu::BindGroupEntry {
                    binding: 1,
                    resource: input.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: output,
                    resource: results.as_entire_binding(),
                },
            ],
        });
        let mut encoder = self.device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &group, &[]);
            pass.dispatch_workgroups((rays.len() as u32).div_ceil(64), 1, 1);
        }
        self.queue.submit([encoder.finish()]);

        read_words(&self.device, &self.queue, &results)
            .as_chunks::<16>()
            .0
            .iter()
            .map(|w| Found {
                weights: [w[0], w[1], w[2]].map(f32::from_bits),
                t: f32::from_bits(w[3]),
                hit: w[4] == 1,
                front: w[5] == 1,
                ids: [w[8], w[9], w[10], w[11]],
                near_ties: w[12],
                blocked: w[13] == 1,
            })
            .collect()
    }

    /// Runs both ray queries on the same scene for each ray.
    fn trace(&self, scene: &wgpu::Tlas, rays: &[Ray]) -> Vec<Found> {
        let extra = wgpu::BindGroupEntry {
            binding: 0,
            resource: scene.as_binding(),
        };
        self.run("trace", rays, 3, extra)
    }

    /// Finds the closest hit by checking every triangle in world coordinates
    /// without using the scene's acceleration structure.
    fn search(&self, triangles: &[Triangle], rays: &[Ray]) -> Vec<Found> {
        let corners = triangles
            .iter()
            .flatten()
            .flat_map(|&[x, y, z]| [x, y, z, 1.0]);
        let corners = self.upload(corners, BufferUsages::STORAGE);
        let extra = wgpu::BindGroupEntry {
            binding: 2,
            resource: corners.as_entire_binding(),
        };
        self.run("search", rays, 4, extra)
    }

    /// Runs entry point `entry` of the shape shader with one workgroup for every
    /// `group_size` rays. `inputs` pairs binding numbers with the resources that
    /// `entry` reads besides the rays.
    fn run_shapes(
        &self,
        entry: &str,
        group_size: u32,
        inputs: &[(u32, wgpu::BindingResource<'_>)],
        rays: &[Ray],
    ) -> Vec<ShapeFound> {
        let values = rays.iter().flat_map(|r| {
            let ([ox, oy, oz], [dx, dy, dz]) = (r.origin, r.direction);
            [ox, oy, oz, r.t_min, dx, dy, dz, r.t_max]
        });
        let input = self.upload(values, BufferUsages::STORAGE);
        let results = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 32 * rays.len() as u64,
            usage: BufferUsages::STORAGE | BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        let mut bindings = inputs.to_vec();
        bindings.push((1, input.as_entire_binding()));
        bindings.push((3, results.as_entire_binding()));
        let groups = [(rays.len() as u32).div_ceil(group_size), 1];
        let (device, queue) = (&self.device, &self.queue);
        dispatch(device, queue, &self.shapes, entry, &bindings, groups);

        read_words(device, queue, &results)
            .as_chunks::<8>()
            .0
            .iter()
            .map(|w| ShapeFound {
                ids: [w[0], w[1], w[2], w[3]],
                t: f32::from_bits(w[4]),
                hit: w[5] == 1,
                candidates: w[6],
                extra: w[7],
            })
            .collect()
    }

    /// Searches the boxes of `scene` with the ray query for each ray, and runs
    /// both triangle searches on the same scene. `spheres` lists each shape's
    /// centre and radius.
    fn trace_shapes(
        &self,
        scene: &wgpu::Tlas,
        spheres: &[[f32; 4]],
        rays: &[Ray],
    ) -> Vec<ShapeFound> {
        self.run_scene("trace", scene, spheres, rays)
    }

    /// Searches the boxes of `scene` without telling the GPU about hits, so it
    /// can't skip boxes behind them.
    fn trace_shapes_without_pruning(
        &self,
        scene: &wgpu::Tlas,
        spheres: &[[f32; 4]],
        rays: &[Ray],
    ) -> Vec<ShapeFound> {
        self.run_scene("trace_without_pruning", scene, spheres, rays)
    }

    fn run_scene(
        &self,
        entry: &str,
        scene: &wgpu::Tlas,
        spheres: &[[f32; 4]],
        rays: &[Ray],
    ) -> Vec<ShapeFound> {
        let shapes = self.upload(spheres.iter().flatten().copied(), BufferUsages::STORAGE);
        let inputs = [(0, scene.as_binding()), (2, shapes.as_entire_binding())];
        self.run_shapes(entry, 64, &inputs, rays)
    }

    /// Passes made-up candidates to the library in the given order. Ray `n`
    /// receives the offers at index `n` of `offers`.
    fn accept_offers(&self, offers: &[&[Offer]], rays: &[Ray]) -> Vec<ShapeFound> {
        let words: Vec<_> = (0..)
            .zip(offers)
            .flat_map(|(ray, list)| list.iter().map(move |offer| (ray, offer)))
            .flat_map(|(ray, &(kind, [id, geometry, instance, data], t))| {
                [id, geometry, instance, data, t.to_bits(), kind, ray, 0]
            })
            .collect();
        let offers = self.upload_words(&words);
        self.run_shapes("accept_offers", 1, &[(5, offers.as_entire_binding())], rays)
    }

    /// Uploads `words` to a storage buffer.
    fn upload_words(&self, words: &[u32]) -> wgpu::Buffer {
        let bytes: Vec<u8> = words.iter().copied().flat_map(u32::to_le_bytes).collect();
        self.device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: &bytes,
                usage: BufferUsages::STORAGE,
            })
    }

    /// Searches a `bvh_ray` tree whose leaves are `boxes`, in the same order as
    /// `spheres`.
    fn walk_shapes(&self, boxes: &[Bounds], spheres: &[[f32; 4]], rays: &[Ray]) -> Vec<ShapeFound> {
        let nodes = self.upload_words(tree_words(boxes).as_flattened());
        let shapes = self.upload(spheres.iter().flatten().copied(), BufferUsages::STORAGE);
        let inputs = [
            (4, nodes.as_entire_binding()),
            (2, shapes.as_entire_binding()),
        ];
        self.run_shapes("walk", 64, &inputs, rays)
    }
}

/// A made-up candidate: its intersection kind, its `ids` as in [`ShapeFound`],
/// and the value to accept for it.
type Offer = (u32, [u32; 4], f32);

/// One ray's result from a search for shapes inside boxes.
#[derive(Debug, Clone, Copy, PartialEq)]
struct ShapeFound {
    /// Box, geometry and instance index, then the instance's custom data.
    ids: [u32; 4],
    t: f32,
    hit: bool,
    candidates: u32,
    /// From `trace_shapes`, bit 0 records a hit from `trace_closest` and bit 1
    /// one from `trace_any`. From `accept_offers`, the number of accepted
    /// values. Otherwise zero.
    extra: u32,
}

/// Returns the smallest box around both `a` and `b`.
fn union(a: Bounds, b: Bounds) -> Bounds {
    [
        [0, 1, 2].map(|i| a[0][i].min(b[0][i])),
        [0, 1, 2].map(|i| a[1][i].max(b[1][i])),
    ]
}

/// Builds the nodes of a `spatial::bvh` tree over at least two boxes. Each
/// leaf's ID is its box's position in `boxes`.
fn tree_words(boxes: &[Bounds]) -> Vec<[u32; 16]> {
    // Splits `ids` in half and adds a node for them. Returns their bounds.
    fn add(
        boxes: &[Bounds],
        ids: &mut [usize],
        parent: usize,
        axis: usize,
        nodes: &mut Vec<[u32; 16]>,
    ) -> Bounds {
        let index = nodes.len();
        nodes.push([0; 16]);
        ids.sort_by(|&a, &b| boxes[a][0][axis].total_cmp(&boxes[b][0][axis]));
        let (left, right) = ids.split_at_mut(ids.len() / 2);

        let mut flags = 0;
        let sides = [(left, 1), (right, 2)].map(|(half, leaf_flag)| {
            if let [id] = *half {
                flags |= leaf_flag;
                return (boxes[id], id);
            }
            let child = nodes.len();
            (add(boxes, half, index, (axis + 1) % 3, nodes), child)
        });

        // Lay out the fields in the order `BvhNode` documents them.
        let links = [sides[0].1 as u32, sides[1].1 as u32, parent as u32, flags];
        let corners = [sides[0].0, sides[1].0].concat();
        for (i, corner) in corners.iter().enumerate() {
            nodes[index][4 * i..4 * i + 3].copy_from_slice(&corner.map(f32::to_bits));
            nodes[index][4 * i + 3] = links[i];
        }
        union(sides[0].0, sides[1].0)
    }

    let mut nodes = Vec::new();
    let mut ids: Vec<_> = (0..boxes.len()).collect();
    add(boxes, &mut ids, 0, 0, &mut nodes);
    nodes
}

/// Returns the box around a sphere, with a margin for rounding in the shader's
/// hit parameter.
fn sphere_bounds([x, y, z, radius]: [f32; 4]) -> Bounds {
    let reach = radius + 1e-4;
    [
        [x - reach, y - reach, z - reach],
        [x + reach, y + reach, z + reach],
    ]
}

/// Maps a world position (`w = 1`) or direction (`w = 0`) back to the mesh.
fn unapply(m: &Transform, v: [f32; 3], w: f64) -> [f64; 3] {
    let m = m.map(f64::from);
    let v = [0, 1, 2].map(|i| f64::from(v[i]) - w * m[4 * i + 3]);
    // Cramer's rule on the three columns of the matrix.
    let column = |i: usize| [m[i], m[4 + i], m[8 + i]];
    let [a, b, c] = [column(0), column(1), column(2)];
    let det = dot(a, cross(b, c));
    [
        dot(v, cross(b, c)) / det,
        dot(a, cross(v, c)) / det,
        dot(a, cross(b, v)) / det,
    ]
}

fn dot(a: [f64; 3], b: [f64; 3]) -> f64 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

fn cross(a: [f64; 3], b: [f64; 3]) -> [f64; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

/// The result of testing one ray against every shape on the CPU.
struct Expected {
    /// The closest hit's `ids` and `t`, as in [`ShapeFound`].
    closest: Option<([u32; 4], f64)>,
    /// Whether rounding could change which shape is hit: a sphere is barely
    /// touched, a crossing lies near an end of the range, or a second,
    /// different sphere is hit at almost the same `t`.
    unclear: bool,
}

/// Tests one ray against every sphere of every instance in double precision.
/// `placed` lists each sphere with its `ids` and its instance's transform, in
/// the order that decides between equal hits. `slack` scales the margins that
/// make a result unclear. Use 1 for coordinates up to about 5.
fn test_every_shape(placed: &[([u32; 4], Transform, [f32; 4])], ray: &Ray, slack: f64) -> Expected {
    let (t_min, t_max) = (f64::from(ray.t_min), f64::from(ray.t_max));
    let mut hits = Vec::new();
    let mut unclear = false;
    for (ids, transform, sphere) in placed {
        let origin = unapply(transform, ray.origin, 1.0);
        let direction = unapply(transform, ray.direction, 0.0);
        let radius = f64::from(sphere[3]);
        let from_centre = [0, 1, 2].map(|i| origin[i] - f64::from(sphere[i]));

        // Solve |from_centre + t * direction| = radius for both crossings.
        let a = dot(direction, direction);
        let middle = -dot(from_centre, direction) / a;
        let miss = dot(from_centre, from_centre) - middle * middle * a - radius * radius;
        unclear |= miss.abs() < slack * 1e-3 * radius * radius;
        if miss > 0.0 {
            continue;
        }
        let half = (-miss / a).sqrt();
        for t in [middle - half, middle + half] {
            unclear |= (t - t_min).abs() < slack * 1e-4 || (t - t_max).abs() < slack * 1e-4;
            if t >= t_min && t <= t_max {
                hits.push((*ids, t, transform, sphere));
                break;
            }
        }
    }

    // Keep the first of equal hits. Copies of one sphere tie exactly, so only
    // different spheres make the result unclear.
    let mut closest: Option<&(_, f64, _, _)> = None;
    for hit in &hits {
        if closest.is_none_or(|best| hit.1 < best.1) {
            closest = Some(hit);
        }
    }
    if let Some(best) = closest {
        unclear |= hits.iter().any(|hit| {
            let close = hit.1 - best.1 < slack * 1e-4 * best.1.max(1.0);
            close && (hit.2, hit.3) != (best.2, best.3)
        });
    }
    Expected {
        closest: closest.map(|hit| (hit.0, hit.1)),
        unclear,
    }
}

/// Generates the same sequence of values in `[-1, 1)` for a given seed.
struct Random(u32);

impl Random {
    fn next(&mut self) -> f32 {
        self.0 = self.0.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
        (self.0 >> 8) as f32 / (1 << 23) as f32 - 1.0
    }

    fn vector(&mut self, scale: f32) -> [f32; 3] {
        [(); 3].map(|()| scale * self.next())
    }

    fn triangles(&mut self, count: usize) -> Vec<Triangle> {
        (0..count)
            .map(|_| {
                let centre = self.vector(1.0);
                [(); 3].map(|()| {
                    let offset = self.vector(0.5);
                    [0, 1, 2].map(|i| centre[i] + offset[i])
                })
            })
            .collect()
    }
}

fn apply(m: &Transform, [x, y, z]: [f32; 3]) -> [f32; 3] {
    [0, 4, 8].map(|row| m[row] * x + m[row + 1] * y + m[row + 2] * z + m[row + 3])
}

fn ray(origin: [f32; 3], direction: [f32; 3], t_min: f32, t_max: f32) -> Ray {
    Ray {
        origin,
        t_min,
        direction,
        t_max,
    }
}

#[test]
fn closest_hits_match_a_search_of_every_triangle() {
    let Some(gpu) = Gpu::new() else { return };
    let mut random = Random(7);
    let meshes = [
        vec![random.triangles(20), random.triangles(30)],
        vec![random.triangles(25)],
    ];
    let instances = [
        (0, IDENTITY, 900),
        (1, TURNED, 17),
        (0, MIRRORED, 0xff_fffe),
    ]
    .map(|(mesh, transform, data)| Instance {
        mesh,
        transform,
        data,
        mask: 0xff,
        opaque: false,
    });

    // Apply the instance transforms on the CPU so the reference shader
    // can search a single list of triangles. Keep the expected identifiers
    // alongside that list in the same order.
    let mut triangles = Vec::new();
    let mut ids = Vec::new();
    for (i, instance) in instances.iter().enumerate() {
        for (g, geometry) in meshes[instance.mesh].iter().enumerate() {
            for (p, triangle) in geometry.iter().enumerate() {
                triangles.push(triangle.map(|corner| apply(&instance.transform, corner)));
                ids.push([i as u32, instance.data, g as u32, p as u32]);
            }
        }
    }

    // Aim at each instance in turn. Vary the direction length and both
    // limits so the same distance can fall inside or outside the search.
    let rays: Vec<_> = (0..8192)
        .map(|i| {
            let [x, y, z] = random.vector(1.0);
            let origin = [4.5 * x, 2.0 * y, 2.0 * z];
            let middle = apply(&instances[i % 3].transform, random.vector(1.0));
            let scale = [0.25, 1.0, 8.0][i / 3 % 3];
            let direction = [0, 1, 2].map(|axis| scale * (middle[axis] - origin[axis]));
            let t_max = if i % 4 == 0 { 0.5 } else { 100.0 };
            ray(origin, direction, [0.0, 0.1][i % 2], t_max)
        })
        .collect();
    let scene = gpu.scene(&meshes.map(Mesh::Triangles), &instances);
    let traced = gpu.trace(&scene, &rays);
    let searched = gpu.search(&triangles, &rays);

    // Skip rays whose result can change with rounding: the reference search
    // hit near an edge or range limit, or found several nearly equal hits.
    // When it found nothing, skip a ray query's hit near an edge or limit.
    let mut hits = [0; 3];
    let mut misses = 0;
    let mut unclear = 0;
    for (index, (ray, (got, want))) in rays.iter().zip(traced.iter().zip(&searched)).enumerate() {
        let near_edge = |f: &Found| f.hit && f.weights.iter().any(|w| *w < 1e-3);
        let near_end = |f: &Found| f.hit && (f.t - ray.t_min < 1e-3 || ray.t_max - f.t < 1e-3);
        let near_limit = |f: &Found| near_edge(f) || near_end(f);
        if near_limit(want) || want.near_ties > 1 || (!want.hit && near_limit(got)) {
            unclear += 1;
            continue;
        }
        assert_eq!(got.hit, want.hit, "ray {index}: {got:?} {want:?}");
        assert_eq!(got.blocked, want.hit, "ray {index}: {got:?} {want:?}");
        if !want.hit {
            assert_eq!(
                *got,
                Found {
                    ids: [0; 4],
                    weights: [0.0; 3],
                    t: 0.0,
                    front: false,
                    ..*got
                }
            );
            misses += 1;
            continue;
        }
        let expected = ids[want.ids[0] as usize];
        assert_eq!(got.ids, expected, "ray {index}: {got:?} {want:?}");
        assert!(
            (got.t - want.t).abs() <= 1e-3 * want.t.max(1.0),
            "ray {index}: {got:?} {want:?}"
        );
        for (a, b) in got.weights.iter().zip(want.weights) {
            assert!((a - b).abs() < 1e-2, "ray {index}: {got:?} {want:?}");
        }
        // Mirroring reverses the vertex order seen by the world-space
        // search. The ray query determines the face in mesh coordinates.
        let mirrored = expected[0] == 2;
        assert_eq!(
            got.front,
            want.front != mirrored,
            "ray {index}: {got:?} {want:?}"
        );
        hits[expected[0] as usize] += 1;
    }
    println!("hits per instance {hits:?}, misses {misses}, unclear {unclear}");
    assert!(hits.iter().all(|&count| count > 300) && misses > 300);
    assert!(unclear < rays.len() / 10);
}

#[test]
fn hand_computed_hits_and_invalid_rays() {
    let Some(gpu) = Gpu::new() else { return };
    // Both triangles face +z. From above, the ray reaches the copy at
    // z = 0 first, even though the mesh lists the copy at z = -1 first.
    let near = [[0.0, 0.0, 0.0], [4.0, 0.0, 0.0], [0.0, 4.0, 0.0]];
    let far = near.map(|[x, y, _]| [x, y, -1.0]);
    // A second copy lies closer to the rays from above and below, but its zero
    // mask hides it. One bit is enough to show the first copy.
    let instances = [
        (IDENTITY, 5, 0x80),
        ([2., 0., 0., -1., 0., 2., 0., -1., 0., 0., 3., 1.], 6, 0),
    ]
    .map(|(transform, data, mask)| Instance {
        mesh: 0,
        transform,
        data,
        mask,
        opaque: false,
    });
    let scene = gpu.scene(&[Mesh::Triangles(vec![vec![far, near]])], &instances);
    let above = [1.0, 2.0, 2.0];
    let down = [0.0, 0.0, -1.0];

    let hit = |t, front, primitive| Found {
        weights: [0.25, 0.25, 0.5],
        t,
        hit: true,
        front,
        ids: [0, 5, 0, primitive],
        near_ties: 0,
        blocked: true,
    };
    let miss = Found {
        weights: [0.0; 3],
        t: 0.0,
        hit: false,
        front: false,
        ids: [0; 4],
        near_ties: 0,
        blocked: false,
    };
    let cases = [
        // Scaling the direction by 4 divides the hit parameter by 4.
        // From below, the ray hits the back of the lower triangle first.
        (ray(above, down, 0.0, 10.0), hit(2.0, true, 1)),
        (ray(above, [0.0, 0.0, -4.0], 0.0, 10.0), hit(0.5, true, 1)),
        (
            ray([1.0, 2.0, -3.0], [0.0, 0.0, 1.0], 0.0, 10.0),
            hit(2.0, false, 0),
        ),
        // Start between the triangles, stop before both, then start past both.
        (ray(above, down, 2.5, 10.0), hit(3.0, true, 0)),
        (ray(above, down, 0.0, 1.5), miss),
        (ray(above, down, 3.5, 10.0), miss),
        // One ray passes beside both triangles. The other points away.
        (ray([3.0, 3.0, 2.0], down, 0.0, 10.0), miss),
        (ray(above, [0.0, 0.0, 1.0], 0.0, 10.0), miss),
        // Expect a miss for a zero direction, invalid range or non-finite
        // component, including an infinite upper bound.
        (ray(above, [0.0; 3], 0.0, 10.0), miss),
        (ray(above, down, -1.0, 10.0), miss),
        (ray(above, down, 10.0, 0.0), miss),
        (ray(above, down, f32::NAN, 10.0), miss),
        (ray(above, down, 0.0, f32::NAN), miss),
        (ray(above, down, 0.0, f32::INFINITY), miss),
        (ray([1.0, f32::NAN, 2.0], down, 0.0, 10.0), miss),
        (ray([1.0, 2.0, f32::INFINITY], down, 0.0, 10.0), miss),
        (ray(above, [0.0, 0.0, f32::NEG_INFINITY], 0.0, 10.0), miss),
        (ray(above, [f32::NAN, 0.0, -1.0], 0.0, 10.0), miss),
    ];
    let rays = cases.map(|(ray, _)| ray);
    for (case, (got, (_, want))) in gpu.trace(&scene, &rays).iter().zip(cases).enumerate() {
        let close = |a: f32, b: f32| (a - b).abs() < 1e-5;
        assert!(close(got.t, want.t), "case {case}: {got:?}");
        assert!(
            got.weights
                .iter()
                .zip(want.weights)
                .all(|(a, b)| close(*a, b)),
            "case {case}: {got:?}"
        );
        assert_eq!(
            *got,
            Found {
                t: got.t,
                weights: got.weights,
                ..want
            },
            "case {case}"
        );
    }
}

/// Panics unless `got` agrees with the closest hit found on the CPU, allowing
/// for rounding in `t`. Pass the same `slack` as to [`test_every_shape`].
fn assert_same_shape(index: usize, got: &ShapeFound, want: Option<([u32; 4], f64)>, slack: f64) {
    assert_eq!(got.hit, want.is_some(), "ray {index}: {got:?} {want:?}");
    if let Some((ids, t)) = want {
        assert_eq!(got.ids, ids, "ray {index}: {got:?} {want:?}");
        let error = (f64::from(got.t) - t).abs();
        let tolerance = slack * 1e-4 * t.max(1.0);
        assert!(error <= tolerance, "ray {index}: {got:?} {want:?}");
    }
}

#[test]
fn shape_hits_match_bvh_ray_and_a_search_of_every_shape() {
    let Some(gpu) = Gpu::new() else { return };
    // Repeat the first 20 spheres at the end, so that a hit on one always
    // ties with its copy and the smaller index must win.
    let mut random = Random(11);
    let mut spheres: Vec<[f32; 4]> = (0..240)
        .map(|_| {
            let [x, y, z] = random.vector(1.0);
            [x, y, z, 0.12 + 0.1 * random.next()]
        })
        .collect();
    spheres.extend_from_within(..20);
    let boxes: Vec<_> = spheres.iter().copied().map(sphere_bounds).collect();
    let placed: Vec<_> = (0..)
        .zip(&spheres)
        .map(|(id, sphere)| ([id, 0, 0, 0], IDENTITY, *sphere))
        .collect();

    // Start about an eighth of the rays among the spheres, so that many start
    // inside boxes.
    let rays: Vec<_> = (0..8192)
        .map(|i| {
            let origin = random.vector(2.0);
            let target = random.vector(1.0);
            let scale = [0.25, 1.0, 8.0][i % 3];
            let direction = [0, 1, 2].map(|axis| scale * (target[axis] - origin[axis]));
            let t_max = if i % 4 == 0 { 0.5 } else { 100.0 };
            ray(origin, direction, [0.0, 0.1][i % 2], t_max)
        })
        .collect();
    let instance = Instance {
        mesh: 0,
        transform: IDENTITY,
        data: 0,
        mask: 0xff,
        opaque: false,
    };
    let scene = gpu.scene(&[Mesh::Boxes(vec![boxes.clone()])], &[instance]);
    let traced = gpu.trace_shapes(&scene, &spheres, &rays);
    let unpruned = gpu.trace_shapes_without_pruning(&scene, &spheres, &rays);
    let walked = gpu.walk_shapes(&boxes, &spheres, &rays);

    let (mut hits, mut copies, mut inside, mut misses, mut unclear) = (0, 0, 0, 0, 0);
    for (index, (ray, got)) in rays.iter().zip(&traced).enumerate() {
        let expected = test_every_shape(&placed, ray, 1.0);
        // Neither triangle search may report a box.
        assert_eq!(got.extra, 0, "ray {index}: {got:?}");
        if expected.unclear {
            unclear += 1;
            continue;
        }
        for found in [got, &unpruned[index], &walked[index]] {
            assert_same_shape(index, found, expected.closest, 1.0);
        }
        let Some((ids, _)) = expected.closest else {
            misses += 1;
            continue;
        };
        hits += 1;
        copies += u32::from(ids[0] < 20);
        inside +=
            u32::from(boxes.iter().any(|[low, high]| {
                (0..3).all(|i| low[i] < ray.origin[i] && ray.origin[i] < high[i])
            }));
    }
    let total = |found: &[ShapeFound]| found.iter().map(|f| f.candidates).sum::<u32>();
    println!(
        "hits {hits} ({copies} on repeated spheres, {inside} from inside a box), \
         misses {misses}, unclear {unclear}, candidates {}, {} without pruning, {} for bvh_ray",
        total(&traced),
        total(&unpruned),
        total(&walked)
    );
    // Reporting hits must let the GPU skip some boxes.
    assert!(total(&traced) < total(&unpruned));
    assert!(hits > 3000 && copies > 200 && inside > 200 && misses > 300);
    assert!(unclear < rays.len() / 5);
}

#[test]
fn shapes_in_placed_groups_ignore_triangles() {
    let Some(gpu) = Gpu::new() else { return };
    // The shader finds group `g` of a mesh 40 places after group `g - 1`, and
    // each mesh's first shape at its instance's custom data.
    let mut random = Random(23);
    let spheres: Vec<[f32; 4]> = (0..105)
        .map(|_| {
            let [x, y, z] = random.vector(1.0);
            [x, y, z, 0.2 + 0.1 * random.next()]
        })
        .collect();
    // Each group lists its first shape and the end of its shapes.
    let groups = [vec![(0, 40), (40, 80)], vec![(80, 105)]];
    let mut meshes: Vec<_> = groups
        .iter()
        .map(|mesh| {
            let bounds = |&(first, end): &(usize, usize)| {
                let shapes = spheres[first..end].iter().copied();
                shapes.map(sphere_bounds).collect()
            };
            Mesh::Boxes(mesh.iter().map(bounds).collect())
        })
        .collect();
    meshes.push(Mesh::Triangles(vec![random.triangles(20)]));

    // Place the triangles among the shapes, and hide the last instance. Opaque
    // triangles must not end the search early.
    let place = |mesh, transform, data, mask, opaque| Instance {
        mesh,
        transform,
        data,
        mask,
        opaque,
    };
    let instances = [
        place(0, IDENTITY, 0, 0xff, false),
        place(2, IDENTITY, 0, 0xff, true),
        place(1, TURNED, 80, 0xff, true),
        place(0, MIRRORED, 0, 0x80, false),
        place(1, IDENTITY, 80, 0, false),
    ];
    let mut placed = Vec::new();
    for (i, instance) in (0..).zip(&instances) {
        if instance.mesh == 2 || instance.mask == 0 {
            continue;
        }
        for (g, &(first, end)) in (0..).zip(&groups[instance.mesh]) {
            for (p, sphere) in (0..).zip(&spheres[first..end]) {
                placed.push(([p, g, i, instance.data], instance.transform, *sphere));
            }
        }
    }

    let rays: Vec<_> = (0..8192)
        .map(|i| {
            let [x, y, z] = random.vector(1.0);
            let origin = [4.5 * x, 2.0 * y, 2.0 * z];
            let target = apply(&[IDENTITY, TURNED, MIRRORED][i % 3], random.vector(1.0));
            let scale = [0.25, 1.0, 8.0][i / 3 % 3];
            let direction = [0, 1, 2].map(|axis| scale * (target[axis] - origin[axis]));
            let t_max = if i % 4 == 0 { 0.5 } else { 100.0 };
            ray(origin, direction, [0.0, 0.1][i % 2], t_max)
        })
        .collect();
    let scene = gpu.scene(&meshes, &instances);
    let traced = gpu.trace_shapes(&scene, &spheres, &rays);
    // The triangle searches must behave as if the boxes were not there.
    let alone = gpu.scene(&meshes, &[place(2, IDENTITY, 0, 0xff, true)]);
    let triangles_alone = gpu.trace_shapes(&alone, &spheres, &rays);

    let mut hits = [0; 4];
    let (mut both, mut misses, mut unclear) = (0, 0, 0);
    for (index, (ray, (got, alone))) in rays
        .iter()
        .zip(traced.iter().zip(&triangles_alone))
        .enumerate()
    {
        assert_eq!(got.extra, alone.extra, "ray {index}");
        assert_eq!((alone.hit, alone.candidates), (false, 0), "ray {index}");
        let expected = test_every_shape(&placed, ray, 1.0);
        if expected.unclear {
            unclear += 1;
            continue;
        }
        assert_same_shape(index, got, expected.closest, 1.0);
        if let Some((ids, _)) = expected.closest {
            hits[ids[2] as usize] += 1;
            both += u32::from(got.extra == 3);
        } else {
            misses += 1;
        }
    }
    println!(
        "hits per instance {hits:?}, also a triangle {both}, misses {misses}, unclear {unclear}"
    );
    assert!([0, 2, 3].iter().all(|&i| hits[i] > 300));
    assert!(both > 300 && misses > 300);
    assert!(unclear < rays.len() / 5);
}

#[test]
fn hand_computed_shape_hits_and_accepted_values() {
    let Some(gpu) = Gpu::new() else { return };
    // Every ray starts at z = 5 and points down the z-axis unless noted. Each
    // group of shapes below sits at its own x. A shape with a negative radius
    // reports the value in its first field as `t`, whatever the ray.
    let fixed = |t| [t, 0.0, 0.0, -1.0];
    let slab = |x: f32, low: f32, high: f32| [[x - 1.0, -1.0, low], [x + 1.0, 1.0, high]];
    let shapes = [
        // x = 0: two unit spheres. Their boxes fit exactly.
        ([0.0, 0.0, 0.0, 1.0], slab(0.0, -1.0, 1.0)),
        ([0.0, 0.0, -4.0, 1.0], slab(0.0, -5.0, -3.0)),
        // x = 10: equal hits in the same box.
        (fixed(5.0), slab(10.0, 0.0, 1.0)),
        (fixed(5.0), slab(10.0, 0.0, 1.0)),
        // x = 20: equal hits at t = 5. The ray reaches the first box only at
        // t = 5, after it has passed through the second.
        (fixed(5.0), slab(20.0, -1.0, 0.0)),
        (fixed(5.0), slab(20.0, 0.0, 1.0)),
        // x = 30: values outside the range or not finite, then a valid hit.
        (fixed(20.0), slab(30.0, 3.0, 4.0)),
        (fixed(-5.0), slab(30.0, 2.0, 3.0)),
        (fixed(f32::NAN), slab(30.0, 1.0, 2.0)),
        (fixed(f32::INFINITY), slab(30.0, 0.0, 1.0)),
        (fixed(7.0), slab(30.0, -2.0, -1.0)),
        // x = 40: hits in decreasing order of `t` along the ray, and one that
        // must lose to the earlier ones.
        (fixed(9.0), slab(40.0, 3.0, 4.0)),
        (fixed(8.0), slab(40.0, 2.0, 3.0)),
        (fixed(6.0), slab(40.0, 0.0, 1.0)),
        (fixed(6.5), slab(40.0, -1.0, 0.0)),
        // x = 50: a box with no thickness.
        (fixed(5.0), slab(50.0, 0.0, 0.0)),
        // x = 60: one candidate that accepts 9, then 7, then 8.
        ([9.0, 7.0, 8.0, -3.0], slab(60.0, -4.0, 1.0)),
        // x = 70: a unit sphere in a box with a margin.
        ([70.0, 0.0, 0.0, 1.0], sphere_bounds([70.0, 0.0, 0.0, 1.0])),
    ];
    let spheres = shapes.map(|(sphere, _)| sphere);
    let boxes = shapes.map(|(_, bounds)| bounds);
    let instance = |mesh, data| Instance {
        mesh,
        transform: IDENTITY,
        data,
        mask: 0xff,
        opaque: false,
    };
    let scene = gpu.scene(&[Mesh::Boxes(vec![boxes.to_vec()])], &[instance(0, 0)]);

    let from = |x| [x, 0.0, 5.0];
    let down = [0.0, 0.0, -1.0];
    let just_below_4 = 4f32.next_down();
    let just_above_6 = 6f32.next_up();
    let cases = [
        // Both ends of the range count, and the next number past each doesn't.
        (ray(from(0.0), down, 0.0, 10.0), Some((0, 4.0))),
        (ray(from(0.0), down, 0.0, 4.0), Some((0, 4.0))),
        (ray(from(0.0), down, 0.0, just_below_4), None),
        (ray(from(0.0), down, 4.0, 4.0), Some((0, 4.0))),
        (ray(from(0.0), down, 6.0, 7.0), Some((0, 6.0))),
        (ray(from(0.0), down, just_above_6, 7.0), None),
        (ray(from(0.0), down, just_above_6, 8.0), Some((1, 8.0))),
        // Scaling the direction by 4 divides the hit parameter by 4.
        (ray(from(0.0), [0.0, 0.0, -4.0], 0.0, 1.0), Some((0, 1.0))),
        // Start inside a sphere, on its near surface, and between spheres.
        (ray([0.0; 3], down, 0.0, 10.0), Some((0, 1.0))),
        (ray([0.0, 0.0, 1.0], down, 0.0, 10.0), Some((0, 0.0))),
        (ray([0.0, 0.0, 1.0], down, 0.0, 0.0), Some((0, 0.0))),
        (ray([0.0, 0.0, -2.0], down, 0.0, 10.0), Some((1, 1.0))),
        // Equal hits go to the smaller index.
        (ray(from(10.0), down, 0.0, 10.0), Some((2, 5.0))),
        (ray(from(10.0), down, 0.0, 5.0), Some((2, 5.0))),
        (ray(from(20.0), down, 0.0, 10.0), Some((4, 5.0))),
        // Rejected values change nothing. Of several hits, the least `t` wins.
        (ray(from(30.0), down, 0.0, 10.0), Some((10, 7.0))),
        (ray(from(30.0), down, 0.0, 6.5), None),
        (ray(from(40.0), down, 0.0, 10.0), Some((13, 6.0))),
        (ray(from(60.0), down, 0.0, 10.0), Some((16, 7.0))),
        // Hit a box with no thickness.
        (ray(from(50.0), down, 0.0, 10.0), Some((15, 5.0))),
        // Start on the far side of a sphere and leave it. The margin around the
        // sphere puts the origin inside its box. Without one, the driver
        // decides whether the box is a candidate.
        (ray([70.0, 0.0, -1.0], down, 0.0, 10.0), Some((17, 0.0))),
        // Search to the largest number, with and without a hit.
        (ray(from(0.0), down, 0.0, f32::MAX), Some((0, 4.0))),
        (ray(from(5.0), down, 0.0, f32::MAX), None),
        // Expect no candidates for an invalid ray.
        (ray(from(0.0), [0.0; 3], 0.0, 10.0), None),
        (ray(from(0.0), down, -1.0, 10.0), None),
        (ray(from(0.0), down, 10.0, 0.0), None),
        (ray(from(0.0), down, f32::NAN, 10.0), None),
        (ray(from(0.0), down, 0.0, f32::NAN), None),
        (ray(from(0.0), down, 0.0, f32::INFINITY), None),
        (ray([f32::NAN, 0.0, 5.0], down, 0.0, 10.0), None),
        (
            ray(from(0.0), [0.0, 0.0, f32::NEG_INFINITY], 0.0, 10.0),
            None,
        ),
    ];
    let first_invalid = cases.len() - 8;
    let rays = cases.map(|(ray, _)| ray);
    for (case, (got, (ray, want))) in gpu
        .trace_shapes(&scene, &spheres, &rays)
        .iter()
        .zip(cases)
        .enumerate()
    {
        let (id, t) = want.unwrap_or((0, ray.t_max));
        assert_eq!(got.hit, want.is_some(), "case {case}: {got:?}");
        assert_eq!(got.ids, [id, 0, 0, 0], "case {case}: {got:?}");
        assert_eq!(got.t.to_bits(), t.to_bits(), "case {case}: {got:?}");
        if case >= first_invalid {
            assert_eq!(got.candidates, 0, "case {case}: {got:?}");
        }
    }

    // Equal hits go to the smaller instance, then the smaller group, then the
    // smaller index. Mesh 0 has a sphere on the ray only in its second group,
    // mesh 1 has only one sphere, and mesh 2 has one on the ray in each group.
    // Their first shapes are 0, 1 and 2.
    let on_ray = ([0.0, 0.0, 0.0, 1.0], slab(0.0, -1.0, 1.0));
    let beside = ([9.0, 0.0, 0.0, 1.0], slab(9.0, -1.0, 1.0));
    let mut spheres = [beside.0; 43];
    for index in [1, 3, 40, 42] {
        spheres[index] = on_ray.0;
    }
    let meshes = [
        Mesh::Boxes(vec![vec![beside.1], vec![on_ray.1]]),
        Mesh::Boxes(vec![vec![on_ray.1]]),
        Mesh::Boxes(vec![vec![beside.1, on_ray.1], vec![on_ray.1]]),
    ];
    let rays = [ray(from(0.0), down, 0.0, 10.0)];
    for (instances, ids) in [
        (vec![instance(0, 0), instance(1, 1)], [0, 1, 0, 0]),
        (vec![instance(1, 1), instance(0, 0)], [0, 0, 0, 1]),
        (vec![instance(2, 2)], [1, 0, 0, 2]),
    ] {
        let scene = gpu.scene(&meshes, &instances);
        let got = gpu.trace_shapes(&scene, &spheres, &rays)[0];
        assert_eq!((got.hit, got.ids, got.t), (true, ids, 4.0), "{got:?}");
        // The GPU may report extra boxes or repeat one.
        assert!(got.candidates >= 2, "{got:?}");
    }
}

#[test]
fn accepted_shapes_do_not_depend_on_the_order_of_candidates() {
    let Some(gpu) = Gpu::new() else { return };
    // The kinds that wgpu documents for a triangle and for a bounding box.
    let (triangle, aabb) = (1, 3);
    let offer = |ids: [u32; 4], t| (aabb, ids, t);
    let [low_id, high_id] = [[1, 1, 1, 5], [2, 1, 1, 5]];
    // The other numbers favour the wrong box, so their order matters.
    let [low_group, high_group] = [[9, 0, 1, 5], [2, 1, 1, 5]];
    let [low_instance, high_instance] = [[9, 9, 0, 8], [2, 0, 1, 5]];

    // Each case lists the offers in order, then the winner with its `t`, and
    // the number of offers that were boxes and that were accepted. The range is
    // 1 to 10.
    let miss = ([0; 4], 10.0);
    let cases: [(Vec<Offer>, _, _); 13] = [
        (
            vec![offer(low_id, 5.0), offer(high_id, 5.0)],
            (low_id, 5.0),
            (2, 1),
        ),
        (
            vec![offer(high_id, 5.0), offer(low_id, 5.0)],
            (low_id, 5.0),
            (2, 2),
        ),
        (
            vec![offer(low_group, 5.0), offer(high_group, 5.0)],
            (low_group, 5.0),
            (2, 1),
        ),
        (
            vec![offer(high_group, 5.0), offer(low_group, 5.0)],
            (low_group, 5.0),
            (2, 2),
        ),
        (
            vec![offer(low_instance, 5.0), offer(high_instance, 5.0)],
            (low_instance, 5.0),
            (2, 1),
        ),
        (
            vec![offer(high_instance, 5.0), offer(low_instance, 5.0)],
            (low_instance, 5.0),
            (2, 2),
        ),
        // A repeated box changes nothing the second time.
        (
            vec![offer(low_id, 5.0), offer(low_id, 5.0)],
            (low_id, 5.0),
            (2, 1),
        ),
        // A tie never beats a closer hit, whichever box is smaller.
        (
            vec![offer(high_id, 4.0), offer(low_id, 5.0)],
            (high_id, 4.0),
            (2, 1),
        ),
        (
            vec![offer(low_id, 5.0), offer(high_id, 4.0)],
            (high_id, 4.0),
            (2, 2),
        ),
        // Both ends count. The next number past each doesn't.
        (
            vec![offer(high_id, 10.0), offer(high_id, 1.0)],
            (high_id, 1.0),
            (2, 2),
        ),
        (
            vec![
                offer(low_id, 1f32.next_down()),
                offer(low_id, 10f32.next_up()),
            ],
            miss,
            (2, 0),
        ),
        (
            vec![
                offer(low_id, f32::NAN),
                offer(low_id, f32::INFINITY),
                offer(low_id, f32::NEG_INFINITY),
                offer(low_id, -5.0),
            ],
            miss,
            (4, 0),
        ),
        // A triangle is not a candidate.
        (vec![(triangle, low_id, 5.0)], miss, (0, 0)),
    ];
    let offers: Vec<_> = cases.iter().map(|(offers, ..)| offers.as_slice()).collect();
    let rays = vec![ray([0.0; 3], [0.0, 0.0, 1.0], 1.0, 10.0); cases.len()];
    let found = gpu.accept_offers(&offers, &rays);
    for (case, (got, (_, (ids, t), (candidates, accepted)))) in found.iter().zip(&cases).enumerate()
    {
        let want = ShapeFound {
            ids: *ids,
            t: *t,
            hit: *accepted > 0,
            candidates: *candidates,
            extra: *accepted,
        };
        assert_eq!(*got, want, "case {case}");
    }
}

#[test]
fn shapes_are_found_by_a_range_of_zero_length() {
    let Some(gpu) = Gpu::new() else { return };
    // Every shape hits at the start of the range, so a ray misses only if the
    // GPU doesn't report the box. Rays reach the first box's top face and the
    // second box's bottom face at exactly `t`, and end inside the third.
    let slab = |x: f32, low: f32, high: f32| [[x - 1.0, -1.0, low], [x + 1.0, 1.0, high]];
    let boxes = vec![
        slab(0.0, -1.0, 0.0),
        slab(10.0, 0.0, 1.0),
        slab(20.0, -1.0, 1.0),
    ];
    let shapes = [[0.0, 0.0, 0.0, -2.0]; 3];
    let mut random = Random(5);
    let rays: Vec<_> = (0..6000)
        .map(|i| {
            let t = (5.0 * random.next()).exp2();
            let [x, y, z] = random.vector(0.5);
            let target = [x + [0.0, 10.0, 20.0][i % 3], y, z];
            if i % 3 < 2 {
                // Powers of two keep the height at `t` exactly zero.
                let speed = [0.25, 1.0, 4.0][i / 3 % 3];
                let origin = [target[0], target[1], t * speed];
                return ray(origin, [0.0, 0.0, -speed], t, t);
            }
            let direction = random.vector(1.0);
            let origin = [0, 1, 2].map(|axis| target[axis] - t * direction[axis]);
            ray(origin, direction, t, t)
        })
        .collect();
    let instance = Instance {
        mesh: 0,
        transform: IDENTITY,
        data: 0,
        mask: 0xff,
        opaque: false,
    };
    let scene = gpu.scene(&[Mesh::Boxes(vec![boxes])], &[instance]);
    for (index, (got, ray)) in gpu
        .trace_shapes(&scene, &shapes, &rays)
        .iter()
        .zip(&rays)
        .enumerate()
    {
        assert!(got.hit, "ray {index}, t {}: {got:?}", ray.t_min);
        assert_eq!(got.ids, [index as u32 % 3, 0, 0, 0], "ray {index}: {got:?}");
        assert_eq!(got.t.to_bits(), ray.t_min.to_bits(), "ray {index}: {got:?}");
    }
}

#[test]
fn a_box_reached_only_at_an_equal_hit_still_wins() {
    let Some(gpu) = Gpu::new() else { return };
    // Stack two boxes at each of 1024 places, meeting at z = 0. Both hit where
    // the ray crosses that plane, so the lower box ties and has the smaller
    // index. The ray passes through the upper box first and reaches the lower
    // one only at the hit, where rounding could make the GPU skip it.
    let count = 1024;
    let place = |i: usize| [4.0 * (i % 32) as f32, 4.0 * (i / 32) as f32];
    let slab = |i: usize, low: f32, high: f32| {
        let [x, y] = place(i);
        [[x - 1.0, y - 1.0, low], [x + 1.0, y + 1.0, high]]
    };
    let lower = (0..count).map(|i| slab(i, -1.0, 0.0));
    let boxes: Vec<_> = lower.chain((0..count).map(|i| slab(i, 0.0, 1.0))).collect();
    let shapes = vec![[0.0, 0.0, 0.0, -4.0]; boxes.len()];

    // Keep each slanted ray away from the neighbouring boxes.
    let mut random = Random(41);
    let rays: Vec<_> = (0..8192)
        .map(|i| {
            let [x, y] = place(i % count);
            let [u, v, w] = random.vector(0.9);
            let [a, b, _] = random.vector(0.5);
            let height = 6.0 + 5.0 * w;
            let origin = [x + u - a * height, y + v - b * height, height];
            let speed = 1.0 + 0.7 * w;
            ray(origin, [a * speed, b * speed, -speed], 0.0, 100.0)
        })
        .collect();
    let instance = Instance {
        mesh: 0,
        transform: IDENTITY,
        data: 0,
        mask: 0xff,
        opaque: false,
    };
    let scene = gpu.scene(&[Mesh::Boxes(vec![boxes])], &[instance]);
    let traced = gpu.trace_shapes(&scene, &shapes, &rays);
    let wrong: Vec<_> = (0..)
        .zip(&traced)
        .filter(|(i, got)| !got.hit || got.ids != [i % count as u32, 0, 0, 0])
        .collect();
    assert!(wrong.is_empty(), "{} wrong: {:?}", wrong.len(), wrong[0]);
}

#[test]
fn shapes_far_from_the_origin_and_strongly_scaled() {
    let Some(gpu) = Gpu::new() else { return };
    // Place the first mesh twice, far away and enlarged, then shrunk. Build the
    // second far from its own origin.
    let large: Transform = [
        64., 0., 0., 1000., 0., 64., 0., -2000., 0., 0., 64., 500., //
    ];
    let small: Transform = [
        0.0625, 0., 0., -30., 0., 0.0625, 0., 20., 0., 0., 0.0625, 10., //
    ];
    let offset = [500.0, -300.0, 200.0];
    let mut random = Random(31);
    let near: Vec<[f32; 4]> = (0..40)
        .map(|_| {
            let [x, y, z] = random.vector(1.0);
            [x, y, z, 0.2 + 0.1 * random.next()]
        })
        .collect();
    let far: Vec<_> = near
        .iter()
        .map(|[x, y, z, r]| [x + offset[0], y + offset[1], z + offset[2], *r])
        .collect();
    let bounds = |spheres: &[[f32; 4]]| spheres.iter().copied().map(sphere_bounds).collect();
    let meshes = [
        Mesh::Boxes(vec![bounds(&near)]),
        Mesh::Boxes(vec![bounds(&far)]),
    ];
    let spheres = [near, far].concat();
    let instances =
        [(0, large, 0), (0, small, 0), (1, IDENTITY, 40)].map(|(mesh, transform, data)| Instance {
            mesh,
            transform,
            data,
            mask: 0xff,
            opaque: false,
        });
    let placed: Vec<_> = (0..)
        .zip(&instances)
        .flat_map(|(i, instance)| {
            let first = instance.data as usize;
            (0..)
                .zip(&spheres[first..first + 40])
                .map(move |(id, sphere)| ([id, 0, i, instance.data], instance.transform, *sphere))
        })
        .collect();

    // Choose each ray in the coordinates of one mesh, then place it.
    let rays: Vec<_> = (0..4096)
        .map(|i| {
            let shift = [[0.0; 3], [0.0; 3], offset][i % 3];
            let mut place = |scale| {
                let point = random.vector(scale);
                let point = [0, 1, 2].map(|axis| point[axis] + shift[axis]);
                apply(&instances[i % 3].transform, point)
            };
            let (origin, target) = (place(3.0), place(1.0));
            let direction = [0, 1, 2].map(|axis| target[axis] - origin[axis]);
            let t_max = if i % 4 == 0 { 0.5 } else { 100.0 };
            ray(origin, direction, [0.0, 0.1][i % 2], t_max)
        })
        .collect();
    let scene = gpu.scene(&meshes, &instances);
    let traced = gpu.trace_shapes(&scene, &spheres, &rays);

    // Coordinates this large lose digits, so allow 20 times the usual rounding.
    let slack = 20.0;
    let mut hits = [0; 3];
    let (mut misses, mut unclear) = (0, 0);
    for (index, (ray, got)) in rays.iter().zip(&traced).enumerate() {
        let expected = test_every_shape(&placed, ray, slack);
        if expected.unclear {
            unclear += 1;
            continue;
        }
        assert_same_shape(index, got, expected.closest, slack);
        match expected.closest {
            Some((ids, _)) => hits[ids[2] as usize] += 1,
            None => misses += 1,
        }
    }
    println!("far and scaled: hits {hits:?}, misses {misses}, unclear {unclear}");
    assert!(hits.iter().all(|&count| count > 200) && misses > 200);
    assert!(unclear < rays.len() / 4);
}

#[test]
fn disabled_boxes_leave_other_indices_unchanged() {
    let Some(gpu) = Gpu::new() else { return };
    // DX12 and Vulkan drop a box whose smallest x is NaN. The disabled spheres
    // lie closer to the ray's origin than the others.
    let spheres = [
        [0.0, 0.0, 6.0, 1.0],
        [0.0, 0.0, 0.0, 1.0],
        [0.0, 0.0, 3.0, 1.0],
        [10.0, 0.0, 0.0, 1.0],
    ];
    let mut boxes = spheres.map(sphere_bounds);
    boxes[0][0][0] = f32::NAN;
    boxes[2][0][0] = f32::NAN;
    let instance = Instance {
        mesh: 0,
        transform: IDENTITY,
        data: 0,
        mask: 0xff,
        opaque: false,
    };
    let scene = gpu.scene(&[Mesh::Boxes(vec![boxes.to_vec()])], &[instance]);
    let rays = [0.0, 10.0].map(|x| ray([x, 0.0, 10.0], [0.0, 0.0, -1.0], 0.0, 50.0));
    let traced = gpu.trace_shapes(&scene, &spheres, &rays);
    for (got, id) in traced.iter().zip([1, 3]) {
        assert_eq!((got.hit, got.ids, got.t), (true, [id, 0, 0, 0], 9.0));
    }
}

#[test]
fn documented_shape_example_finds_the_closest_sphere() {
    // Compare the fixture with the example in the module's introduction.
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    let read = |path: &str| std::fs::read_to_string(root.join(path)).unwrap();
    let library = read("shaders/spatial/ray_query.wesl");
    let docs: Vec<_> = library
        .lines()
        .filter_map(|line| line.strip_prefix("//!"))
        .map(|line| line.strip_prefix(' ').unwrap_or(line))
        .collect();
    let docs = docs.join("\n");
    let example = docs
        .split("```wesl\n")
        .skip(1)
        .filter_map(|block| block.split("```").next())
        .find(|block| block.contains("shape_ray("))
        .unwrap();
    assert!(read("tests/shaders/ray_query_shape_example.wesl").starts_with(example));

    let Some(gpu) = Gpu::new() else { return };
    // Two spheres lie on the second ray, with the closer one listed last. The
    // third ray misses.
    let spheres = [
        [0.0, 0.0, 0.0, 1.0],
        [4.0, 0.0, -8.0, 1.0],
        [4.0, 0.0, -2.0, 1.0],
    ];
    let boxes = spheres.map(sphere_bounds).to_vec();
    let instance = Instance {
        mesh: 0,
        transform: IDENTITY,
        data: 0,
        mask: 0xff,
        opaque: false,
    };
    let scene = gpu.scene(&[Mesh::Boxes(vec![boxes])], &[instance]);
    let shader = gpu
        .device
        .create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("ray_query_shape_example", false).into()),
        });
    let shapes = gpu.upload(spheres.into_iter().flatten(), BufferUsages::STORAGE);
    let closest = gpu.device.create_buffer(&wgpu::BufferDescriptor {
        label: None,
        size: 12,
        usage: BufferUsages::STORAGE | BufferUsages::COPY_SRC,
        mapped_at_creation: false,
    });
    let bindings = [
        (0, scene.as_binding()),
        (1, shapes.as_entire_binding()),
        (2, closest.as_entire_binding()),
    ];
    dispatch(&gpu.device, &gpu.queue, &shader, "main", &bindings, [3, 1]);
    let found = read_words(&gpu.device, &gpu.queue, &closest);
    assert_eq!(found, [0, 2, u32::MAX]);
}
