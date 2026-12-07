override N: u32 = 4u;
override WORDS: u32 = 2u * N;
var<workgroup> words: array<u32, WORDS>;
override VALUE: u32 = 7u;

@compute @workgroup_size(1)
fn main() {
    words[0] = VALUE;
}
