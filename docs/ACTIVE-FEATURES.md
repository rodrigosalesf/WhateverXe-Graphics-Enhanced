# Estado das intervenções sistêmicas

| Caminho | Situação |
| --- | --- |
| Display / eDP / dithering | Estudar os caminhos E6 existentes no driver responsável; nenhuma intervenção nova nesta branch |
| ColorSync / caracterização de cor | Atribuição opt-in de ICC medido ao painel interno CMN15F5, com leitura de confirmação. Qualificação física pendente. [Ativação e reversão](DISPLAY-COLOR.md) |
| RPS e frame pacing | Estudar e preservar os guards do driver; nenhuma intervenção nova nesta branch |
| RCS / BCS / CCS / CSB | Correções pertencem ao driver proprietário do caminho; nenhuma intervenção nova nesta branch |
| H.264 SurfacePitch | Proposta de recibo experimental no PR #81 de WhateverXe-Enhanced; leitura não equivale a execução nem a melhoria nova |
| Diagnósticos e recuperação | Preservados como instrumentos de validação |
| Exportador local | Retirado do produto; histórico preservado na tag v1.0.0-preview-3 |

Benefícios de precisão de cor no painel físico aguardam medição. Consulte [SYSTEM-GRAPHICS.md](SYSTEM-GRAPHICS.md).
