# Qualidade de engenharia

| Ferramenta | Escopo e estado |
| --- | --- |
| GCC, Clang 17, ASan, UBSan, Clang Static Analyzer | Executados localmente no núcleo C++ |
| ShellCheck, Actionlint, Ruff | Executados localmente nos scripts e workflows |
| Swift 6.2.4 no Linux | Parsing, manifesto SwiftPM e teste executável de exportação. O SDK Apple e os frameworks nativos exigem o job macOS |
| XCTest, xcodebuild, pkgbuild, productbuild, pkgutil, codesign | Xcode e XCTest executados no runner Intel. PKGs verificados pelo gate de publicação |
| Clang-Tidy e Cppcheck | Configurados no workflow de qualidade |
| GitHub CodeQL e OpenSSF Scorecard CI | Jobs configurados para repositório público |
| OpenSSF Scorecard 5.2.1 local | Seis verificações executadas em checkout limpo. Licença recebeu 9/10, cinco demais receberam 10/10. O relatório local acompanha a entrega de código |
| PVS-Studio | Job manual configurado para runner autorizado com licença própria. Execução pendente |
| SonarQube Cloud, DeepSource, Qodana, SwiftLint, CodSpeed, GCovr, Codecov, TSan, libFuzzer, OSV, Trivy, Gitleaks, CodeRabbit | Sem execução registrada para esta versão |
| Dependabot e SPDX | Configuração de atualização das Actions e gerador de SBOM dos artefatos |
| Instruments, Metal System Trace, GPU Capture, powermetrics | Reservados à qualificação no ambiente físico |

Execução anterior no Enhanced pode registrar sucesso para outros escopos. CI762 executou TSan e Clang-Tidy/Cppcheck no upstream, com PVS-Studio e Scorecard pulados. O relato DeepSource C/C++ do PR #80 menciona ocorrências fora do diff. Os resultados do Enhanced não são gates aprovados do Companion. [CI762 Engineering Quality](https://github.com/rodrigosalesf/WhateverXe-Enhanced/actions/runs/48327683077) · [PR #80](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/80)

A execução remota de qualidade para `48834e2` concluiu Clang-Tidy, Cppcheck, ShellCheck, Scorecard e CodeQL para Actions, Python e o núcleo C/C++. A análise PVS-Studio permaneceu pulada. O Scorecard foi executado em modo local no checkout da branch. [Execução de Engineering quality](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48355528307)

## Fase 2

No GitHub Actions, Clang-Tidy, Cppcheck, ShellCheck, CodeQL (C/C++, Python e Actions) e Scorecard passaram na branch ativa. No checkout de `573e6d3`, o Scorecard registrou 9/10 em License e 10/10 nas cinco demais verificações selecionadas. O workflow registra PVS-Studio como pulado. A licença e o runner autorizado não estavam disponíveis para esta execução. O escopo CodeQL configurado não cobre Swift. O runner Intel usa XCTest para o exportador e valida o caminho real do executor empacotado. [Qualidade da branch ativa](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48365579785) · [Preview macOS](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/workflows/preview.yml)
