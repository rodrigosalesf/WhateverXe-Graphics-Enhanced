# WhateverXe Graphics Enhanced

[English](README.md) · [Compatibilidade](docs/COMPATIBILITY.md) · [Recuperação](docs/RECOVERY.md)

Esta branch de desenvolvimento tem como objetivo melhorias gráficas sistêmicas, integradas ao driver responsável por cada caminho. O exportador local de vídeo da Preview 3 foi retirado do produto; sua implementação e resultados permanecem na branch e release anteriores. O aplicativo atual é ferramenta secundária de diagnóstico e validação. O pacote inclui a atribuição opt-in de um ICC medido via ColorSync à tela interna CMN15F5. A qualificação física de cor está pendente. Consulte [ativação e reversão](docs/DISPLAY-COLOR.md). As builds são artefatos de desenvolvimento; esta branch não publica releases.

O alvo é o Acer Aspire A515-57 com GPU PCI `8086:46a3`, Sequoia 15.8 ou Tahoe 26.7 e WhateverXe Graphics 0.4.6. O app SwiftUI também informa a compatibilidade da pilha e executa diagnósticos opcionais de Metal, VideoToolbox, IOSurface e cor mediante um executor sob demanda.

Execute `tests/unit/run.sh` e `tests/packaging/transaction.sh` em Linux ou macOS. Em macOS Intel com Xcode, execute `xcrun swift test --arch x86_64` e `scripts/assemble-release.sh`. O workflow Preview compila e testa os dois pacotes em runner Intel. Consulte o relatório de testes e a matriz para verificar a qualificação física.

[Instalação](docs/INSTALLATION.md) · [Testes](docs/TEST-REPORT.md) · [Pesquisa](docs/RESEARCH-INDEX.md) · [Intervenções ativas](docs/ACTIVE-FEATURES.md) · [Contratos de integração](docs/INTEGRATION-CONTRACTS.md)
