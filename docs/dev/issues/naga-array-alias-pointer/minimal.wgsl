// Rejected by Naga 30.0.2 and by the draft inline pass at 2227b0f; valid WGSL.
alias Plain = array<u32, 4>;

fn read(p: ptr<function, Plain>) -> u32 {
    return (*p)[0];
}

@compute @workgroup_size(1)
fn main() {
    var local: array<u32, 4>;
    _ = read(&local);
}
