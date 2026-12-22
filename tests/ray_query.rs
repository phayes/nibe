//! Runs `spatial::ray_query` on real acceleration structures. The tests pass
//! without checking anything, after printing `SKIP`, on an adapter without ray
//! queries.

mod common;

use common::{link_fixture, read_words};
use wgpu::{AccelerationStructureFlags as BuildFlags, BufferUsages, util::DeviceExt};

type Triangle = [[f32; 3]; 3];
/// The rows of a 3x4 affine matrix.
type Transform = [f32; 12];

const IDENTITY: Transform = [1., 0., 0., 0., 0., 1., 0., 0., 0., 0., 1., 0.];
/// A quarter turn about z, then a move along x.
const TURNED: Transform = [0., -1., 0., 3., 1., 0., 0., 0., 0., 0., 1., 0.];
/// Mirrored in x, stretched along y, and moved.
const MIRRORED: Transform = [-1., 0., 0., -3., 0., 1.5, 0., 0.5, 0., 0., 1., 0.];

#[derive(Clone, Copy)]
struct Ray {
    origin: [f32; 3],
    t_min: f32,
    direction: [f32; 3],
    t_max: f32,
}

#[derive(Debug, Clone, Copy, PartialEq)]
struct Found {
    weights: [f32; 3],
    t: f32,
    hit: bool,
    front: bool,
    ids: [u32; 4],
    near_ties: u32,
    /// Whether `trace_any` found a hit for the same ray.
    blocked: bool,
}

struct Instance {
    mesh: usize,
    transform: Transform,
    data: u32,
}

struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    shader: wgpu::ShaderModule,
}

impl Gpu {
    /// Returns `None` if the adapter does not support ray queries.
    fn new() -> Option<Self> {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        // `WGPU_POWER_PREF` picks the card on a machine with more than one.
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
            // SAFETY: wgpu asks callers to accept that experimental features may
            // have bugs. This device runs only the test's own shaders.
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

    /// Builds a scene. Each mesh is a list of geometries.
    fn scene(&self, meshes: &[Vec<Vec<Triangle>>], instances: &[Instance]) -> wgpu::Tlas {
        // Upload each geometry and describe its size.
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

        // Create the meshes and the scene that places them.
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
            max_instances: instances.len() as u32,
            flags: BuildFlags::PREFER_FAST_TRACE,
            update_mode: wgpu::AccelerationStructureUpdateMode::Build,
        });
        for (slot, instance) in instances.iter().enumerate() {
            tlas[slot] = Some(wgpu::TlasInstance::new(
                &blases[instance.mesh],
                instance.transform,
                instance.data,
                0xff,
                0,
                wgpu::AccelerationStructureInstanceFlags::empty(),
            ));
        }

        // Build everything in one submission.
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

    fn upload(&self, values: impl Iterator<Item = f32>, usage: BufferUsages) -> wgpu::Buffer {
        let bytes: Vec<u8> = values.flat_map(f32::to_le_bytes).collect();
        self.device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: &bytes,
                usage,
            })
    }

    /// Runs `entry` for every ray and returns what it stored at `output`.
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

    fn trace(&self, scene: &wgpu::Tlas, rays: &[Ray]) -> Vec<Found> {
        let extra = wgpu::BindGroupEntry {
            binding: 0,
            resource: scene.as_binding(),
        };
        self.run("trace", rays, 3, extra)
    }

    /// Tests every ray against every world-space triangle.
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

/// A repeatable sequence of values in [-1, 1).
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
    });

    // List every world-space triangle with the identifiers it should report.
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

    // Aim rays of varied length and range near the middle of each instance.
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

    // Leave out rays where rounding may decide the hit: near a triangle's
    // edge, a second triangle, or an end of the range.
    let mut hits = [0; 3];
    let mut misses = 0;
    let mut unclear = 0;
    for (index, (ray, (got, want))) in rays.iter().zip(traced.iter().zip(&searched)).enumerate() {
        let near_edge = |f: &Found| f.hit && f.weights.iter().any(|w| *w < 1e-3);
        let near_end = |f: &Found| f.hit && (f.t - ray.t_min < 1e-3 || ray.t_max - f.t < 1e-3);
        let near_limit = |f: &Found| near_edge(f) || near_end(f);
        if near_limit(got) || near_limit(want) || want.near_ties > 1 {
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
        // The search sees world-space corners, whose order the mirror reverses.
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
    // Counter-clockwise seen from +z, at z = 0, with a second copy at z = -1.
    let near = [[0.0, 0.0, 0.0], [4.0, 0.0, 0.0], [0.0, 4.0, 0.0]];
    let far = near.map(|[x, y, _]| [x, y, -1.0]);
    let instance = Instance {
        mesh: 0,
        transform: IDENTITY,
        data: 5,
    };
    let scene = gpu.scene(&[vec![vec![far, near]]], &[instance]);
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
        // The nearer triangle, then a longer direction, then from behind.
        (ray(above, down, 0.0, 10.0), hit(2.0, true, 1)),
        (ray(above, [0.0, 0.0, -4.0], 0.0, 10.0), hit(0.5, true, 1)),
        (
            ray([1.0, 2.0, -3.0], [0.0, 0.0, 1.0], 0.0, 10.0),
            hit(2.0, false, 0),
        ),
        // The range excludes the nearer triangle, then both.
        (ray(above, down, 2.5, 10.0), hit(3.0, true, 0)),
        (ray(above, down, 0.0, 1.5), miss),
        (ray(above, down, 3.5, 10.0), miss),
        // Beside the triangle and pointing away.
        (ray([3.0, 3.0, 2.0], down, 0.0, 10.0), miss),
        (ray(above, [0.0, 0.0, 1.0], 0.0, 10.0), miss),
        // Invalid rays that would otherwise hit.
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
