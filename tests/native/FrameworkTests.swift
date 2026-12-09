import Foundation
import XCTest
@testable import GraphicsEnhanced

final class FrameworkTests: XCTestCase {
    func testPortableReport() throws {
        let original = Report(workload: .inspect, activeAllowed: false, failed: false,
                              readings: [Reading("Área", "Chave", "=\"quoted\"\nnext")])
        let received = try JSONDecoder().decode(Report.self, from: original.data(.json))
        XCTAssertEqual(received.schema, 1)
        XCTAssertEqual(received.readings.first?.value, original.readings.first?.value)
        let csv = String(decoding: try original.data(.csv), as: UTF8.self)
        XCTAssertTrue(csv.contains("\"'=\"\"quoted\"\"\nnext\""))
    }

    func testLocalColorAndSurfacePaths() throws {
        XCTAssertFalse(try Diagnostics.color().isEmpty)
        XCTAssertFalse(try Diagnostics.surfaces().isEmpty)
    }
}

extension FrameworkTests {
    func testSurfacePitchReceiptChecksVersionAndDoesNotInferUse() {
        let revision = String(repeating: "ba", count: 20)
        let words: [UInt8] = [1, 0, 0, 0, 1, 0, 0, 0, 3, 0, 0, 0, 0x86, 0x80, 0xa3, 0x46, 2, 0, 0, 0]
        let wire = Data(words + revision.utf8)
        let receipt = SurfacePitchReceipt(wire)
        XCTAssertEqual(receipt?.status, .routeInstalled)
        XCTAssertEqual(receipt?.revision, revision)
        XCTAssertEqual(receipt?.driverPCI, 0x46a38086)
        XCTAssertNil(SurfacePitchReceipt(wire.dropLast()))
        var incompatible = wire
        incompatible[0] = 2
        XCTAssertNil(SurfacePitchReceipt(incompatible))
        var unrequestedRoute = wire
        unrequestedRoute[4] = 0
        XCTAssertNil(SurfacePitchReceipt(unrequestedRoute))
        var unknownBuild = wire
        unknownBuild.replaceSubrange(20..<60, with: repeatElement(0 as UInt8, count: 40))
        XCTAssertNotNil(SurfacePitchReceipt(unknownBuild))
        XCTAssertNil(SurfacePitchReceipt(unknownBuild)?.revision)
    }
}
