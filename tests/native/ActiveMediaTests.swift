import AVFoundation
import CoreVideo
import Foundation
import XCTest
@testable import GraphicsEnhanced

final class ActiveMediaTests: XCTestCase {
    func testExportReusesSurfacesAndPreservesRenderedFrames() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appendingPathComponent("source.mp4")
        let original = root.appendingPathComponent("original.mp4")
        let pooled = root.appendingPathComponent("pooled.mp4")
        try await makeClip(source)
        if let fixture = ProcessInfo.processInfo.environment["WXGE_MEDIA_FIXTURE"] {
            try FileManager.default.copyItem(at: source, to: URL(fileURLWithPath: fixture))
        }

        let a = try await ActiveMedia.export(source: source, destination: original,
                                             mode: .original, renderer: .software)
        let b = try await ActiveMedia.export(source: source, destination: pooled,
                                             mode: .pooled, renderer: .software)

        XCTAssertEqual(a.state, .inactive)
        XCTAssertEqual(b.state, .active)
        XCTAssertEqual(a.frames, 60)
        XCTAssertEqual(a.frames, b.frames)
        XCTAssertEqual(a.renderedSHA256, b.renderedSHA256)
        XCTAssertEqual(a.explicitAllocations, 60)
        XCTAssertEqual(b.explicitAllocations, 0)
        XCTAssertGreaterThan(b.reusedLeases, 0)
        XCTAssertLessThanOrEqual(try XCTUnwrap(b.distinctSurfaces), 16)
        XCTAssertLessThan(try XCTUnwrap(b.distinctSurfaces), a.frames)
        for output in [original, pooled] {
            let asset = AVURLAsset(url: output)
            let tracks = try await asset.loadTracks(withMediaType: .video)
            let track = try XCTUnwrap(tracks.first)
            let dimensions = try await track.load(.naturalSize)
            XCTAssertEqual(dimensions, CGSize(width: 96, height: 64))
            let reader = try AVAssetReader(asset: asset)
            let decoded = AVAssetReaderTrackOutput(track: track,
                outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
            reader.add(decoded)
            XCTAssertTrue(reader.startReading())
            var frames = 0
            while let frame = decoded.copyNextSampleBuffer() {
                XCTAssertNotNil(CMSampleBufferGetImageBuffer(frame))
                XCTAssertEqual(CMSampleBufferGetPresentationTimeStamp(frame), CMTime(value: Int64(frames), timescale: 30))
                frames += 1
            }
            XCTAssertEqual(frames, 60)
            XCTAssertEqual(reader.status, .completed)
        }

        let saved = try Data(contentsOf: pooled)
        do {
            _ = try await ActiveMedia.export(source: source, destination: pooled,
                                             mode: .original, renderer: .software)
            XCTFail("Existing exports must be preserved")
        } catch {
            XCTAssertEqual(try Data(contentsOf: pooled), saved)
        }
    }

    func testNoOutputIsPublishedForUnreadableVideo() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let clip = root.appendingPathComponent("broken.mp4")
        let output = root.appendingPathComponent("output.mp4")
        try Data([0, 1, 2]).write(to: clip)
        do {
            _ = try await ActiveMedia.export(source: clip, destination: output, mode: .pooled, renderer: .software)
            XCTFail("Invalid input should fail before publication")
        } catch {
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), ["broken.mp4"])
        }
    }

    func testProfileMapsToConservativeDefaults() {
        for profile in [ActiveProfile.original, .conservative, .enhanced] {
            XCTAssertEqual(profile.mediaMode(experimentalPool: true), .original)
        }
        XCTAssertEqual(ActiveProfile.experimental.mediaMode(experimentalPool: false), .original)
        XCTAssertEqual(ActiveProfile.experimental.mediaMode(experimentalPool: true), .pooled)
    }

    func testExportDownscalesSDRVideoAndPreservesRepresentativeColor() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appendingPathComponent("large.mp4")
        let output = root.appendingPathComponent("scaled.mp4")
        try await makeClip(source, width: 1440, height: 810, frameCount: 3)
        let evidence = try await ActiveMedia.export(source: source, destination: output,
                                                    mode: .pooled, renderer: .software)
        XCTAssertEqual(evidence.width, 1280)
        XCTAssertEqual(evidence.height, 720)
        XCTAssertEqual(evidence.frames, 3)
        let asset = AVURLAsset(url: output)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        let track = try XCTUnwrap(tracks.first)
        let reader = try AVAssetReader(asset: asset)
        let decoded = AVAssetReaderTrackOutput(track: track,
            outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
        reader.add(decoded)
        XCTAssertTrue(reader.startReading())
        let sample = try XCTUnwrap(decoded.copyNextSampleBuffer())
        let frame = try XCTUnwrap(CMSampleBufferGetImageBuffer(sample))
        XCTAssertEqual(CVPixelBufferGetWidth(frame), 1280)
        XCTAssertEqual(CVPixelBufferGetHeight(frame), 720)
        XCTAssertEqual(CVPixelBufferLockBaseAddress(frame, .readOnly), kCVReturnSuccess)
        defer { CVPixelBufferUnlockBaseAddress(frame, .readOnly) }
        let pixels = try XCTUnwrap(CVPixelBufferGetBaseAddress(frame)).assumingMemoryBound(to: UInt8.self)
        let center = 360 * CVPixelBufferGetBytesPerRow(frame) + 640 * 4
        XCTAssertEqual(Double(pixels[center]), 100, accuracy: 30)
        XCTAssertEqual(Double(pixels[center + 1]), 100, accuracy: 30)
        XCTAssertLessThan(Int(pixels[center + 2]), 30)
    }

    private func makeClip(_ url: URL, width: Int = 96, height: Int = 64, frameCount: Int = 60) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height
        ])
        writer.add(input)
        XCTAssertTrue(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for index in 0..<frameCount {
            for _ in 0..<1_000 where !input.isReadyForMoreMediaData {
                try await Task.sleep(for: .milliseconds(2))
            }
            var frame: CVPixelBuffer?
            XCTAssertEqual(CVPixelBufferPoolCreatePixelBuffer(nil, try XCTUnwrap(adaptor.pixelBufferPool), &frame), 0)
            let buffer = try XCTUnwrap(frame)
            CVPixelBufferLockBaseAddress(buffer, [])
            let data = try XCTUnwrap(CVPixelBufferGetBaseAddress(buffer)).assumingMemoryBound(to: UInt8.self)
            let stride = CVPixelBufferGetBytesPerRow(buffer)
            for row in 0..<height {
                for column in 0..<width {
                    let offset = row * stride + column * 4
                    data[offset] = UInt8((row * 200 / height + index) % 256)
                    data[offset + 1] = UInt8(column * 200 / width)
                    data[offset + 2] = UInt8(index * 4)
                    data[offset + 3] = 255
                }
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(index), timescale: 30)) else {
                throw try XCTUnwrap(writer.error)
            }
        }
        input.markAsFinished()
        await writer.finishWriting()
        XCTAssertEqual(writer.status, .completed)
    }
}
