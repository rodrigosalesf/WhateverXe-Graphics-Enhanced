# WhateverXe Graphics Enhanced

Keep diagnostics opt-in, bounded and provenance-aware. Record host, VM and physical evidence separately. Protect the compatibility gates with negative tests. Use public APIs and keep display, power, EFI and kext ownership with the original stack. Never bundle third-party driver binaries, user logs or secrets.

Run the portable tests and transaction harness before submitting changes. Use the macOS workflow for native app, library and PKG checks. Keep the English and Brazilian Portuguese READMEs aligned. Update COMPATIBILITY, TEST-REPORT and KNOWN-ISSUES when evidence changes. Keep all new driver integration proposals outside the release packaging path.

## System-wide product scope

Do not add a video editor, renderer, export feature or app-local performance feature to the product. Preserve diagnostic probes as validation tools only. Route each proposed system intervention to the driver owning the affected path. No release publication from this development branch until a system-wide intervention is independently reviewed and qualified with evidence on the target hardware; do not re-enable automatic publication merely because a build succeeds. See docs/SYSTEM-GRAPHICS.md. Do not change EFI, signing, platform security or proprietary binaries automatically.
