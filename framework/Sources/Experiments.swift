import AVFoundation
import CoreGraphics
import CoreMedia
import CoreVideo
import Dispatch
import Foundation
import IOSurface
import Metal
import NativeMedia
import WXCore

enum ProbeError: String, Error {
    case library, pipeline, allocation, encoder, timeout, execution, readback, colorSpace
}

public struct MediaOptions: Sendable {
    public enum Mode: String, CaseIterable, Sendable {
        case h264, h264LowLatency, hevcMain, hevcMain10
    }
    public enum Resolution: String, CaseIterable, Sendable {
        case hd = "1080", qhd = "1440", uhd = "2160"

        var dimensions: (Int32, Int32) {
            switch self {
            case .hd: return (1920, 1080)
            case .qhd: return (2560, 1440)
            case .uhd: return (3840, 2160)
            }
        }
    }
    public let mode: Mode
    public let resolution: Resolution
    public let allowFallback: Bool

    public init(mode: Mode = .h264, resolution: Resolution = .hd, allowFallback: Bool = false) {
        self.mode = mode
        self.resolution = resolution
        self.allowFallback = allowFallback
    }
}

public enum Diagnostics {
    public static func collect(_ workload: Workload, profile: Profile, media: MediaOptions = .init()) -> Report {
        let inventory = Inventory()
        var readings = inventory.readings
        var failed = false
        let active = inventory.allowed && profile == .experimental
        do {
            switch workload {
            case .inspect:
                break
            case .color:
                readings += try color()
            case .surfaces:
                readings += try surfaces()
            case .metal:
                if active, let device = inventory.referenceMetalDevice {
                    readings += try metal(device)
                } else {
                    failed = true
                    readings.append(Reading("Metal", "Execução", "bloqueada pela matriz ou pelo perfil"))
                }
            case .media:
                if active {
                    let result = mediaResult(media)
                    readings += result.0
                    failed = !result.1
                } else {
                    failed = true
                    readings.append(Reading("Vídeo", "Execução", "bloqueada pela matriz ou pelo perfil"))
                }
            }
        } catch {
            failed = true
            readings.append(Reading("Falha", "Etapa", (error as? ProbeError)?.rawValue ?? "indisponível"))
        }
        return Report(workload: workload, activeAllowed: inventory.allowed, failed: failed, readings: readings)
    }

    public static func decodeFixture(_ url: URL, profile: Profile, requireHardware: Bool) async -> Report {
        let inventory = Inventory()
        var readings = inventory.readings
        func report(_ failed: Bool, _ further: [Reading]) -> Report {
            Report(workload: .media, activeAllowed: inventory.allowed, failed: failed, readings: readings + further)
        }
        guard inventory.allowed, profile == .experimental else {
            return report(true, [Reading("Decode", "Execução", "bloqueada pela matriz ou pelo perfil")])
        }
        guard url.isFileURL,
              let resources = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
              resources.isRegularFile == true, let size = resources.fileSize, size > 0, size <= 32 * 1024 * 1024 else {
            return report(true, [Reading("Fixture", "Entrada", "arquivo local regular de até 32 MiB obrigatório")])
        }
        let asset = AVURLAsset(url: url)
        do {
            let tracks = try await asset.loadTracks(withMediaType: .video)
            guard tracks.count == 1, let track = tracks.first else {
                return report(true, [Reading("Fixture", "Demultiplexação", "uma única trilha de vídeo necessária")])
            }
            let reader = try AVAssetReader(asset: asset)
            let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
            guard reader.canAdd(output) else {
                return report(true, [Reading("Fixture", "Demultiplexação", "saída comprimida indisponível")])
            }
            reader.add(output)
            guard reader.startReading(), let sample = output.copyNextSampleBuffer(),
                  let format = CMSampleBufferGetFormatDescription(sample) else {
                return report(true, [Reading("Fixture", "Demultiplexação", "amostra comprimida indisponível")])
            }
            defer { reader.cancelReading() }
            let codec = CMFormatDescriptionGetMediaSubType(format)
            guard let name = Inventory.codecs.first(where: { $0.1 == codec })?.0 else {
                return report(true, [Reading("Fixture", "Codec demultiplexado", "fora da matriz de sondas")])
            }
            readings += [Reading("Fixture", "Codec demultiplexado", name),
                         Reading("Fixture", "Hardware obrigatório", String(requireHardware)),
                         Reading("Fixture", "Escopo", "primeira amostra comprimida; geometria do frame")]
            let stage = wx_media_decode_sample(sample, requireHardware)
            let verified = stage.createStatus == 0 && stage.submitStatus == 0 && stage.drainStatus == 0 &&
                stage.callbackStatus == 0 && stage.validatedFrames > 0 &&
                (!requireHardware || (stage.hardwarePropertyStatus == 0 && stage.hardwareUsed))
            return report(!verified, mediaStage("Decode", stage))
        } catch {
            return report(true, [Reading("Fixture", "Demultiplexação", "falha ao abrir a trilha de vídeo")])
        }
    }

