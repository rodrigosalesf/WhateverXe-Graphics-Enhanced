import Foundation

struct SurfacePitchReceipt {
    static let key = "WhateverXeEnhancedSurfacePitchV1"

    enum Status: UInt32 {
        case inactive, pending, incompatible, routeInstalled, rollbackFailed, routeUnavailable

        var description: String {
            switch self {
            case .inactive: return "inativo"
            case .pending: return "solicitado, aguardando o acelerador"
            case .incompatible: return "incompatível"
            case .routeInstalled: return "rota instalada pelo driver"
            case .rollbackFailed: return "falha de rollback"
            case .routeUnavailable: return "rota indisponível"
            }
        }
    }

    let requested: Bool
    let status: Status
    let driverPCI: UInt32
    let configuration: String
    let revision: String?

    init?(_ data: Data) {
        let bytes = Array(data)
        guard bytes.count == 60 else { return nil }
        func word(_ offset: Int) -> UInt32 {
            (0..<4).reduce(0) { $0 | UInt32(bytes[offset + $1]) << ($1 * 8) }
        }
        let request = word(4)
        let build = word(16)
        guard word(0) == 1, request <= 1, let status = Status(rawValue: word(8)),
              (status == .inactive) == (request == 0), build == 1 || build == 2 else { return nil }
        let git = bytes[20..<60]
        if git.allSatisfy({ $0 == 0 }) {
            revision = nil
        } else {
            guard git.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else { return nil }
            revision = String(decoding: git, as: UTF8.self)
        }
        requested = request == 1
        self.status = status
        driverPCI = word(12)
        configuration = build == 1 ? "DEBUG" : "RELEASE"
    }

    var readings: [Reading] {
        [
            Reading("Integração", "Responsável por SurfacePitch", "WhateverXe-Enhanced"),
            Reading("Integração", "SurfacePitch solicitado", String(requested)),
            Reading("Integração", "SurfacePitch no driver", status.description),
            Reading("Integração", "Revisão Enhanced declarada pelo driver", revision ?? "indisponível"),
            Reading("Integração", "Configuração Enhanced", configuration),
            Reading("Integração", "PCI SurfacePitch", driverPCI == 0 ? "indisponível" :
                String(format: "%04x:%04x", driverPCI & 0xffff, driverPCI >> 16)),
            Reading("Integração", "Escopo SurfacePitch", "Caminho de encode H.264 normal admitido pelo driver"),
            Reading("Integração", "Desativação SurfacePitch", "Remover -wex-h264-pitch-fix e reiniciar")
        ]
    }
}
