# Relatório de testes

| Ambiente | Verificação | Estado |
| --- | --- | --- |
| Linux x86_64 | C++17 com GCC e Clang 17, invariantes de ABI, versões, gate de hardware, percentis e gradiente | Passou |
| Linux x86_64 | ASan e UBSan na suíte do núcleo | Passou |
| Linux x86_64 | Clang Static Analyzer no núcleo | Executou sem diagnósticos |
| Linux x86_64 | Atualização, interrupção antes e depois da troca, finalização após commit e remoção repetida com primitivas de plataforma substituídas | Passou |
| Linux x86_64 | Comparação A/B com fixtures de tempo e rejeição de resultados inválidos | Passou |
| Linux x86_64 | Geração e identificação de fixtures VP8, VP9 e AV1 via FFmpeg/ffprobe | Passou |
| Linux x86_64 | Parsing dos fontes Swift, manifesto SwiftPM e execução da exportação JSON/CSV/TXT | Passou |
| macOS Intel runner | Xcode 16.4, SDK 15.5, build de teste e XCTest do app e framework | Passou no job macOS de `d16fee0` |
| macOS Intel runner | Build Release, estrutura dos PKGs, instalação, execução do inventário e remoção | A publicação exige aprovação desse job no SHA da tag |
| Acer físico, Tahoe e Sequoia | ABI em execução, mídia, painéis, Metal, suspensão e A/B | Pendente |

Na etapa inicial do núcleo, a compilação falhou pela ausência de interface e implementação. Após implementar as funções, as mesmas expectativas passaram. ShellCheck identificou a possibilidade de o FFmpeg consumir stdin do loop gerador, corrigida com `-nostdin`. A validação da recuperação detecta as fases de troca no estado de arquivos simulado, nos limites descritos no teste.

O manifesto SwiftPM inicialmente falhou ao usar a constante `.v15` com PackageDescription 5.10. A declaração passou após trocar para a forma de versão textual. O script de empacotamento confirmou a ausência de ferramentas macOS no Linux, retornando 69.

A primeira execução macOS encontrou uma colisão de nomes entre fontes Swift no filesystem do runner. A segunda encontrou o limite de inferência de uma expressão de relatório VideoToolbox. A execução seguinte passou pela etapa nativa após as duas correções. [Execução no macOS Intel](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48356223384)

## Lote 1 — perfil de cor

- Linux x86_64 com GCC. A suíte ICC aceitou o fixture RGB matricial e rejeitou LUT de vídeo, contagem e offsets inválidos, classe e espaço de cor incompatíveis, tags ausentes ou duplicadas e truncamento. A mesma suíte passou com ASan/UBSan. As regressões de compatibilidade, escopo do produto e transações passaram.
- O workflow verifica compilação nativa no Sequoia, validação de ICC no utilitário empacotado no Tahoe e rejeição de alteração executada como root. A atribuição ao painel CMN15F5, a reversão no dispositivo e a precisão de cor exigem qualificação física.

## Regressões do instalador

- O harness exercita falhas de extração, manifesto divergente e hash inválido. Também verifica que a mesma build evita nova extração, que uma falha na preparação do rollback preserva o app ativo e que uma falha na finalização preserva o diário.
- O smoke no Tahoe Intel coteja o manifesto interno do PKG com o do app assinado e verifica o caminho de reinstalação idêntica. A CI mede o comportamento do instalador. A execução da pilha gráfica no Acer continua pendente.

## Fase 2 (histórico)

- O commit com o XCTest diferencial falhou no runner macOS Intel pela ausência de `ActiveMedia`. O commit que implementou o motor passou no mesmo workflow, com dois MP4 decodificáveis, 60 frames em cada arm, timestamps de 30 Hz, hashes iguais antes da compressão, reutilização no pool e preservação do destino existente. [Teste inicial](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48364495083) · [Primeira execução funcional](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48364830784)
- O workflow de empacotamento reproduz o A/B em ambas as ordens com o executor do ZIP assinado ad hoc. A execução de `65012cf` passou nas duas ordens e no smoke de instalação, reinstalação e remoção. [Execução com A/B empacotado](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48365579743) · [Workflow Preview macOS](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/workflows/preview.yml)
- O fixture SDR de 1440 × 810 produziu um MP4 1280 × 720. O XCTest decodificou a saída e verificou as dimensões, três frames e valores aproximados de cor para um pixel conhecido. [Validação Tahoe](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48366700049)
- O Linux executou a suíte C++ com GCC, o harness de transações e os testes do comparador legado. A proposta no driver possui testes próprios do contrato e do ponto de publicação. [PR SurfacePitch](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/81)
- Acer A515-57, renderer Metal em Xe-LP, seleção real de hardware no encoder, compatibilidade do painel, desempenho físico e estabilidade prolongada seguem pendentes.
