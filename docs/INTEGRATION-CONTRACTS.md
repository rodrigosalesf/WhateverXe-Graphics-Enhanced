# Contratos de integração ativa

## Perfil de monitor pelo ColorSync

O candidato usa a identidade da tela e as APIs públicas de associação de perfil do ColorSync. Veja [o contrato de ativação e restauração](DISPLAY-COLOR.md).

## Integração com o dono de SurfacePitch

A proposta para o código aberto acrescenta a propriedade IORegistry `WhateverXeEnhancedSurfacePitchV1` à raiz. A ABI de ativação `WhateverXeGraphicsABI = 1`, o contrato de ligação do TGLCompat e os guards do driver continuam sendo as bases de compatibilidade da pilha. O app lê o recibo como evidência declarada pelo driver.

| Bytes | Campo |
| --- | --- |
| 0–3 | Schema 1 |
| 4–7 | Solicitação do boot, 0 ou 1 |
| 8–11 | Estado. 0 inativo, 1 aguardando, 2 incompatível, 3 rota instalada, 4 falha de rollback, 5 rota indisponível |
| 12–15 | Identidade PCI publicada pelo dono. Vendor nos 16 bits inferiores, device nos 16 superiores |
| 16–19 | Configuração da build. 1 DEBUG, 2 RELEASE |
| 20–59 | SHA Git hexadecimal minúsculo ou zeros binários quando indisponível |

Os inteiros usam little-endian. Estados ou versões desconhecidos são rejeitados. O estado de rota instalada evidencia a instalação do caminho na kext. Para verificar execução efetiva da correção, a qualificação precisa de um clip H.264 normal, prova de seleção do codificador de hardware e resultado funcional A/B no mesmo Acer. A revisão reportada deve ser cotejada com o artefato instalado. O Companion possui acesso de leitura e a mudança do flag exige um boot controlado com a revisão experimental. [PR de integração](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/81) · [Histórico SurfacePitch](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/lab/h264-surfacepitch)

A recuperação de engine, o scanout, o RPS e a programação do framebuffer pertencem ao driver responsável. O contrato encontrado permite observar ativação e a proposta permite observar admissão de SurfacePitch. Uma segunda kext segue sem mecanismo de propriedade ou integração demonstrado.
