//! Checks `spatial::ray_query` against hand-computed hits and a separate
//! shader that tests every triangle. Both tests build scenes on the GPU.
//!
//! If the selected adapter lacks ray queries, the tests print `SKIP` and
//! return successfully without checking any rays. Run with `--nocapture`
//! to see the adapter and any skip messages.

mod common;

use common::{link_fixture, read_words};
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

/// One copy of a mesh in the scene, with its own transform and custom data.
struct Instance {
    mesh: usize,
    transform: Transform,
    data: u32,
    /// Rays reach the instance unless this is zero.
    mask: u8,
}

/// The device and shader shared by the two ways of searching a scene.
struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    shader: wgpu::ShaderModule,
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
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("ray_query", false).into()),
        });
        Some(Self {
            device,
            queue,
            shader,
        })
    }

    /// Builds a scene by placing each instance of a mesh at its specified
    /// transform. Each mesh contains one or more groups of triangles.
    /// The group's position in the mesh gives its geometry index.
    fn scene(&self, meshes: &[Vec<Vec<Triangle>>], instances: &[Instance]) -> wgpu::Tlas {
        // Give each group its own vertex buffer. Leaving the opaque flag
        // unset exercises the shader's handling of non-opaque triangles.
        let geometry: Vec<Vec<_>> = meshes
            .iter()
            .map(|mesh| {
                mesh.iter()
                    .map(|triangles| {
                        let size = wgpu::BlasTriangleGeometrySizeDescriptor {
                            vertex_format: wgpu::VertexFormat::Float32x3,
                            vertex_count: 3 * triangles.len() as u32,
                            index_format: None,
                            index_count: None,
                            flags: wgpu::AccelerationStructureGeometryFlags::empty(),
                        };
                        let values = triangles.iter().flatten().flatten().copied();
                        (size, self.upload(values, BufferUsages::BLAS_INPUT))
                    })
                    .collect()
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
                    wgpu::BlasGeometrySizeDescriptors::Triangles {
                        descriptors: mesh.iter().map(|(size, _)| size.clone()).collect(),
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
        // instance's position. Ask for non-opaque triangles, which the library
        // must override.
        for (slot, instance) in (1..).zip(instances) {
            tlas[slot] = Some(wgpu::TlasInstance::new(
                &blases[instance.mesh],
                instance.transform,
                instance.data,
                instance.mask,
                0,
                wgpu::AccelerationStructureInstanceFlags::FORCE_NO_OPAQUE,
            ));
        }

        // Submit the mesh builds together with the scene that uses them.
        let entries: Vec<_> = blases
            .iter()
            .zip(&geometry)
            .map(|(blas, mesh)| wgpu::BlasBuildEntry {
                blas,
                geometry: wgpu::BlasGeometries::TriangleGeometries(
                    mesh.iter()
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
    let scene = gpu.scene(&meshes, &instances);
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
    });
    let scene = gpu.scene(&[vec![vec![far, near]]], &instances);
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
