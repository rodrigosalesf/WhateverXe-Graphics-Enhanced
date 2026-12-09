import AppKit
import Foundation
import GraphicsEnhanced
import SwiftUI
import UniformTypeIdentifiers

@main
struct GraphicsApp: App {
    var body: some Scene {
        WindowGroup("WhateverXe Graphics Enhanced") {
            Dashboard().frame(minWidth: 760, minHeight: 540)
        }
    }
}

private struct Failure: Codable, Identifiable {
    let id = UUID()
    let date: Date
    let probe: String
    let detail: String

    enum CodingKeys: String, CodingKey {
        case date, probe, detail
    }
}

enum Worker {
    static func run(_ operation: Workload, profile: Profile, media: MediaOptions) async throws -> Report {
        var args = [operation.rawValue, profile.rawValue]
        if operation == .media {
            args += [media.mode.rawValue, media.resolution.rawValue, media.allowFallback ? "fallback" : "hardware"]
        }
        let report: Report = try await run(arguments: args)
        guard report.schema == 1, report.workload == operation else { throw NSError(domain: "Worker", code: 65) }
        return report
    }

    static func run<Result: Decodable & Sendable>(arguments: [String]) async throws -> Result {
        guard let executable = Bundle.main.url(forAuxiliaryExecutable: "wxge-probe") else {
            throw NSError(domain: "Worker", code: 66)
        }
        return try await Task.detached(priority: .userInitiated) {
            let process = Process()
            let output = Pipe()
            process.executableURL = executable
            process.arguments = arguments
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationReason == .exit, [0, 2].contains(process.terminationStatus),
                  data.count <= 128 * 1024 else {
                throw NSError(domain: "Worker", code: Int(process.terminationStatus))
            }
            return try JSONDecoder().decode(Result.self, from: data)
        }.value
    }
}

private struct Dashboard: View {
    @State private var profile = Profile.conservative
    @State private var workload = Workload.inspect
    @State private var mediaMode = MediaOptions.Mode.h264
    @State private var resolution = MediaOptions.Resolution.hd
    @State private var allowFallback = false
    @State private var result: Report?
    @State private var baseline: Report?
    @State private var running = false
    @State private var feedback = ""
    @State private var history: [Failure] = []
    @State private var exportFormat = Report.Format.json
    @AppStorage("failureHistoryV1") private var storedHistory = Data()

    private let availableWork = Workload.allCases
    private let sameMeasurement = Set(["Modo", "Dimensões", "Hardware obrigatório", "macOS", "Build macOS",
                                       "GPU PCI", "WhateverXe carregado (identificador compartilhado)",
                                       "Graphics nos recibos", "AppleIntelTGLCompat carregado", "Escopo"])

