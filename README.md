# WhateverXe Graphics Enhanced

[Português (Brasil)](README.pt-BR.md) · [Compatibility](docs/COMPATIBILITY.md) · [Recovery](docs/RECOVERY.md)

WhateverXe Graphics Enhanced 1.0.0 Preview provides on-demand graphics diagnostics for the Intel Xe-LP WhateverXe stack. The native SwiftUI app displays compatibility evidence, runs local graphics workloads, compares timings and exports JSON, CSV and text. The worker starts as the logged-in user for each request and exits when the request finishes.

The initial hardware target is the Acer Aspire A515-57 with GPU PCI ID `8086:46a3`, Sequoia 15.8 or Tahoe 26.7 and WhateverXe Graphics 0.4.6. The default conservative profile uses inventory, color and IOSurface checks. The experimental profile admits Metal and VideoToolbox workloads after matching stack evidence. Both profiles use public macOS user-space APIs.

Run `tests/unit/run.sh` and `tests/packaging/transaction.sh` on Linux or macOS. On Intel macOS with Xcode, run `xcrun swift test --arch x86_64` and `scripts/assemble-release.sh`. The Preview workflow is configured to build and exercise both packages on an Intel runner. See the test report for actual execution status and the compatibility matrix for hardware qualification.

[Installation](docs/INSTALLATION.md) · [Test report](docs/TEST-REPORT.md) · [Research index](docs/RESEARCH-INDEX.md) · [Feasibility](docs/FEASIBILITY.md)
