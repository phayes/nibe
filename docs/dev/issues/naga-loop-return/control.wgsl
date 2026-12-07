// The same function, leaving the loop with `break` and returning after it.
// Naga 30.0.2 accepts it.
fn first_above(x: u32) -> u32 {
    var i = x;
    loop {
        if i > 3u {
            break;
        }
        i += 1u;
    }
    return i;
}

@group(0) @binding(0) var<storage, read_write> out: array<u32>;

@compute @workgroup_size(1)
fn main() {
    out[0] = first_above(out[1]);
}
