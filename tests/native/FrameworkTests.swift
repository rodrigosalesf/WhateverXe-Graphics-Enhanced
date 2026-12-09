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