    var body: some View {
        TabView {
            ActiveMediaView().tabItem { Label("Exportação de vídeo", systemImage: "film") }
            diagnostics.tabItem { Label("Diagnósticos", systemImage: "waveform.path") }
            comparison.tabItem { Label("Tempos de sondas", systemImage: "chart.bar.xaxis") }
            failures.tabItem { Label("Falhas", systemImage: "list.bullet.rectangle") }
            recovery.tabItem { Label("Recuperação", systemImage: "lifepreserver") }
        }
        .padding(16)
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)) { _ in
            feedback = "O sistema retomou da suspensão. Atualize o inventário para comparar o estado."
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            feedback = "A configuração de tela mudou. Atualize o inventário para registrar o modo atual."
        }
        .task {
            history = (try? JSONDecoder().decode([Failure].self, from: storedHistory)) ?? []
            if result == nil && !running { await capture(.inspect) }
        }
    }

    private func title(_ item: Workload) -> String {
        switch item {
        case .inspect: return "Inventário e compatibilidade"
        case .metal: return "Metal e latência"
        case .surfaces: return "IOSurface e memória"
        case .color: return "Integridade de cor"
        case .media: return "VideoToolbox"
        }
    }

    private var diagnostics: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker("Perfil", selection: $profile) {
                    Text("Conservador").tag(Profile.conservative)
                    Text("Experimental").tag(Profile.experimental)
                }
                Picker("Sonda", selection: $workload) {
                    ForEach(availableWork, id: \.self) { item in Text(title(item)).tag(item) }
                }
                Button("Executar") { Task { await capture(workload) } }
                    .keyboardShortcut(.defaultAction)
            }.disabled(running)
            if workload == .media {
                HStack {
                    Picker("Modo", selection: $mediaMode) {
                        ForEach(MediaOptions.Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Resolução", selection: $resolution) {
                        ForEach(MediaOptions.Resolution.allCases, id: \.self) { Text($0.rawValue + "p").tag($0) }
                    }
                    Toggle("Permitir fallback", isOn: $allowFallback)
                }.disabled(running)
            }
            if running { ProgressView("Executando \(title(workload))…").controlSize(.small) }
            if !feedback.isEmpty { Text(feedback).foregroundStyle(.secondary) }
            if let result {
                Text(title(result.workload)).font(.headline)
                List {
                    ForEach(Array(result.readings.enumerated()), id: \.offset) { item in
                        LabeledContent("\(item.element.area) · \(item.element.name)", value: item.element.value)
                    }
                }
                HStack {
                    Picker("Formato", selection: $exportFormat) {
                        ForEach(Report.Format.allCases, id: \.self) { Text($0.rawValue.uppercased()).tag($0) }
                    }.fixedSize()
                    Button("Exportar relatório") { save(result) }
                    Button("Usar como referência") { baseline = result }
                        .disabled(result.failed)
                }
            }
        }.padding(12)
    }

    private var comparison: some View {
        VStack(alignment: .leading) {
            if let baseline, let result, baseline.capturedAt != result.capturedAt,
               baseline.workload == result.workload, !result.failed,
               baseline.readings.filter({ sameMeasurement.contains($0.name) }).map(rowIdentity) ==
               result.readings.filter({ sameMeasurement.contains($0.name) }).map(rowIdentity) {
                let metrics = baseline.readings.filter { $0.area == "Tempo" && $0.name.hasSuffix("(ms)") }
                if metrics.isEmpty { Text("Esta sonda não produziu métricas de tempo comparáveis.") }
                List(metrics, id: \.name) { before in
                    if let after = result.readings.first(where: { $0.area == before.area && $0.name == before.name }),
                       let left = Double(before.value), let right = Double(after.value) {
                        LabeledContent(before.name, value: String(format: "%.4f → %.4f ms (%+.4f ms)", left, right, right - left))
                    }
                }
            } else {
                Text("Salve uma execução como referência e repita a mesma sonda com as mesmas opções.")
                    .foregroundStyle(.secondary)
            }
        }.padding(12)
    }

    private func rowIdentity(_ row: Reading) -> String { "\(row.area)/\(row.name)/\(row.value)" }

    private var failures: some View {
        VStack(alignment: .leading) {
            if history.isEmpty { Text("Sem falhas de sondas registradas neste perfil de usuário.").foregroundStyle(.secondary) }
            List(history) { entry in
                LabeledContent(entry.probe, value: "\(entry.date.formatted()) · \(entry.detail)")
            }
            Button("Limpar histórico", role: .destructive) { history = []; storedHistory = Data() }
                .disabled(history.isEmpty)
        }.padding(12)
    }

    private var recovery: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Desative as sondas Metal e VideoToolbox selecionando o perfil Conservador.")
            Button("Ativar perfil Conservador") { profile = .conservative }.disabled(running)
            Text("Use WhateverXe-Graphics-Enhanced-Uninstaller.pkg para remover o aplicativo e seu executor. Consulte RECOVERY.md para recuperar uma atualização interrompida.")
            Text("O histórico local pode ser apagado na aba Falhas.")
            Spacer()
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
    }

    @MainActor
    private func capture(_ operation: Workload) async {
        guard !running else { return }
        running = true
        feedback = ""
        defer { running = false }
        do {
            let options = MediaOptions(mode: mediaMode, resolution: resolution, allowFallback: allowFallback)
            let report = try await Worker.run(operation, profile: profile, media: options)
            result = report
            if report.failed { record(operation, detail: "Sonda bloqueada ou falhou. Consulte o relatório.") }
        } catch {
            let code = (error as NSError).code
            feedback = code == 124 ? "A sonda excedeu o limite de 40 segundos." : "O executor terminou sem um relatório (código \(code))."
            record(operation, detail: feedback)
        }
    }

    private func record(_ workload: Workload, detail: String) {
        history.insert(Failure(date: .now, probe: title(workload), detail: detail), at: 0)
        history = Array(history.prefix(50))
        if let data = try? JSONEncoder().encode(history) { storedHistory = data }
    }

    private func save(_ report: Report) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "wxge-\(report.workload.rawValue).\(exportFormat.rawValue)"
        switch exportFormat {
        case .json: panel.allowedContentTypes = [.json]
        case .csv: panel.allowedContentTypes = [.commaSeparatedText]
        case .txt: panel.allowedContentTypes = [.plainText]
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try report.data(exportFormat).write(to: url, options: .atomic) }
        catch { feedback = "Falha ao exportar o relatório." }
    }
}