    private static func statistics(_ values: [Double], name: String) -> [Reading] {
        var output = WXStatistics()
        let success = values.withUnsafeBufferPointer { wx_statistics($0.baseAddress, $0.count, &output) }
        guard success else { return [Reading("Tempo", name, "indisponível")] }
        return [Reading("Tempo", "\(name) amostras", String(output.count)),
                Reading("Tempo", "\(name) mediana (ms)", String(format: "%.4f", output.median)),
                Reading("Tempo", "\(name) P95 (ms)", String(format: "%.4f", output.p95)),
                Reading("Tempo", "\(name) P99 (ms)", String(format: "%.4f", output.p99))]
    }

    private static func metal(_ device: MTLDevice) throws -> [Reading] {
        let shader = """
        #include <metal_stdlib>
        using namespace metal;
        kernel void verify(device uint *out [[buffer(0)]], constant uint &seed [[buffer(1)]],
                           uint i [[thread_position_in_grid]]) {
            out[i] = (i * 1664525u + seed) ^ 0xa5a5a5a5u;
        }
        """
        let library: MTLLibrary
        do { library = try device.makeLibrary(source: shader, options: nil) }
        catch { throw ProbeError.library }
        guard let function = library.makeFunction(name: "verify") else { throw ProbeError.library }
        let pipeline: MTLComputePipelineState
        do { pipeline = try device.makeComputePipelineState(function: function) }
        catch { throw ProbeError.pipeline }
        let count = 8192
        guard let buffer = device.makeBuffer(length: count * MemoryLayout<UInt32>.stride, options: .storageModeShared),
              let queue = device.makeCommandQueue() else { throw ProbeError.allocation }
        let words = buffer.contents().bindMemory(to: UInt32.self, capacity: count)
        var hostTimes: [Double] = []
        var gpuTimes: [Double] = []
        for iteration in 0...100 {
            guard let command = queue.makeCommandBuffer(), let encoder = command.makeComputeCommandEncoder() else {
                throw ProbeError.encoder
            }
            var seed = UInt32(iteration) &* 7919
            encoder.setComputePipelineState(pipeline)
            encoder.setBuffer(buffer, offset: 0, index: 0)
            encoder.setBytes(&seed, length: MemoryLayout<UInt32>.stride, index: 1)
            let groupSize = min(64, pipeline.maxTotalThreadsPerThreadgroup)
            encoder.dispatchThreads(MTLSize(width: count, height: 1, depth: 1),
                                    threadsPerThreadgroup: MTLSize(width: groupSize, height: 1, depth: 1))
            encoder.endEncoding()
            let done = DispatchSemaphore(value: 0)
            command.addCompletedHandler { _ in done.signal() }
            let start = DispatchTime.now().uptimeNanoseconds
            command.commit()
            guard done.wait(timeout: .now() + .seconds(5)) == .success else { throw ProbeError.timeout }
            let end = DispatchTime.now().uptimeNanoseconds
            guard command.status == .completed else { throw ProbeError.execution }
            for index in 0..<count {
                let expected = ((UInt32(index) &* 1_664_525) &+ seed) ^ 0xa5a5a5a5
                guard words[index] == expected else { throw ProbeError.readback }
            }
            if iteration > 0 {
                hostTimes.append(Double(end - start) / 1_000_000)
                if command.gpuStartTime > 0 && command.gpuEndTime.isFinite && command.gpuEndTime > command.gpuStartTime {
                    gpuTimes.append((command.gpuEndTime - command.gpuStartTime) * 1_000)
                }
            }
        }
        return [Reading("Metal", "Compilação MSL, pipeline, submissão e leitura", "validados"),
                Reading("Metal", "Palavras verificadas por comando", String(count)),
                Reading("Metal", "Escopo", "compute local, 1 aquecimento e 100 amostras")] +
            statistics(hostTimes, name: "Host submissão–callback") + statistics(gpuTimes, name: "GPU command buffer")
    }

