import Foundation

@main
struct Contract {
    static func main() throws {
        let reading = Reading("Área", "Campo", "=\"valor\"\nseguinte")
        let original = Report(workload: .inspect, activeAllowed: false, failed: false, readings: [reading])
        let decoded = try JSONDecoder().decode(Report.self, from: original.data(.json))
        precondition(decoded.schema == 1 && decoded.readings.first?.value == reading.value)
        let csv = String(decoding: try original.data(.csv), as: UTF8.self)
        precondition(csv.contains("\"'=\"\"valor\"\"\nseguinte\""))
        let text = String(decoding: try original.data(.txt), as: UTF8.self)
        precondition(text.contains("Área / Campo ="))
        print("Swift JSON, CSV and text export contracts passed")
    }
}
