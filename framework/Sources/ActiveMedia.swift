import AVFoundation
import CoreImage
import CoreVideo
import CryptoKit
import Darwin
import Foundation
import IOSurface
import Metal

public enum ActiveMedia {
    public static let schema = 1
    public static let intervention = "media.output-surface-pool.v1"
    public static let owner = "GraphicsEnhanced.ActiveMedia"
    private static let surfaceLimit = 16

    public enum Mode: String, Codable, Sendable { case original, pooled }
    public enum Renderer: String, Codable, Sendable { case metal, software }
    public enum State: String, Codable, Sendable { case inactive, active }

    public struct Timing: Codable, Sendable {
        public let medianMS: Double
        public let p95MS: Double
        public let p99MS: Double
        public let standardDeviationMS: Double

        init(_ samples: [Double]) {
            let sorted = samples.sorted()
            func percentile(_ fraction: Double) -> Double {
                sorted[Int(ceil(fraction * Double(sorted.count))) - 1]
            }
            let mean = sorted.reduce(0, +) / Double(sorted.count)
            medianMS = sorted.count.isMultiple(of: 2)
                ? (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
                : sorted[sorted.count / 2]
            p95MS = percentile(0.95)
            p99MS = percentile(0.99)
            standardDeviationMS = sqrt(sorted.reduce(0) { $0 + pow($1 - mean, 2) } / Double(sorted.count))
        }
    }

    public struct Evidence: Codable, Sendable {
        public let schema: Int
        public let intervention: String
        public let owner: String
        public let scope: String
        public let deactivation: String
        public let mode: Mode
        public let state: State
        public let renderer: Renderer
        public let rendererDevice: String?
        public let width: Int
        public let height: Int
        public let frames: Int
        public let explicitAllocations: Int
        public let pooledLeases: Int
        public let distinctSurfaces: Int?
        public let reusedLeases: Int
        public let poolBackpressureRetries: Int
        public let renderedSHA256: String?
        public let elapsedSeconds: Double
        public let throughputFPS: Double
        public let processCPUSeconds: Double
        public let serviceTime: Timing
        public let thermalBefore: Int
        public let thermalAfter: Int
    }

    public enum Failure: LocalizedError {
        case input, protectedMedia, unsupportedColor, invalidVideo, existingOutput, unavailableRenderer
        case allocation(CVReturn), reader, writer, backpressure, tooLong, missingSurface

        public var errorDescription: String? {
            switch self {
            case .input: return "Selecione um arquivo de vídeo local."
            case .protectedMedia: return "O vídeo está protegido."
            case .unsupportedColor: return "Esta exportação exige vídeo SDR com primárias BT.709 ou sem etiqueta."
            case .invalidVideo: return "Vídeo sem frames válidos ou com timestamps fora de ordem."
            case .existingOutput: return "O arquivo de destino já existe."
            case .unavailableRenderer: return "Nenhum dispositivo Metal disponível. Selecione Core Image em CPU para exportar."
            case .allocation(let code): return "Falha na alocação Core Video (\(code))."
            case .reader: return "Falha ao decodificar o vídeo."
            case .writer: return "Falha ao codificar o vídeo H.264."
            case .backpressure: return "O codificador deixou de liberar superfícies ou aceitar frames."
            case .tooLong: return "A exportação excedeu 18.000 frames."
            case .missingSurface: return "Core Video devolveu um buffer sem IOSurface."
            }
        }
    }

    /// Exports a video-only SDR MP4. The caller owns the job and its cancellation.
    public static func export(source: URL, destination: URL, mode: Mode, renderer: Renderer,
                              verifyPixels: Bool = true) async throws -> Evidence {
        guard source.isFileURL, destination.isFileURL,
              try source.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw Failure.input
        }
        let files = FileManager.default
        guard !files.fileExists(atPath: destination.path) else { throw Failure.existingOutput }

