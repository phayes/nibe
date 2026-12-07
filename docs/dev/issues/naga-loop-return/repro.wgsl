// Valid WGSL: the loop has no `break`, so by WGSL's behavior analysis it
// always ends in `return`. Naga 30.0.2 rejects `first_above`.
fn first_above(x: u32) -> u32 {
    var i = x;
    loop {
        if i > 3u {
            return i;
        }
        i += 1u;
    }
}

@group(0) @binding(0) var<storage, read_write> out: array<u32>;

@compute @workgroup_size(1)
fn main() {
    out[0] = first_above(out[1]);
}
