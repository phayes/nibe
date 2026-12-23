import Foundation
import Metal
let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
let input:[Float]=[15.349118,23.196524,0.5,1, 0.99995673,-0.0046459027,1,0.5, -0.19714339,-0.91896898,0.5,1, -8.7544937,-49.309864,1,0.5, -7.7162685,0.2234333,0.5,1, 0.7633208,0.31744546,1,0.5, -0.291161,0.47623166,1,0.5, 0.24718273,0.86925411,0.5,1]
for path in CommandLine.arguments.dropFirst() { for fast in [true,false] {
  let o = MTLCompileOptions(); o.languageVersion = .version4_0; o.preserveInvariance = true; o.mathMode = fast ? .fast : .safe
  let lib = try! device.makeLibrary(source: try! String(contentsOfFile: path, encoding: .utf8), options: o)
  let p = try! device.makeComputePipelineState(function: lib.makeFunction(name: lib.functionNames[0])!)
  let b = device.makeBuffer(length: 160, options: .storageModeShared)!, w = b.contents().bindMemory(to: Float.self, capacity: 40)
  var seen = Set<String>()
  for _ in 0..<50 { for i in 0..<40 { w[i] = i<32 ? input[i] : -99 }
    let c = queue.makeCommandBuffer()!, e = c.makeComputeCommandEncoder()!
    e.setComputePipelineState(p); e.setBuffer(b, offset: 0, index: 0)
    let one = MTLSize(width:1,height:1,depth:1); e.dispatchThreadgroups(one, threadsPerThreadgroup: one); e.endEncoding(); c.commit(); c.waitUntilCompleted()
    seen.insert(c.status == .completed ? (32..<40).map{String(format:"%.6g",w[$0])}.joined(separator:" ") : "aborted") }
  print(path, fast ? "fast" : "safe", seen) } }
