# Compatibilidade

**Estado da entrega.** Preview com testes host e XCTest no runner macOS. A qualificação física no Acer permanece pendente.

| Configuração | Comportamento implementado | Evidência |
| --- | --- | --- |
| Intel x86_64, Sequoia ou Tahoe | Instalador admite inventário e sondas locais | Script e testes de estado Linux |
| Intel `8086:46a3`, Sequoia 15.8.x ou Tahoe 26.7.x | Perfil Experimental pode executar Metal e VT quando todos os pré-requisitos coincidem | Contrato host e código de observação |
| GPU diferente, dependência ausente, ABI divergente, hash divergente, AutoPkg sem recibos | O perfil Experimental bloqueia cargas Metal e VT. Inventário e testes CPU mantêm valor diagnóstico | Contrato host |
| Apple Silicon, Rosetta ou versões fora de Sequoia e Tahoe | O PKG rejeita o destino | Preflight do instalador |

A matriz requer WhateverXe carregado `0.8.7`, Lilu `1.7.2+` dentro da série 1.x, recibos Common e Sequoia/Tahoe `0.4.6`, AppleIntelTGLCompat carregado `0.8.1`, ABI `WhateverXeGraphicsABI` igual a 1, os dois drivers carregados, uma GPU Metal vinculada ao caminho PCI observado e quatro hashes selecionados em disco. O identificador de kext compartilhado e a versão publicada não distinguem o Enhanced CI739 do upstream ou de outro build 0.8.7. A identificação física do CI739 depende de registro externo do mantenedor. A conferência de hashes não caracteriza todo o payload nem comprova que as mesmas imagens estão ativas na AuxKC.

O Info.plist em disco, a presença de uma kext carregada, a publicação da ABI e a conclusão de workload aparecem como evidências distintas. A ABI 1 é publicada pelo plugin depois da ativação de Lilu e consumida pelo TGLCompat. O piso de ligação `0.5.0` do bundle de compatibilidade é um contrato diferente. O Companion faz leitura da propriedade publicada e mantém o modelo de integração em user-space. Nenhuma extensão complementar foi justificada pelo contrato.

Referência A/B inicial proposta para qualificação no painel eDP Acer de 6 bits. CI739 RELEASE `8f19810e8137f101ca24c17134bc2acc2b1bd74d` com Graphics 0.4.6. O CI486 é referência de recuperação do Enhanced e o CI762 permanece candidato. [CI739](https://github.com/rodrigosalesf/WhateverXe-Enhanced/releases/tag/enhanced-ci739-preview) · [Graphics 0.4.6](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6) · [CI762](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/80)

## Exportação ativa

O exportador local usa APIs públicas em macOS Intel Sequoia e Tahoe e tolera ausência de WhateverXe e Graphics para execução em VM ou outros hosts com suporte AVFoundation. Core Image em Metal requer um dispositivo reconhecido. O modo CPU é selecionável. Os guards de identidade, ABI e hashes acima são aplicados às cargas diagnósticas de hardware de referência e não servem para classificar o codificador escolhido pelo AVAssetWriter.

No Acer, mantenha a versão Enhanced já validada para o equipamento. A proposta SurfacePitch requer uma build Enhanced com o recibo v1, Graphics 0.4.6 e os guards do caminho H.264 normal. A evidência do runner e a matriz física devem ser registradas separadamente. [Contrato](INTEGRATION-CONTRACTS.md)
