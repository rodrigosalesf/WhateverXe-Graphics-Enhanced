import Foundation
import WXCore

public struct Reading: Codable, Sendable {
    public let area: String
    public let name: String
    public let value: String

    public init(_ area: String, _ name: String, _ value: String) {
        self.area = area
        self.name = name
        self.value = value
    }
}

public enum Profile: String, Codable, Sendable, CaseIterable {
    case conservative, experimental
}

public enum Workload: String, Codable, Sendable, CaseIterable {
    case inspect, metal, surfaces, color, media
}

public struct Report: Codable, Sendable {
    public let schema: Int
    public let workload: Workload
    public let capturedAt: Date
    public let activeAllowed: Bool
    public let failed: Bool
    public let readings: [Reading]

    public init(workload: Workload, activeAllowed: Bool, failed: Bool, readings: [Reading]) {
        schema = Int(WX_SCHEMA_VERSION)
        self.workload = workload
        capturedAt = Date()
        self.activeAllowed = activeAllowed
        self.failed = failed
        self.readings = readings
    }

    public enum Format: String, CaseIterable {
        case json, csv, txt
    }

    public func data(_ format: Format) throws -> Data {
        let metadata = [Reading("Relatório", "Schema", String(schema)),
                        Reading("Relatório", "Sonda", workload.rawValue),
                        Reading("Relatório", "Captura (UTC)", ISO8601DateFormatter().string(from: capturedAt)),
                        Reading("Relatório", "Pré-requisitos de GPU", String(activeAllowed)),
                        Reading("Relatório", "Falha", String(failed))]
        switch format {
        case .json:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(self)
        case .csv:
            let rows = [["area", "name", "value"]] + (metadata + readings).map { [$0.area, $0.name, $0.value] }
            let lines = rows.map { $0.map(Self.csvCell).joined(separator: ",") }
            return Data((lines.joined(separator: "\r\n") + "\r\n").utf8)
        case .txt:
            let lines = (metadata + readings).map { "\($0.area) / \($0.name) = \($0.value)" }
            return Data((lines.joined(separator: "\n") + "\n").utf8)
        }
    }

    private static func csvCell(_ value: String) -> String {
        let leading = value.drop(while: { $0.isWhitespace || $0.isNewline }).first
        let sanitized = leading.map { "=+-@".contains($0) } == true ? "'" + value : value
        return "\"" + sanitized.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

func version(_ text: String?) -> WXVersion {
    guard let text else { return WXVersion() }
    var result = WXVersion()
    _ = text.withCString { wx_parse_version($0, &result) }
    return result
}
