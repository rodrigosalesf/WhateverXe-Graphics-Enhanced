import CoreGraphics
import CryptoKit
import Darwin
import Foundation
import IOKit
import Metal
import NativeMedia
import VideoToolbox
import WXCore

struct Inventory {
    static let wex = "org.b00t0x.WhateverXe"
    static let lilu = "as.vit9696.Lilu"
    static let compat = "org.b00t0x.AppleIntelTGLCompat"
    static let accelerator = "com.apple.driver.AppleIntelTGLGraphics"
    static let framebuffer = "com.apple.driver.AppleIntelTGLGraphicsFramebuffer"
    static let identifiers = [wex, lilu, compat, accelerator, framebuffer]
    static let codecs: [(String, CMVideoCodecType)] = [
        ("H.264", kCMVideoCodecType_H264), ("HEVC", kCMVideoCodecType_HEVC),
        ("VP8", 0x76703038), ("VP9", 0x76703039), ("AV1", 0x61763031)
    ]

    let readings: [Reading]
    let allowed: Bool
    let referenceMetalDevice: MTLDevice?

    static func uint32(_ entry: io_registry_entry_t, _ name: String) -> UInt32? {
        guard let data = IORegistryEntryCreateCFProperty(entry, name as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Data, data.count == 4 else { return nil }
        return data.enumerated().reduce(0) { $0 | UInt32($1.element) << ($1.offset * 8) }
    }

    static func sysctlUInt(_ name: String) -> UInt32? {
        var value: UInt32 = 0
        var size = MemoryLayout<UInt32>.size
        return sysctlbyname(name, &value, &size, nil, 0) == 0 ? value : nil
    }

    static func sysctlText(_ name: String) -> String? {
        var bytes = [UInt8](repeating: 0, count: 128)
        var size = bytes.count
        let status = bytes.withUnsafeMutableBytes { sysctlbyname(name, $0.baseAddress, &size, nil, 0) }
        guard status == 0, size > 1, size <= bytes.count, bytes[size - 1] == 0,
              bytes.prefix(size - 1).allSatisfy({ (32...126).contains($0) }) else { return nil }
        return String(decoding: bytes.prefix(size - 1), as: UTF8.self)
    }

    static func pciReference(_ entry: io_registry_entry_t) -> Bool {
        uint32(entry, "vendor-id") == 0x8086 && uint32(entry, "device-id") == 0x46a3 &&
            (uint32(entry, "class-code") ?? 0) >> 16 == 3
    }

    static func referenceDevice(for devices: [MTLDevice]) -> MTLDevice? {
        let matches = devices.filter { device in
            var entry = IOServiceGetMatchingService(kIOMainPortDefault, IORegistryEntryIDMatching(device.registryID))
            for _ in 0..<24 {
                guard entry != 0 else { return false }
                if IOObjectConformsTo(entry, "IOPCIDevice") != 0 {
                    defer { IOObjectRelease(entry) }
                    return pciReference(entry)
                }
                var parent: io_registry_entry_t = 0
                let result = IORegistryEntryGetParentEntry(entry, kIOServicePlane, &parent)
                IOObjectRelease(entry)
                guard result == KERN_SUCCESS else { return false }
                entry = parent
            }
            if entry != 0 { IOObjectRelease(entry) }
            return false
        }
        return matches.count == 1 ? matches[0] : nil
    }

    static func pciReadings() -> ([Reading], Bool) {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOPCIDevice"), &iterator)
                == KERN_SUCCESS else { return ([], false) }
        defer { IOObjectRelease(iterator) }
        var entries: Set<String> = []
        var found = false
        while true {
            let entry = IOIteratorNext(iterator)
            guard entry != 0 else { break }
            defer { IOObjectRelease(entry) }
            guard let type = uint32(entry, "class-code"), type >> 16 == 3,
                  let vendor = uint32(entry, "vendor-id"), let product = uint32(entry, "device-id"),
                  vendor <= UInt16.max, product <= UInt16.max else { continue }
            entries.insert(String(format: "%04x:%04x", vendor, product))
            found = found || pciReference(entry)
        }
        return (entries.sorted().map { Reading("Hardware", "GPU PCI", $0) }, found)
    }

    static func readReceipt(os: Int) -> String? {
        let osComponent = os == 26 ? "Tahoe" : "Sequoia"
        let receipts = ["Common", osComponent].map { component -> String? in
            let path = "/var/db/receipts/org.b00t0x.WhateverXe.\(component).plist"
            guard let contents = FileManager.default.contents(atPath: path),
                  let dict = (try? PropertyListSerialization.propertyList(from: contents, options: [], format: nil))
                    as? [String: Any] else { return nil }
            return dict["PackageVersion"] as? String
        }
        if let common = receipts[0], common == receipts[1] { return common }
        return nil
    }

    static func verifyPayload(os: Int) -> Bool {
        let hashes: [String: String] = [
            "/Library/Extensions/AppleIntelTGLCompat.kext/Contents/MacOS/AppleIntelTGLCompat":
                "796e041f7a923706bf5ea47933297d8a72ea22aeb6535809cba099727dc6232c",
            "/Library/Extensions/AppleIntelTGLGraphics.kext/Contents/MacOS/AppleIntelTGLGraphics":
                "6c8ab6cce50b9529679ee4fdf5b1c37d091677d945076f41cb4b7f8196c51449",
            "/Library/Extensions/AppleIntelTGLGraphicsFramebuffer.kext/Contents/MacOS/AppleIntelTGLGraphicsFramebuffer":
                os == 26 ? "115a4616e862228a8c82df6e52ba41ac02b9750f116352ff3575aadcc950888e"
                         : "1b9f425f46c2a833e3c819b1efc6b7be2f52eac80390f699f37b339d1134129f",
            "/Library/GPUBundles/AppleIntelTGLGraphicsVADriver.bundle/Contents/MacOS/AppleIntelTGLGraphicsVADriver":
                os == 26 ? "3eb19591d8b00c84771f3055f33c4765c33916bf56ea203283de9e6fe2a1cffd"
                         : "94dcbec21d307ef9d6141200c7c2e0b443e236564366b51aabd903674e267ab8"
        ]
        for (path, expected) in hashes {
            guard let file = FileHandle(forReadingAtPath: path) else { return false }
            defer { try? file.close() }
            var hash = SHA256()
            var total = 0
            do {
                while let block = try file.read(upToCount: 64 * 1024), !block.isEmpty {
                    total += block.count
                    guard total <= 64 * 1024 * 1024 else { return false }
                    hash.update(data: block)
                }
            } catch { return false }
            guard hash.finalize().map({ String(format: "%02x", $0) }).joined() == expected else { return false }
        }
        return true
    }

    static func thermalReading() -> String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return "nominal"
        case .fair: return "moderado"
        case .serious: return "sério"
        case .critical: return "crítico"
        @unknown default: return "indisponível"
        }
    }

    static func capabilities(_ device: MTLDevice) -> [Reading] {
        [Reading("Metal", "GPU integrada com memória unificada", String(device.hasUnifiedMemory)),
         Reading("Metal", "Mac GPU family 1", String(device.supportsFamily(.mac1))),
         Reading("Metal", "Mac GPU family 2", String(device.supportsFamily(.mac2))),
         Reading("Metal", "Metal 3 anunciado", String(device.supportsFamily(.metal3))),
         Reading("Metal", "Maior buffer (bytes)", String(device.maxBufferLength)),
         Reading("Metal", "Working set recomendado (bytes)", String(device.recommendedMaxWorkingSetSize))]
    }

    static func displayReadings() -> [Reading] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(min(count, 32)))
        let capacity = UInt32(displays.count)
        guard CGGetOnlineDisplayList(capacity, &displays, &count) == .success else { return [] }
        return displays.prefix(Int(count)).filter { CGDisplayIsBuiltin($0) != 0 }.flatMap { display in
            guard let mode = CGDisplayCopyDisplayMode(display) else { return [Reading("Tela", "Painel interno", "detectado")] }
            return [Reading("Tela", "Modo interno físico", "\(mode.pixelWidth) × \(mode.pixelHeight)"),
                    Reading("Tela", "Modo interno lógico", "\(mode.width) × \(mode.height)"),
                    Reading("Tela", "Frequência reportada (Hz)", mode.refreshRate > 0 ? String(mode.refreshRate) : "indisponível")]
        }
    }

    init() {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        #if arch(x86_64)
        let intel = Self.sysctlUInt("sysctl.proc_translated") != 1
        #else
        let intel = false
        #endif
        let pci = Self.pciReadings()
        let devices = MTLCopyAllDevices()
        referenceMetalDevice = Self.referenceDevice(for: devices)
        let root = IORegistryGetRootEntry(kIOMainPortDefault)
        let abi = root == 0 ? nil : Self.uint32(root, "WhateverXeGraphicsABI")
        let pitchData = root == 0 ? nil : IORegistryEntryCreateCFProperty(
            root, SurfacePitchReceipt.key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Data
        if root != 0 { IOObjectRelease(root) }

        let loaded = wx_copy_loaded_kexts(Self.identifiers as CFArray) as? [String: [String: Any]]
        func loadedVersion(_ identifier: String) -> String? {
            guard let value = loaded?[identifier]?["CFBundleVersion"] as? String, value.utf8.count <= 17 else { return nil }
            var parsed = WXVersion()
            return value.withCString { wx_parse_version($0, &parsed) } ? value : nil
        }
        let receipt = Self.readReceipt(os: os.majorVersion)
        let hashesMatch = (os.majorVersion == 15 || os.majorVersion == 26) && Self.verifyPayload(os: os.majorVersion)
        // AutoPkg does not issue a receipt. Selected file hashes alone cannot establish complete package identity.
        let input = WXCompatibilityInput(
            nativeIntel: intel, osMajor: UInt16(clamping: os.majorVersion), osMinor: UInt16(clamping: os.minorVersion),
            referenceGPU: pci.1, wex: version(loadedVersion(Self.wex)), lilu: version(loadedVersion(Self.lilu)),
            graphics: version(receipt), compat: version(loadedVersion(Self.compat)), activationABI: abi ?? 0,
            payloadMatches: hashesMatch
        )
        let flags = wx_compatibility(input)
        let expectedDrivers = loadedVersion(Self.accelerator) != nil && loadedVersion(Self.framebuffer) != nil
        allowed = flags == 0 && referenceMetalDevice != nil && expectedDrivers
        let reasons: [(UInt32, String)] = [
            (WXUnsupportedArchitecture, "x86_64 nativo necessário"), (WXUnsupportedOS, "macOS fora da matriz"),
            (WXUnknownGPU, "GPU PCI de referência não identificada"),
            (WXUnknownWex, "WhateverXe carregado fora da matriz ou indisponível"),
            (WXUnknownLilu, "Lilu carregado fora da matriz ou indisponível"),
            (WXUnknownGraphics, "recibos Graphics 0.4.6 ausentes ou divergentes"),
            (WXUnknownCompat, "TGLCompat carregado fora da matriz ou indisponível"),
            (WXUnknownABI, "ABI de ativação ausente ou diferente de 1"),
            (WXUnknownPayload, "hashes de executáveis de referência indisponíveis ou divergentes")
        ]
        var output = [
            Reading("Sistema", "macOS", "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"),
            Reading("Sistema", "Build macOS", Self.sysctlText("kern.osversion") ?? "indisponível"),
            Reading("Hardware", "CPU", Self.sysctlText("machdep.cpu.brand_string") ?? "indisponível"),
            Reading("Hardware", "Memória física (GiB)", String(Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824)),
            Reading("Hardware", "Intel nativo", String(intel)),
            Reading("Energia", "Estado térmico do sistema", Self.thermalReading()),
            Reading("Compatibilidade", "WhateverXe carregado (identificador compartilhado)", loadedVersion(Self.wex) ?? "indisponível"),
            Reading("Compatibilidade", "Lilu carregado", loadedVersion(Self.lilu) ?? "indisponível"),
            Reading("Compatibilidade", "AppleIntelTGLCompat carregado", loadedVersion(Self.compat) ?? "indisponível"),
            Reading("Compatibilidade", "Graphics nos recibos", receipt ?? "indisponível"),
            Reading("Compatibilidade", "ABI publicada", abi.map { String($0) } ?? "indisponível"),
            Reading("Compatibilidade", "SHA-256 de quatro executáveis em disco", hashesMatch ? "coincidem" : "sem confirmação"),
            Reading("Aceleração", "Dispositivos Metal enumerados", String(devices.count)),
            Reading("Aceleração", "GPU Metal vinculada à PCI de referência", referenceMetalDevice == nil ? "sem confirmação" : "detectada"),
            Reading("Compatibilidade", "Driver gráfico e framebuffer carregados", expectedDrivers ? "detectados" : "sem confirmação")
        ]
        output += reasons.filter { flags & $0.0 != 0 }.map { Reading("Bloqueio", "Pré-requisito", $0.1) }
        output += pci.0 + Self.displayReadings()
        if let device = referenceMetalDevice { output += Self.capabilities(device) }
        output += Self.codecs.map {
            Reading("Vídeo", "\($0.0) decode anunciado pelo sistema", String(VTIsHardwareDecodeSupported($0.1)))
        }
        if let pitchData, let pitch = SurfacePitchReceipt(pitchData) {
            output += pitch.readings
        } else {
            output.append(Reading("Integração", "SurfacePitch no driver",
                                  pitchData == nil ? "contrato indisponível" : "contrato incompatível"))
        }
        readings = output
    }
}
