import Darwin
import Dispatch
import Foundation
import GraphicsEnhanced

let args = Array(CommandLine.arguments.dropFirst())
if let operation = args.first, ["export-video", "compare-video"].contains(operation) {
    let comparison = operation == "compare-video"
    guard args.count == 5, let renderer = ActiveMedia.Renderer(rawValue: args[2]) else { exit(64) }
    let mode: ActiveMedia.Mode
    if comparison {
        guard ["ab", "ba"].contains(args[1]) else { exit(64) }
        mode = args[1] == "ab" ? .original : .pooled
    } else {
        guard let requested = ActiveMedia.Mode(rawValue: args[1]) else { exit(64) }
        mode = requested
    }
    DispatchQueue.global().asyncAfter(deadline: .now() + (comparison ? 240 : 120)) { _exit(124) }
    do {
        let capture = try await ActiveCapture.run(source: URL(fileURLWithPath: args[3]),
                                                  destination: URL(fileURLWithPath: args[4]),
                                                  mode: mode, renderer: renderer, comparison: comparison)
        FileHandle.standardOutput.write(try capture.json())
        FileHandle.standardOutput.write(Data([10]))
        exit(capture.failed ? 2 : 0)
    } catch {
        let info = error as NSError
        FileHandle.standardError.write(Data("\(info.domain) (\(info.code))\n".utf8))
        exit(74)
    }
}
let fileMode = args.count == 4 && args[0] == "decode-file"
DispatchQueue.global().asyncAfter(deadline: .now() + 40) { _exit(124) }
if fileMode {
    guard let profile = Profile(rawValue: args[1]), ["hardware", "fallback"].contains(args[2]) else { exit(64) }
    let report = await Diagnostics.decodeFixture(URL(fileURLWithPath: args[3]), profile: profile,
                                                 requireHardware: args[2] == "hardware")
    emit(report)
}
guard args.count == 2 || args.count == 5,
      let workload = Workload(rawValue: args[0]), let profile = Profile(rawValue: args[1]) else {
    FileHandle.standardError.write(Data("Uso: wxge-probe <inspect|metal|surfaces|color|media> <conservative|experimental> [modo resolução hardware|fallback]\n".utf8))
    FileHandle.standardError.write(Data(("Uso: wxge-probe export-video original|pooled metal|software entrada saída.mp4\n" +
        "     wxge-probe compare-video ab|ba metal|software entrada nova-pasta\n").utf8))
    exit(64)
}
var media = MediaOptions()
if args.count == 5 {
    guard workload == .media, let mode = MediaOptions.Mode(rawValue: args[2]),
          let resolution = MediaOptions.Resolution(rawValue: args[3]),
          ["hardware", "fallback"].contains(args[4]) else { exit(64) }
    media = MediaOptions(mode: mode, resolution: resolution, allowFallback: args[4] == "fallback")
}
emit(Diagnostics.collect(workload, profile: profile, media: media))

func emit(_ report: Report) -> Never {
    do {
        FileHandle.standardOutput.write(try report.data(.json))
        FileHandle.standardOutput.write(Data([10]))
        exit(report.failed ? 2 : 0)
    } catch {
        exit(74)
    }
}
