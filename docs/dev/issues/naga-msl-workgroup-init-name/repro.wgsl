struct Inputs {
    @builtin(local_invocation_index) index: u32,
}

var<workgroup> scratch: u32;

fn store(index: u32) {
    scratch = index;
}

@compute @workgroup_size(1)
fn main(inputs: Inputs) {
    store(inputs.index);
}
