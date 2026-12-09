# Comparação diferencial da exportação

Use o mesmo executor, vídeo fonte não protegido, renderer, configuração de energia, brilho e temperatura inicial. No Acer controle também a revisão Enhanced, Graphics 0.4.6, macOS, painel, resolução, processos de fundo e alimentação. Registre a temperatura física em graus separadamente, pois o estado térmico do macOS é categórico.

| Braço | Intervenção | Implementação |
| --- | --- | --- |
| A | Inativa | Uma IOSurface BGRA solicitada diretamente por frame |
| B | Ativa | Empréstimo de um pool Core Video de até 16 buffers |
| C | Pendente | Combinação de intervenções qualificadas quando houver evidência para cada uma |

Na aba **Exportação de vídeo**, selecione o mesmo clip em todas as rodadas, escolha o renderizador e use **Executar A/B**. Alterne a ordem A→B e B→A em pelo menos três pares e exporte o JSON de cada rodada. Pelo terminal, `tests/hardware/capture.sh ab /caminho/wxge-probe clip.mp4 nova-pasta metal` grava os MP4, o relatório e o código de saída. A ordem `ba` é equivalente com B primeiro. Use um clip SDR BT.709 e repita com 1080p e 4K quando couberem nos limites de tempo e dimensões. Registre falhas e tentativas interrompidas junto com os pares válidos.

O relatório guarda ambiente, estados efetivos, SHA-256 de entrada, frames, resolução, comparação dos pixels prévios à compressão, medianas, P95, P99 e desvio padrão do serviço por frame. O serviço inclui aquisição do buffer, espera do pool, renderização e submissão ao writer. O tempo total inclui leitura, inicialização, hash de pixels e finalização. CPU é o tempo acumulado do processo durante o braço. O SHA-256 da entrada é conferido antes e depois do par e calculado fora dos braços. O fluxo verifica os pixels, enquanto o XCTest decodifica a saída e valida o número e a cadência dos frames. IDs de IOSurface observados permitem evidenciar reutilização junto com a política ativa. O contador de alocações diretas cobre apenas as chamadas explícitas do exportador. Cópias internas, pico de memória, energia consumida e seleção do codificador de hardware continuam sem medição.

O runner Intel executa o consumidor com Core Image em CPU e clip sintético. Qualificação Xe-LP, fluidez do desktop, visibilidade no painel, regressões de fullscreen e energia física seguem no roteiro do Acer. `tools/compare.py` permanece disponível para comparar tempos de sondas legadas. [Roteiro físico](../research/HARDWARE-QUALIFICATION.md)

## Medição no runner Intel

Execução de 9 de dezembro de 2026 no commit `65012cf`, macOS 26.6.1 `25G76`, Core i7-8700B, 14 GiB, Core Image em CPU. Cada braço exportou 60 frames de um clip sintético 96 × 64. Os SHA-256 de pixels antes da codificação coincidiram entre os braços nas duas ordens. Em cada execução A foram registradas 60 alocações diretas. Em cada execução B foram observadas cinco IOSurfaces, 55 reutilizações e zero esperas de pressão do pool. Os dois pares concluíram sem falha.

| Ordem | Braço | Mediana (ms) | P95 (ms) | P99 (ms) | Desvio padrão (ms) | Tempo total (s) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| A → B | A | 2,87 | 13,79 | 113,17 | 15,15 | 2,09 |
| A → B | B | 1,50 | 2,42 | 6,99 | 0,82 | 0,40 |
| B → A | B | 1,53 | 3,51 | 16,60 | 2,12 | 0,67 |
| B → A | A | 2,32 | 8,02 | 37,35 | 4,80 | 0,36 |

O tempo total variou com a ordem de execução. Esses dois pares demonstram a reutilização e a equivalência dos pixels no fixture do runner. A medição de benefício de tempo no Acer aguarda amostras físicas, controle térmico e análise de variabilidade. [Execução macOS](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48365579743) · [Capturas e vídeos](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/actions/runs/48365579743/artifacts/16313319924)
