import Darwin
import Dispatch
import Foundation
import Metal

func fail(_ stage: String) -> Never {
    FileHandle.standardError.write(Data("Falha: \(stage)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 2 else { fail("indique o .metallib compilado") }
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let count = 256
guard let device = MTLCreateSystemDefaultDevice() else { fail("GPU Metal indisponível") }
guard let library = try? device.makeLibrary(URL: url), let function = library.makeFunction(name: "square_probe") else {
    fail("carregamento de biblioteca/função")
}
print("Biblioteca localizada e função carregada")
guard let pipeline = try? device.makeComputePipelineState(function: function) else { fail("pipeline") }
print("Pipeline criado")
guard let buffer = device.makeBuffer(length: count * MemoryLayout<UInt32>.stride, options: .storageModeShared),
      let command = device.makeCommandQueue()?.makeCommandBuffer(),
      let encoder = command.makeComputeCommandEncoder() else { fail("alocação") }
encoder.setComputePipelineState(pipeline)
encoder.setBuffer(buffer, offset: 0, index: 0)
encoder.dispatchThreads(.init(width: count, height: 1, depth: 1),
                        threadsPerThreadgroup: .init(width: min(32, pipeline.maxTotalThreadsPerThreadgroup), height: 1, depth: 1))
encoder.endEncoding()
let ended = DispatchSemaphore(value: 0)
command.addCompletedHandler { _ in ended.signal() }
command.commit()
print("Comando submetido")
guard ended.wait(timeout: .now() + 5) == .success, command.status == .completed else { fail("conclusão") }
print("Comando concluído")
let words = buffer.contents().bindMemory(to: UInt32.self, capacity: count)
for index in 0..<count {
    guard words[index] == UInt32(index * index + 7) else { fail("comparação dos resultados") }
}
print("\(count) elementos verificados")
