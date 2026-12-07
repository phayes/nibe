struct Inputs {
    @builtin(local_invocation_index) index: u32,
}

var<workgroup> scratch: u32;

fn store(value: u32) {
    scratch = value;
}

@compute @workgroup_size(1)
fn main(inputs: Inputs) {
    store(inputs.index);
}