    static func surfaces() throws -> [Reading] {
        let width = 257
        let height = 128
        let attrs: [String: Any] = [kCVPixelBufferWidthKey as String: width,
                                    kCVPixelBufferHeightKey as String: height,
                                    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                                    kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]]
        var pool: CVPixelBufferPool?
        guard CVPixelBufferPoolCreate(nil, nil, attrs as CFDictionary, &pool) == kCVReturnSuccess,
              let pool else { throw ProbeError.allocation }
        var times: [Double] = []
        var rowBytes = 0
        for iteration in 0..<32 {
            var pixel: CVPixelBuffer?
            guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixel) == kCVReturnSuccess,
                  let pixel, let surface = CVPixelBufferGetIOSurface(pixel)?.takeUnretainedValue(),
                  CVPixelBufferLockBaseAddress(pixel, []) == kCVReturnSuccess else { throw ProbeError.allocation }
            defer { CVPixelBufferUnlockBaseAddress(pixel, []) }
            rowBytes = CVPixelBufferGetBytesPerRow(pixel)
            let address: UnsafeMutableRawPointer? = IOSurfaceGetBaseAddress(surface)
            guard rowBytes >= width * 4, IOSurfaceGetBytesPerRow(surface) == rowBytes,
                  let base = CVPixelBufferGetBaseAddress(pixel),
                  let view = address, view == base else { throw ProbeError.readback }
            let value = UInt8(iteration + 1)
            let start = DispatchTime.now().uptimeNanoseconds
            for y in 0..<height { memset(base.advanced(by: y * rowBytes), Int32(value), width * 4) }
            let end = DispatchTime.now().uptimeNanoseconds
            for y in 0..<height {
                let row = view.advanced(by: y * rowBytes).assumingMemoryBound(to: UInt8.self)
                guard (0..<(width * 4)).allSatisfy({ row[$0] == value }) else { throw ProbeError.readback }
            }
            times.append(Double(end - start) / 1_000_000)
        }
        return [Reading("IOSurface", "Pool próprio BGRA", "32 superfícies obtidas e verificadas sequencialmente"),
                Reading("IOSurface", "Stride (bytes)", String(rowBytes)),
                Reading("IOSurface", "Mapeamento CVPixelBuffer / IOSurface", "mesmo endereço local observado")] +
            statistics(times, name: "Escrita CPU dos bytes úteis")
    }

    static func color() throws -> [Reading] {
        guard let rgb = CGColorSpace(name: CGColorSpace.sRGB) else { throw ProbeError.colorSpace }
        let width = 64
        var source = [UInt8](repeating: 255, count: width * 4)
        for x in 0..<width {
            let code = wx_gradient_code(UInt32(x))
            for channel in 0..<3 { source[x * 4 + channel] = code }
        }
        let layout = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let provider = CGDataProvider(data: Data(source) as CFData),
              let image = CGImage(width: width, height: 1, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: rgb, bitmapInfo: CGBitmapInfo(rawValue: layout),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
              let context = CGContext(data: nil, width: width, height: 1, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: rgb, bitmapInfo: layout) else { throw ProbeError.allocation }
        context.setBlendMode(.copy)
        context.interpolationQuality = .none
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: 1))
        guard let buffer = context.data?.assumingMemoryBound(to: UInt8.self) else { throw ProbeError.allocation }
        let maxError = source.indices.map { abs(Int(source[$0]) - Int(buffer[$0])) }.max() ?? 0
        guard maxError <= 1 else { throw ProbeError.readback }
        return [Reading("Cor", "Rampa sRGB de seis bits em RGBA8", "64 níveis validados fora da tela"),
                Reading("Cor", "Maior erro absoluto", String(maxError)),
                Reading("Cor", "Tolerância por canal (códigos)", "1")]
    }

    private static func mediaResult(_ options: MediaOptions) -> ([Reading], Bool) {
        let (width, height) = options.resolution.dimensions
        let h264 = options.mode == .h264 || options.mode == .h264LowLatency
        let result = wx_media_roundtrip(h264 ? kCMVideoCodecType_H264 : kCMVideoCodecType_HEVC, width, height,
                                       options.mode == .hevcMain10, options.mode == .h264LowLatency, !options.allowFallback)
        let readings = [Reading("Vídeo", "Modo", options.mode.rawValue),
                        Reading("Vídeo", "Dimensões", "\(width) × \(height)"),
                        Reading("Vídeo", "Hardware obrigatório", String(!options.allowFallback)),
                        Reading("Vídeo", "Fonte IOSurface gerada", String(result.sourceCreated))]
        let encoded = mediaStage("Encode", result.encode)
        let decoded = mediaStage("Decode", result.decode)
        let stages = [result.encode, result.decode]
        let stagesSucceeded = stages.allSatisfy { stage in
            let apiSucceeded = stage.createStatus == 0 && stage.submitStatus == 0 &&
                stage.drainStatus == 0 && stage.callbackStatus == 0
            let usedHardware = stage.hardwarePropertyStatus == 0 && stage.hardwareUsed
            return apiSucceeded && (options.allowFallback || usedHardware)
        }
        let roundtripVerified = result.encode.outputFrames == 3 && result.decode.validatedFrames == 3
        return (readings + encoded + decoded, stagesSucceeded && roundtripVerified)
    }

    private static func mediaStage(_ name: String, _ value: WXMediaStage) -> [Reading] {
        func status(_ code: Int32) -> String { code == Int32.min ? "não executado" : String(code) }
        let hardware = value.hardwarePropertyStatus == 0 ? (value.hardwareUsed ? "hardware" : "software") : "indisponível"
        return [Reading(name, "Criação de sessão (OSStatus)", status(value.createStatus)),
                Reading(name, "Configuração (OSStatus)", status(value.settingsStatus)),
                Reading(name, "Submissão (OSStatus)", status(value.submitStatus)),
                Reading(name, "Conclusão (OSStatus)", status(value.drainStatus)),
                Reading(name, "Callback (OSStatus)", status(value.callbackStatus)),
                Reading(name, "Propriedade hardware (OSStatus)", status(value.hardwarePropertyStatus)),
                Reading(name, "Aceleração selecionada", hardware),
                Reading(name, "Frames de saída", String(value.outputFrames)),
                Reading(name, "Frames verificados", String(value.validatedFrames))]
    }
}
