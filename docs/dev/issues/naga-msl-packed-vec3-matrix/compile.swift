// Compiles each Metal file named on the command line and prints the outcome.
// It creates no command buffers and runs nothing on the GPU.
import Foundation
import Metal

let device = MTLCreateSystemDefaultDevice()!
for path in CommandLine.arguments.dropFirst() {
    let source = try String(contentsOfFile: path, encoding: .utf8)
    do {
        _ = try device.makeLibrary(source: source, options: nil)
        print("\(path): compiled")
    } catch {
        print("\(path): \(error.localizedDescription)")
    }
}