        let clock = ContinuousClock()
        let start = clock.now
        let cpuStart = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
        let thermalBefore = ProcessInfo.processInfo.thermalState.rawValue
        let asset = AVURLAsset(url: source)
        if try await asset.load(.hasProtectedContent) { throw Failure.protectedMedia }
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw Failure.invalidVideo }
        for format in try await track.load(.formatDescriptions) {
            let transfer = CMFormatDescriptionGetExtension(format, extensionKey: kCMFormatDescriptionExtension_TransferFunction) as? String
            let primaries = CMFormatDescriptionGetExtension(format, extensionKey: kCMFormatDescriptionExtension_ColorPrimaries) as? String
            let supportedTransfers = ["ITU_R_709_2", "SMPTE_240M_1995", "UseGamma", "sRGB", "IEC_sRGB", "Linear"]
            if let transfer, !supportedTransfers.contains(transfer) { throw Failure.unsupportedColor }
            if let primaries, primaries != "ITU_R_709_2" { throw Failure.unsupportedColor }
        }
        let size = try await track.load(.naturalSize)
        let transform = try await track.load(.preferredTransform)
        guard size.width >= 2, size.height >= 2, size.width <= 4096, size.height <= 4096 else {
            throw Failure.invalidVideo
        }
        let scale = min(1, min(1280 / size.width, 720 / size.height))
        let width = max(2, Int(size.width * scale) / 2 * 2)
        let height = max(2, Int(size.height * scale) / 2 * 2)
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        guard let color = CGColorSpace(name: CGColorSpace.itur_709) else { throw Failure.unsupportedColor }

        let device: MTLDevice?
        if renderer == .metal {
            device = Inventory.referenceDevice(for: MTLCopyAllDevices()) ?? MTLCreateSystemDefaultDevice()
        } else {
            device = nil
        }
        let options: [CIContextOption: Any] = [.cacheIntermediates: false, .useSoftwareRenderer: renderer == .software]
        let context: CIContext
        if let device {
            context = CIContext(mtlDevice: device, options: options)
        } else {
            guard renderer == .software else { throw Failure.unavailableRenderer }
            context = CIContext(options: options)
        }

