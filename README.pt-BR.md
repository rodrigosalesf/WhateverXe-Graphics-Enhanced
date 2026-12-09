# WhateverXe Graphics Enhanced

[English](README.md) · [Compatibilidade](docs/COMPATIBILITY.md) · [Recuperação](docs/RECOVERY.md)

WhateverXe Graphics Enhanced 1.0.0 Preview oferece exportação local de vídeo e diagnósticos gráficos sob demanda em macOS Intel. Em **Exportação de vídeo**, selecione um clip SDR para exportar MP4 H.264 somente com vídeo. O perfil Experimental pode ativar um pool limitado de IOSurfaces reutilizáveis. Original restaura a alocação por frame. Execute A/B na mesma aba para comparar os pixels renderizados e exportar a evidência.

O alvo é o Acer Aspire A515-57 com GPU PCI `8086:46a3`, Sequoia 15.8 ou Tahoe 26.7 e WhateverXe Graphics 0.4.6. O app SwiftUI também informa a compatibilidade da pilha e executa diagnósticos opcionais de Metal, VideoToolbox, IOSurface e cor mediante um executor sob demanda.

Execute `tests/unit/run.sh` e `tests/packaging/transaction.sh` em Linux ou macOS. Em macOS Intel com Xcode, execute `xcrun swift test --arch x86_64` e `scripts/assemble-release.sh`. O workflow Preview compila e testa os dois pacotes em runner Intel. Consulte o relatório de testes e a matriz para verificar a qualificação física.


[Instalação](docs/INSTALLATION.md) · [Testes](docs/TEST-REPORT.md) · [Pesquisa](docs/RESEARCH-INDEX.md) · [Intervenções ativas](docs/ACTIVE-FEATURES.md) · [Contratos de integração](docs/INTEGRATION-CONTRACTS.md)
