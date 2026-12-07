import Foundation
import Metal

// Compile only: no command buffers or GPU dispatches.
guard CommandLine.arguments.count == 2 else {
    fatalError("usage: compile <directory containing repro.metal and control.metal>")
}
guard let device = MTLCreateSystemDefaultDevice() else {
    fatalError("no Metal device")
}
print("Device: \(device.name)")
var reproduced = false
var controlPassed = false
for name in ["repro", "control"] {
    let path = CommandLine.arguments[1] + "/" + name + ".metal"
    let source = try String(contentsOfFile: path, encoding: .utf8)
    do {
        _ = try device.makeLibrary(source: source, options: nil)
        print("\(name): compiled")
        if name == "control" { controlPassed = true }
    } catch {
        print("\(name): \(error)")
        if name == "repro" {
            reproduced = String(describing: error).contains("use of undeclared identifier 'index'")
        }
    }
}
guard reproduced && controlPassed else {
    fatalError("expected the index error in repro and successful compilation of control")
}
print("Reproduced the naming defect; control passed.")
