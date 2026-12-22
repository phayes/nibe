// Dispatches Metal kernels repeatedly with the same inputs, without wgpu, and
// counts dispatches whose four result words are not all zero.
//
// Usage: ./run DISPATCHES FILE.metal...
import Foundation
import Metal

let count = Int(CommandLine.arguments[1])!
let device = MTLCreateSystemDefaultDevice()!
let queue = device.makeCommandQueue()!
print(device.name, ProcessInfo.processInfo.operatingSystemVersionString)
setvbuf(stdout, nil, _IONBF, 0)

for path in CommandLine.arguments.dropFirst(2) {
    let source = try! String(contentsOfFile: path, encoding: .utf8)
    for fast in [true, false] {
        // The options wgpu sets, apart from the math mode.
        let options = MTLCompileOptions()
        options.languageVersion = .version4_0
        options.preserveInvariance = true
        options.mathMode = fast ? .fast : .safe
        let library = try! device.makeLibrary(source: source, options: options)
        let pipeline = try! device.makeComputePipelineState(
            function: library.makeFunction(name: library.functionNames[0])!)

        // Buffer 0 holds the results. Buffer 1 holds its size in bytes, which
        // Naga's bounds checks read.
        let results = device.makeBuffer(length: 16, options: .storageModeShared)!
        let sizes = device.makeBuffer(length: 16, options: .storageModeShared)!
        sizes.contents().storeBytes(of: UInt32(16), as: UInt32.self)
        let words = results.contents().bindMemory(to: UInt32.self, capacity: 4)

        var wrong = 0, impossible = 0, failed = 0
        var examples = [[UInt32]]()
        let one = MTLSize(width: 1, height: 1, depth: 1)
        for _ in 0..<count {
            for i in 0..<4 { words[i] = 0xaaaa_aaaa }
            let buffer = queue.makeCommandBuffer()!
            let encoder = buffer.makeComputeCommandEncoder()!
            encoder.setComputePipelineState(pipeline)
            encoder.setBuffer(results, offset: 0, index: 0)
            encoder.setBuffer(sizes, offset: 0, index: 1)
            encoder.dispatchThreadgroups(one, threadsPerThreadgroup: one)
            encoder.endEncoding()
            buffer.commit()
            buffer.waitUntilCompleted()
            if buffer.status != .completed { failed += 1; continue }

            let got = (0..<4).map { words[$0] }
            if got != [0, 0, 0, 0] {
                wrong += 1
                if got.contains(where: { $0 > 31 }) { impossible += 1 }
                if examples.count < 2 { examples.append(got) }
            }
        }
        let name = (path as NSString).lastPathComponent
        print(name, fast ? "fast" : "safe", "dispatches", count, "wrong", wrong, "above31", impossible, "aborted", failed, examples)
    }
}
