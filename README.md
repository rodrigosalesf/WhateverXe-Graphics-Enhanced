# WhateverXe Graphics Enhanced

[Português (Brasil)](README.pt-BR.md) · [Compatibility](docs/COMPATIBILITY.md) · [Recovery](docs/RECOVERY.md)

This development branch targets system-wide graphics improvements through the driver that owns each graphics path. The Preview 3 local video exporter is retired from the product; its implementation and results remain on the previous branch and release. The current app is a secondary diagnostic and validation tool. The package includes an opt-in ColorSync assignment for a measured ICC profile on the internal CMN15F5 display. Physical color qualification is pending. See [activation and rollback](docs/DISPLAY-COLOR.md). Builds are development artifacts only; this branch does not publish releases.

The hardware target is the Acer Aspire A515-57 with GPU PCI ID `8086:46a3`, Sequoia 15.8 or Tahoe 26.7 and WhateverXe Graphics 0.4.6. The SwiftUI app also reports stack compatibility and runs opt-in Metal, VideoToolbox, IOSurface and color diagnostics through an on-demand worker.

Run `tests/unit/run.sh` and `tests/packaging/transaction.sh` on Linux or macOS. On Intel macOS with Xcode, run `xcrun swift test --arch x86_64` and `scripts/assemble-release.sh`. The Preview workflow is configured to build and exercise both packages on an Intel runner. See the test report for actual execution status and the compatibility matrix for hardware qualification.

[Installation](docs/INSTALLATION.md) · [Test report](docs/TEST-REPORT.md) · [Research index](docs/RESEARCH-INDEX.md) · [Active features](docs/ACTIVE-FEATURES.md) · [Integration contracts](docs/INTEGRATION-CONTRACTS.md)
