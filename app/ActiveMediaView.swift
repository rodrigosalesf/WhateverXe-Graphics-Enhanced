import AppKit
import GraphicsEnhanced
import SwiftUI
import UniformTypeIdentifiers

struct ActiveMediaView: View {
    @AppStorage("activeProfileV1") private var profile = ActiveProfile.original
    @AppStorage("previousActiveProfileV1") private var previous = ActiveProfile.original
    @AppStorage("activeSurfacePoolV1") private var pool = false
    @State private var renderer = ActiveMedia.Renderer.metal
    @State private var firstArm = "ab"
    @State private var input: URL?
    @State private var result: ActiveCapture?
    @State private var output: URL?
    @State private var feedback = ""
    @State private var running = false

    private var mode: ActiveMedia.Mode { profile.mediaMode(experimentalPool: pool) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker("Perfil", selection: Binding(get: { profile }, set: { selectProfile($0) })) {
                    Text("Original").tag(ActiveProfile.original)
                    Text("Conservador").tag(ActiveProfile.conservative)
                    Text("Enhanced").tag(ActiveProfile.enhanced)
                    Text("Experimental").tag(ActiveProfile.experimental)
                }.fixedSize()
                Button("Restaurar anterior") { selectProfile(previous) }.disabled(previous == profile)
                Button("Desativar melhorias") { selectProfile(.original) }.disabled(profile == .original)
            }.disabled(running)

            if profile == .experimental {
                Toggle("Reutilizar superfícies de saída", isOn: $pool).disabled(running)
                Text("Experimental no Acer. Até 16 superfícies simultâneas no pool.").foregroundStyle(.secondary)
            }

            HStack {
                Button("Selecionar vídeo…", action: selectInput)
                if let input { Text(input.lastPathComponent).lineLimit(1) }
                Spacer()
                Picker("Renderização", selection: $renderer) {
                    Text("Core Image em Metal").tag(ActiveMedia.Renderer.metal)
                    Text("Core Image em CPU").tag(ActiveMedia.Renderer.software)
                }.fixedSize()
            }.disabled(running)

            Text("Exporta MP4 H.264 SDR, até 1280 × 720, somente vídeo.")
                .foregroundStyle(.secondary)
            LabeledContent("Reutilização solicitada", value: mode == .pooled ? "Ativa na próxima exportação" : "Inativa")
            HStack {
                Button("Exportar vídeo…") { chooseOutput(comparison: false) }
                Button("Executar A/B…") { chooseOutput(comparison: true) }
                Picker("Ordem A/B", selection: $firstArm) {
                    Text("A → B").tag("ab")
                    Text("B → A").tag("ba")
                }.fixedSize()
            }.disabled(running || input == nil)

            if running { ProgressView("Processando vídeo…").controlSize(.small) }
            if !feedback.isEmpty { Text(feedback).foregroundStyle(.secondary) }
            if let result {
                report(result)
                HStack {
                    if let output {
                        Button("Mostrar destino") { NSWorkspace.shared.activateFileViewerSelecting([output]) }
                    }
                    Button("Exportar relatório JSON…") { save(result) }
                }
            } else {
                Spacer(minLength: 0)
            }
        }.padding(12)
    }

    private func report(_ result: ActiveCapture) -> some View {
        List {
            ForEach(Array(result.attempts.enumerated()), id: \.offset) { item in
                Section(item.element.requested == .pooled ? "Pool ativado · B" : "Original · A") {
                    if let evidence = item.element.result {
                        LabeledContent("Estado aplicado", value: evidence.state == .active ? "Ativo" : "Inativo")
                        LabeledContent("Componente", value: evidence.owner)
                        LabeledContent("Frames exportados", value: String(evidence.frames))
                        LabeledContent("Alocações diretas", value: String(evidence.explicitAllocations))
                        LabeledContent("Empréstimos reutilizados", value: String(evidence.reusedLeases))
                        if let surfaces = evidence.distinctSurfaces {
                            LabeledContent("IOSurfaces observadas no pool", value: String(surfaces))
                        }
                        LabeledContent("Serviço P95", value: evidence.serviceTime.p95MS.formatted() + " ms")
                    } else {
                        LabeledContent("Falha", value: item.element.failure ?? "Sem evidência")
                    }
                }
            }
            if let matches = result.outputsMatch {
                LabeledContent("Pixels antes da codificação", value: matches ? "Iguais" : "Divergentes")
            }
        }
    }

    private func selectProfile(_ new: ActiveProfile) {
        guard new != profile else { return }
        previous = profile
        profile = new
    }

    private func selectInput() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.movie, .mpeg4Movie, .quickTimeMovie]
        guard panel.runModal() == .OK else { return }
        input = panel.url
    }

    private func chooseOutput(comparison: Bool) {
        guard let input, !running else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = comparison ? "wxge-comparacao" : "wxge-video.mp4"
        if !comparison { panel.allowedContentTypes = [.mpeg4Movie] }
        guard panel.runModal() == .OK, let destination = panel.url else { return }
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            feedback = "Escolha um nome novo para preservar os arquivos existentes."
            return
        }
        let args = [comparison ? "compare-video" : "export-video", comparison ? firstArm : mode.rawValue,
                    renderer.rawValue, input.path, destination.path]
        Task { await execute(args, destination: destination) }
    }

    @MainActor
    private func execute(_ args: [String], destination: URL) async {
        guard !running else { return }
        running = true
        feedback = ""
        result = nil
        output = nil
        defer { running = false }
        do {
            let capture: ActiveCapture = try await Worker.run(arguments: args)
            guard capture.schema == ActiveMedia.schema else { throw NSError(domain: "Worker", code: 65) }
            result = capture
            output = FileManager.default.fileExists(atPath: destination.path) ? destination : nil
            if capture.failed { feedback = "A execução registrou falha ou divergência. Exporte o relatório." }
        } catch {
            feedback = (error as NSError).code == 124 ? "A exportação atingiu o limite de tempo." :
                "O executor terminou sem um relatório (código \((error as NSError).code))."
        }
    }

    private func save(_ capture: ActiveCapture) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "wxge-video.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try capture.json().write(to: url, options: .atomic) }
        catch { feedback = "Falha ao exportar o relatório." }
    }
}