        let reader = try AVAssetReader(asset: asset)
        let decoder = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ])
        decoder.alwaysCopiesSampleData = false
        guard reader.canAdd(decoder) else { throw Failure.reader }
        reader.add(decoder)

        // Keep partial files private. Publishing a hard link on the same volume is atomic
        // and fails if another process creates the destination while the job runs.
        let staging = destination.deletingLastPathComponent().appendingPathComponent(".wxge-\(UUID().uuidString)")
        try files.createDirectory(at: staging, withIntermediateDirectories: false,
                                  attributes: [.posixPermissions: 0o700])
        defer { try? files.removeItem(at: staging) }
        let temporaryOutput = staging.appendingPathComponent("video.mp4")
        let writer = try AVAssetWriter(outputURL: temporaryOutput, fileType: .mp4)
        let encoder = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2
            ]
        ])
        let oriented = bounds.applying(transform)
        encoder.transform = CGAffineTransform(a: transform.a, b: transform.b, c: transform.c, d: transform.d,
                                              tx: transform.tx - oriented.minX, ty: transform.ty - oriented.minY)
        let attributes: [String: Any] = [
            kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
            kCVPixelBufferMetalCompatibilityKey as String: renderer == .metal
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: encoder, sourcePixelBufferAttributes: attributes)
        guard writer.canAdd(encoder) else { throw Failure.writer }
        writer.add(encoder)
        defer {
            if reader.status == .reading { reader.cancelReading() }
            if writer.status == .writing { writer.cancelWriting() }
        }
        guard reader.startReading() else { throw reader.error ?? Failure.reader }
        guard writer.startWriting() else { throw writer.error ?? Failure.writer }
        writer.startSession(atSourceTime: .zero)

        var pool: CVPixelBufferPool?
        if mode == .pooled {
            let status = CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &pool)
            guard status == kCVReturnSuccess, pool != nil else { throw Failure.allocation(status) }
        }
        let poolLimits = [kCVPixelBufferPoolAllocationThresholdKey as String: surfaceLimit] as CFDictionary
        var surfaces = Set<IOSurfaceID>()
        var retries = 0
        var reused = 0
        var allocations = 0
        var timestamps: [Double] = []
        var hash = SHA256()
        var first = CMTime.invalid
        var previous = CMTime.invalid
        var lastDuration = CMTime.invalid

        while true {
            try Task.checkCancellation()
            let deadline = clock.now.advanced(by: .seconds(10))
            while !encoder.isReadyForMoreMediaData {
                guard writer.status == .writing else { throw writer.error ?? Failure.writer }
                guard clock.now < deadline else { throw Failure.backpressure }
                try await Task.sleep(for: .milliseconds(3))
            }
            guard let sample = decoder.copyNextSampleBuffer() else { break }
            guard timestamps.count < 18_000 else { throw Failure.tooLong }
            let pts = CMSampleBufferGetPresentationTimeStamp(sample)
            guard pts.isNumeric, !previous.isValid || pts > previous,
                  let input = CMSampleBufferGetImageBuffer(sample) else { throw Failure.invalidVideo }
            if !first.isValid { first = pts }
            previous = pts
            lastDuration = CMSampleBufferGetDuration(sample)
            let serviceStart = clock.now
            var output: CVPixelBuffer?
            if let pool {
                while true {
                    let status = CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(nil, pool, poolLimits, &output)
                    if status == kCVReturnSuccess { break }
                    guard status == kCVReturnWouldExceedAllocationThreshold else { throw Failure.allocation(status) }
                    guard writer.status == .writing else { throw writer.error ?? Failure.writer }
                    guard clock.now < deadline else { throw Failure.backpressure }
                    retries += 1
                    try await Task.sleep(for: .milliseconds(3))
                }
            } else {
                let status = CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA,
                                                 attributes as CFDictionary, &output)
                guard status == kCVReturnSuccess else { throw Failure.allocation(status) }
                allocations += 1
            }
            guard let output, let surface = CVPixelBufferGetIOSurface(output) else { throw Failure.missingSurface }
            // Baseline allocates directly. Only pool IDs are tracked, while the pool owns their lifetimes.
            if pool != nil, !surfaces.insert(IOSurfaceGetID(surface.takeUnretainedValue())).inserted { reused += 1 }
            let image = CIImage(cvPixelBuffer: input)
            let scaleX = bounds.width / image.extent.width
            let scaleY = bounds.height / image.extent.height
            let scaled = image.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY), highQualityDownsample: true)
            context.render(scaled, to: output, bounds: bounds, colorSpace: color)
            let serviceMS = milliseconds(serviceStart.duration(to: clock.now))
            if verifyPixels { try hashPixels(output, width: width, height: height, into: &hash) }
            let appendStart = clock.now
            guard adaptor.append(output, withPresentationTime: pts - first) else { throw writer.error ?? Failure.writer }
            timestamps.append(serviceMS + milliseconds(appendStart.duration(to: clock.now)))
        }
        guard reader.status == .completed else { throw reader.error ?? Failure.reader }
        guard !timestamps.isEmpty else { throw Failure.invalidVideo }
        if lastDuration.isNumeric, lastDuration > .zero {
            writer.endSession(atSourceTime: previous - first + lastDuration)
        }
        encoder.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? Failure.writer }
        try Task.checkCancellation()
        try files.linkItem(at: temporaryOutput, to: destination)

        let elapsed = milliseconds(start.duration(to: clock.now)) / 1_000
        return Evidence(schema: schema, intervention: intervention, owner: owner, scope: "selected-video-export",
                        deactivation: Mode.original.rawValue, mode: mode, state: pool == nil ? .inactive : .active,
                        renderer: renderer, rendererDevice: device?.name, width: width, height: height,
                        frames: timestamps.count, explicitAllocations: allocations,
                        pooledLeases: pool == nil ? 0 : timestamps.count,
                        distinctSurfaces: pool == nil ? nil : surfaces.count, reusedLeases: reused,
                        poolBackpressureRetries: retries,
                        renderedSHA256: verifyPixels ? hash.finalize().map { String(format: "%02x", $0) }.joined() : nil,
                        elapsedSeconds: elapsed, throughputFPS: Double(timestamps.count) / elapsed,
                        processCPUSeconds: Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - cpuStart) / 1e9,
                        serviceTime: Timing(timestamps), thermalBefore: thermalBefore,
                        thermalAfter: ProcessInfo.processInfo.thermalState.rawValue)
    }

    private static func milliseconds(_ duration: Duration) -> Double {
        let parts = duration.components
        return Double(parts.seconds) * 1_000 + Double(parts.attoseconds) / 1e15
    }

    private static func hashPixels(_ buffer: CVPixelBuffer, width: Int, height: Int, into hash: inout SHA256) throws {
        let status = CVPixelBufferLockBaseAddress(buffer, .readOnly)
        guard status == kCVReturnSuccess else { throw Failure.allocation(status) }
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { throw Failure.missingSurface }
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        for row in 0..<height {
            hash.update(bufferPointer: UnsafeRawBufferPointer(start: base + row * stride, count: width * 4))
        }
    }
}
