//! Deterministic triangle meshes and queries for the benchmark.
use std::f32::consts::TAU;

pub type V = [f32; 3];

/// A small deterministic random number generator (SplitMix64).
pub struct Rng(pub u64);
impl Rng {
    pub fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }
    /// A value in `[0, 1)`.
    pub fn unit(&mut self) -> f32 {
        (self.next() >> 40) as f32 / (1u64 << 24) as f32
    }
    pub fn normal(&mut self) -> f32 {
        let r = (-2.0 * (1.0 - self.unit()).ln()).sqrt();
        r * (TAU * self.unit()).cos()
    }
    pub fn direction(&mut self) -> V {
        let z = 2.0 * self.unit() - 1.0;
        let a = TAU * self.unit();
        let r = (1.0 - z * z).max(0.0).sqrt();
        [r * a.cos(), r * a.sin(), z]
    }
}

pub fn add(a: V, b: V) -> V {
    [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
}
pub fn sub(a: V, b: V) -> V {
    [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
}
pub fn scale(a: V, s: f32) -> V {
    a.map(|x| x * s)
}
fn cross(a: V, b: V) -> V {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}
fn normalize(a: V) -> V {
    scale(a, 1.0 / (a[0] * a[0] + a[1] * a[1] + a[2] * a[2]).sqrt())
}

/// Triangles of similar size spread evenly through a cube.
pub fn uniform(n: usize) -> Vec<[V; 3]> {
    let mut rng = Rng(1);
    let size = 1.0 / (n as f32).cbrt();
    (0..n)
        .map(|_| {
            let p = [rng.unit(), rng.unit(), rng.unit()];
            [0; 3].map(|_| add(p, scale(rng.direction(), size * 0.7)))
        })
        .collect()
}

/// Dense and sparse clusters with triangle sizes spanning several orders of
/// magnitude, plus one long thin triangle in every hundred.
pub fn uneven(n: usize) -> Vec<[V; 3]> {
    let mut rng = Rng(2);
    let clusters: Vec<_> = (0..48)
        .map(|_| {
            let centre = [rng.unit(), rng.unit(), rng.unit()];
            (centre, 0.002 * 60f32.powf(rng.unit()))
        })
        .collect();
    (0..n)
        .map(|i| {
            // Squaring favours the first clusters.
            let u = rng.unit();
            let (centre, spread) = clusters[(u * u * 48.0) as usize];
            let p = [0; 3].map(|_| rng.normal() * spread);
            let p = add(centre, p);
            let size = spread * 0.03 * (0.8 * rng.normal()).exp();
            let mut t = [0; 3].map(|_| add(p, scale(rng.direction(), size)));
            if i % 100 == 0 {
                t[2] = add(t[2], scale(rng.direction(), 0.1));
            }
            t
        })
        .collect()
}

/// Clusters triangles near the origin so the benchmark tree exceeds 32 levels.
/// Every fourth triangle has its vertices about `1e-5` units from the origin.
pub fn deep(n: usize) -> Vec<[V; 3]> {
    let mut rng = Rng(5);
    (0..n)
        .map(|i| {
            let r = if i % 4 == 0 {
                0.0
            } else {
                0.5f32.powf(12.0 * rng.unit())
            };
            let p = rng.direction().map(|x| r * x.abs());
            let size = 0.01 * r + 1e-5;
            [0; 3].map(|_| add(p, scale(rng.direction(), size)))
        })
        .collect()
}

/// A connected hilly surface with about `n` triangles.
pub fn terrain(n: usize) -> Vec<[V; 3]> {
    let side = ((n / 2) as f32).sqrt() as usize;
    let point = |x: usize, y: usize| {
        let (u, v) = (x as f32 / side as f32, y as f32 / side as f32);
        let h = 0.08 * (9.0 * u).sin() * (7.0 * v).cos()
            + 0.02 * (41.0 * u + 13.0 * v).sin()
            + 0.004 * (190.0 * v - 77.0 * u).sin();
        [u, v, h]
    };
    let mut out = Vec::with_capacity(2 * side * side);
    for y in 0..side {
        for x in 0..side {
            let [a, b, c, d] = [
                point(x, y),
                point(x + 1, y),
                point(x, y + 1),
                point(x + 1, y + 1),
            ];
            out.push([a, b, d]);
            out.push([a, d, c]);
        }
    }
    out
}

/// Reads nine little-endian `f32` values per triangle.
pub fn load(path: &str) -> Vec<[V; 3]> {
    let bytes = std::fs::read(path).unwrap();
    let values: Vec<f32> = bytes
        .chunks_exact(4)
        .map(|b| f32::from_le_bytes(b.try_into().unwrap()))
        .collect();
    values
        .chunks_exact(9)
        .map(|v| [[v[0], v[1], v[2]], [v[3], v[4], v[5]], [v[6], v[7], v[8]]])
        .collect()
}

pub fn bounds(triangles: &[[V; 3]]) -> (V, V) {
    let mut low = [f32::MAX; 3];
    let mut high = [f32::MIN; 3];
    for p in triangles.iter().flatten() {
        for k in 0..3 {
            low[k] = low[k].min(p[k]);
            high[k] = high[k].max(p[k]);
        }
    }
    (low, high)
}

/// Eight words per query: origin, `t_min`, direction and `t_max` for a ray,
/// or low and high corners for a box.
pub type Query = [f32; 8];

/// Returns `(name, queries)` for three ray sets and two box sets. `order`
/// lists the triangles by position, so neighbouring queries stay close
/// together in the sets that follow it.
pub fn queries(tris: &[[V; 3]], order: &[u32], n: usize) -> Vec<(&'static str, Vec<Query>)> {
    let (low, high) = bounds(tris);
    let size = sub(high, low);
    let centre = scale(add(low, high), 0.5);
    let diagonal = (size[0] * size[0] + size[1] * size[1] + size[2] * size[2]).sqrt();
    let mut rng = Rng(3);
    let ray = |o: V, d: V, t: f32| [o[0], o[1], o[2], 0.0, d[0], d[1], d[2], t];

    // A pinhole camera looking at the whole mesh.
    let side = (n as f32).sqrt() as usize;
    let back = normalize([0.62, 0.48, 0.61]);
    let eye = add(centre, scale(back, diagonal));
    let right = normalize(cross([0.0, 0.0, 1.0], back));
    let up = cross(back, right);
    let camera = (0..side * side)
        .map(|i| {
            let x = (i % side) as f32 / side as f32 - 0.5;
            let y = (i / side) as f32 / side as f32 - 0.5;
            let d = add(scale(back, -1.0), add(scale(right, x), scale(up, y)));
            ray(eye, normalize(d), 4.0 * diagonal)
        })
        .collect();

    // Unrelated rays crossing the mesh.
    let random = (0..n)
        .map(|_| {
            let o = add(centre, scale(rng.direction(), diagonal));
            let to = [0, 1, 2].map(|k| low[k] + size[k] * rng.unit());
            ray(o, normalize(sub(to, o)), 4.0 * diagonal)
        })
        .collect();

    // Short rays starting near triangles, like those inside one voxel.
    let near = |i: usize| {
        let t = tris[order[i * order.len() / n] as usize];
        scale(add(t[0], add(t[1], t[2])), 1.0 / 3.0)
    };
    let largest = size[0].max(size[1]).max(size[2]);
    let cell = largest / (4.0 * (tris.len() as f32).cbrt());
    let short = (0..n)
        .map(|i| {
            let o = add(near(i), scale(rng.direction(), cell));
            ray(o, rng.direction(), 4.0 * cell)
        })
        .collect();
    let mut boxes = |edge: f32| {
        (0..n)
            .map(|i| {
                let c = add(near(i), scale(rng.direction(), 0.3 * edge));
                let (a, b) = (c.map(|x| x - 0.5 * edge), c.map(|x| x + 0.5 * edge));
                [a[0], a[1], a[2], 0.0, b[0], b[1], b[2], 0.0]
            })
            .collect()
    };
    // Start nearest-point searches near the surface or anywhere in the bounding box.
    // The last word stores the squared search radius.
    let limit = 16.0 * diagonal * diagonal;
    let point = |p: V| [p[0], p[1], p[2], 0.0, 0.0, 0.0, 0.0, limit];
    let mut rng = Rng(4);
    let surface = (0..n)
        .map(|i| point(add(near(i), scale(rng.direction(), cell))))
        .collect();
    let inside = (0..n)
        .map(|_| point([0, 1, 2].map(|k| low[k] + size[k] * rng.unit())))
        .collect();
    vec![
        ("near-surface", surface),
        ("near-random", inside),
        ("ray-camera", camera),
        ("ray-random", random),
        ("ray-short", short),
        ("box-small", boxes(cell)),
        ("box-large", boxes(8.0 * cell)),
    ]
}
