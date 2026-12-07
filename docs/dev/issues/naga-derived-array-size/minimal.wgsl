override N: u32 = 4u;
var<workgroup> words: array<u32, 2u * N>;
override VALUE: u32 = 7u;

@compute @workgroup_size(1)
fn main() {
    words[0] = VALUE;
}
