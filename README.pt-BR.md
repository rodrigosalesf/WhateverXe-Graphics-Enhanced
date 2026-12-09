# WhateverXe Graphics Enhanced

[English](README.md) · [Compatibilidade](docs/COMPATIBILITY.md) · [Recuperação](docs/RECOVERY.md)

O WhateverXe Graphics Enhanced 1.0.0 Preview oferece diagnósticos gráficos sob demanda para a pilha Intel Xe-LP do WhateverXe. O app SwiftUI apresenta evidências de compatibilidade, executa cargas gráficas locais, compara tempos e exporta JSON, CSV e texto. O executor inicia com o usuário da sessão para cada solicitação e encerra após responder.

A referência inicial é o Acer Aspire A515-57 com GPU PCI `8086:46a3`, Sequoia 15.8 ou Tahoe 26.7 e WhateverXe Graphics 0.4.6. O perfil Conservador oferece inventário e testes locais de cor e IOSurface. O Experimental habilita cargas Metal e VideoToolbox quando as evidências da pilha coincidem com a matriz. Os dois perfis usam APIs públicas de user-space do macOS.

Execute `tests/unit/run.sh` e `tests/packaging/transaction.sh` em Linux ou macOS. No macOS Intel com Xcode, execute `xcrun swift test --arch x86_64` e `scripts/assemble-release.sh`. O workflow Preview está configurado para gerar e exercitar os dois pacotes em runner Intel. Consulte o relatório de testes para o estado da execução e a matriz para a qualificação física.

[Instalação](docs/INSTALLATION.md) · [Testes](docs/TEST-REPORT.md) · [Pesquisa](docs/RESEARCH-INDEX.md) · [Viabilidade](docs/FEASIBILITY.md)
