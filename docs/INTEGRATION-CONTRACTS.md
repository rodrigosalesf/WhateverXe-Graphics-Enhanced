# Contratos de integração ativa

## Exportação local v1

O componente `GraphicsEnhanced.ActiveMedia` opera sob demanda no executor `wxge-probe` com as permissões do usuário. `export-video` recebe a política `original` ou `pooled` e o backend Core Image `metal` ou `software`. `compare-video` executa ambos os braços na ordem escolhida e grava dois MP4 em uma pasta nova.

O pool fornece buffers com IOSurface a uma sessão de exportação. O AVAssetWriter e o Core Video conservam a propriedade dos buffers encaminhados enquanto precisarem deles. A leitura e a submissão são sequenciais, o pool tem limiar de 16, cada espera vence em 10 segundos e são aceitos até 18.000 frames. O executor encerra depois de 120 segundos em uma exportação ou 240 segundos em um par. Cada arquivo completo é publicado atomicamente no mesmo volume. Um erro do segundo braço deixa o arquivo completo do primeiro disponível.

O JSON v1 inclui política solicitada, estado efetivamente aplicado, escopo, componente, renderizador, frames, contadores e diagnóstico da pilha. O relatório distingue falha da exportação e divergência na comparação. O checksum de pixels da comparação cobre apenas as linhas úteis BGRA antes do encode. O diagnóstico de identidade inclui a versão carregada pelo identificador compartilhado e, quando disponível, a revisão que o próprio Enhanced declara na propriedade v1. [Core Video pools](https://developer.apple.com/documentation/corevideo/cvpixelbufferpool) · [AVAssetWriterInputPixelBufferAdaptor](https://developer.apple.com/documentation/avfoundation/avassetwriterinputpixelbufferadaptor)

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
