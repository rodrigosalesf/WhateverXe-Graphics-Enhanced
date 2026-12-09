import CryptoKit
import Foundation
import IOKit.ps

public enum ActiveProfile: String, Codable, CaseIterable, Sendable {
    case original, conservative, enhanced, experimental

    public func mediaMode(experimentalPool: Bool) -> ActiveMedia.Mode {
        self == .experimental && experimentalPool ? .pooled : .original
    }
}

public struct ActiveCapture: Codable, Sendable {
    public struct Attempt: Codable, Sendable {
        public let requested: ActiveMedia.Mode
        public let result: ActiveMedia.Evidence?
        public let failure: String?
    }

    public let schema: Int
    public let capturedAt: Date
    public let sourceSHA256: String?
    public let sourceUnchanged: Bool?
    public let powerSource: String?
    public let lowPowerMode: Bool
    public let inventory: Report
    public let attempts: [Attempt]

    public var outputsMatch: Bool? {
        guard attempts.count == 2, sourceUnchanged == true,
              let first = attempts[0].result, let second = attempts[1].result,
              let hash = first.renderedSHA256, let otherHash = second.renderedSHA256 else { return nil }
        return first.width == second.width && first.height == second.height &&
            first.frames == second.frames && hash == otherHash
    }

    public var failed: Bool { attempts.contains { $0.failure != nil } || (attempts.count == 2 && outputsMatch != true) }

    public static func run(source: URL, destination: URL, mode: ActiveMedia.Mode, renderer: ActiveMedia.Renderer,
                           comparison: Bool = false) async throws -> Self {
        let capturedAt = Date()
        let inventory = Diagnostics.collect(.inspect, profile: .conservative)
        let lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        let power = IOPSCopyPowerSourcesInfo().flatMap {
            IOPSGetProvidingPowerSourceType($0.takeRetainedValue())?.takeUnretainedValue() as String?
        }
        let sourceHash = comparison ? try fingerprint(source) : nil
        let modes: [ActiveMedia.Mode] = comparison ? [mode, mode == .original ? .pooled : .original] : [mode]
        if comparison {
            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: false)
        }
        var attempts: [Attempt] = []
        for item in modes {
            let output = comparison ? destination.appendingPathComponent(item.rawValue + ".mp4") : destination
            do {
                let result = try await ActiveMedia.export(source: source, destination: output, mode: item,
                                                          renderer: renderer, verifyPixels: comparison)
                attempts.append(Attempt(requested: item, result: result, failure: nil))
            } catch {
                let detail: String
                if let failure = error as? ActiveMedia.Failure {
                    detail = failure.localizedDescription
                } else {
                    let info = error as NSError
                    detail = "\(info.domain) (\(info.code))"
                }
                attempts.append(Attempt(requested: item, result: nil, failure: detail))
            }
        }
        let sourceUnchanged = sourceHash.map { (try? fingerprint(source)) == $0 }
        return Self(schema: ActiveMedia.schema, capturedAt: capturedAt, sourceSHA256: sourceHash,
                    sourceUnchanged: sourceUnchanged, powerSource: power, lowPowerMode: lowPowerMode,
                    inventory: inventory, attempts: attempts)
    }

    public func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        return try encoder.encode(self)
    }

    private static func fingerprint(_ source: URL) throws -> String {
        guard source.isFileURL, try source.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw ActiveMedia.Failure.input
        }
        let file = try FileHandle(forReadingFrom: source)
        defer { try? file.close() }
        var hash = SHA256()
        while let bytes = try file.read(upToCount: 128 * 1024), !bytes.isEmpty {
            hash.update(data: bytes)
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
