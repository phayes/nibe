// Standalone reproduction. Build it as `src/main.rs` of a binary crate whose
// `Cargo.toml` has one of:
//
//     [dependencies]
//     naga = { version = "=30.0.2", features = ["wgsl-in"] }
//     naga = { git = "https://github.com/phayes/wgpu", rev = "2227b0f3898bc606d07ef5c5614961d49741beba", features = ["wgsl-in"] }
//
// The second is the draft inline pass (gfx-rs/wgpu#10355) that Nibe's tooling
// builds against; only it accepts the workgroup pointer parameters of cases A to
// F, so Naga 30.0.2 rejects those for that reason instead. Cases G to J use
// function-space pointers and values, which both accept.
//
// Each case declares storage one way and passes it to a function whose parameter
// names its type another way. Observed output on the draft inline pass (G to J
// pass or fail the same way on 30.0.2, which reports G's failure in validation):
//
//     A workgroup: alias param, written-out var (override length): ERR
//     B workgroup: written-out param, alias var (override length): ERR
//     C workgroup: alias param, alias var (override length): ok
//     D workgroup: written-out param and var (override length): ok
//     E workgroup: alias param, written-out var (constant length): ERR
//     F workgroup: two aliases of the same array (override length): ERR
//     G function: alias param, written-out var (constant length): ERR
//     H function: alias param, written-out var, of a struct: ok
//     I function: alias param, written-out var, of a vector: ok
//     J value: alias param, written-out argument (constant length): ok

use naga::valid::{Capabilities, ValidationFlags, Validator};

const HEAD: &str = "override BINS: u32 = 16u;
struct Pair { a: u32, b: u32 }
alias Bins = array<atomic<u32>, BINS>;
alias Other = array<atomic<u32>, BINS>;
alias Fixed = array<atomic<u32>, 16>;
alias Plain = array<u32, 4>;
alias PairAlias = Pair;
alias Vector = vec4<u32>;
";

fn run(name: &str, body: &str) {
    let src = format!("{HEAD}{body}");
    let module = match naga::front::wgsl::parse_str(&src) {
        Ok(module) => module,
        Err(e) => {
            println!("{name}: ERR {}", e.message());
            return;
        }
    };
    let mut validator = Validator::new(ValidationFlags::all(), Capabilities::all());
    match validator.validate(&module) {
        Ok(_) => println!("{name}: ok"),
        Err(e) => {
            // Print the innermost cause, which names the rejected argument.
            let mut cause: &dyn std::error::Error = e.as_inner();
            while let Some(next) = cause.source() {
                cause = next;
            }
            println!("{name}: ERR validation: {cause}");
        }
    }
}

// A workgroup array declared as `var`, passed to a parameter of type `param`.
fn workgroup(name: &str, param: &str, var: &str) {
    run(
        name,
        &format!(
            "fn add(bins: ptr<workgroup, {param}>) {{ atomicAdd(&(*bins)[0], 1u); }}
var<workgroup> storage: {var};
@compute @workgroup_size(1) fn main() {{ add(&storage); }}"
        ),
    );
}

// A function-space variable of type `var`, passed to a parameter of type `param`.
fn function(name: &str, param: &str, var: &str) {
    run(
        name,
        &format!(
            "fn read(p: ptr<function, {param}>) -> u32 {{ return 0u; }}
@compute @workgroup_size(1) fn main() {{ var local: {var}; _ = read(&local); }}"
        ),
    );
}

fn main() {
    let spelled = "array<atomic<u32>, BINS>";
    workgroup("A workgroup: alias param, written-out var (override length)", "Bins", spelled);
    workgroup("B workgroup: written-out param, alias var (override length)", spelled, "Bins");
    workgroup("C workgroup: alias param, alias var (override length)", "Bins", "Bins");
    workgroup("D workgroup: written-out param and var (override length)", spelled, spelled);
    workgroup(
        "E workgroup: alias param, written-out var (constant length)",
        "Fixed",
        "array<atomic<u32>, 16>",
    );
    workgroup("F workgroup: two aliases of the same array (override length)", "Bins", "Other");
    function(
        "G function: alias param, written-out var (constant length)",
        "Plain",
        "array<u32, 4>",
    );
    function("H function: alias param, written-out var, of a struct", "PairAlias", "Pair");
    function("I function: alias param, written-out var, of a vector", "Vector", "vec4<u32>");
    run(
        "J value: alias param, written-out argument (constant length)",
        "fn first(a: Plain) -> u32 { return a[0]; }
@compute @workgroup_size(1) fn main() { _ = first(array<u32, 4>(1u, 2u, 3u, 4u)); }",
    );
}
