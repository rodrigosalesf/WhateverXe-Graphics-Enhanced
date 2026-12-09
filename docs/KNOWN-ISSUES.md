# Limitações e problemas conhecidos

- A qualificação física continua pendente. Os builds públicos do Preview aplicam assinatura ad hoc ao app. Os PKGs públicos não são assinados nem notarizados.
- A versão carregada 0.8.7 pode representar construções diferentes. A aplicação informa a versão compartilhada e a evidência disponível.
- O preflight estrito das sondas ativas requer recibos do PKG padrão. Instalações AutoPkg podem apresentar hashes correspondentes e ainda permanecer no inventário conservador.
- Graphics 0.4.6 documenta falha de criação de sessão H.264 low-latency no Alder Lake-H testado upstream. A sonda registra criação, configuração, callback, frames, propriedade de hardware e fallback. A correção SurfacePitch experimental para encode normal tem escopo diferente. [Release upstream](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6) · [Estudo SurfacePitch](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/docs/intel-macos-driver-research/docs/H264-SURFACE-PITCH.md)
- Os arquivos VP8, VP9 e AV1 passam por AVFoundation antes do decoder. Se o contêiner não for reconhecido, o relatório registra o estágio de demux e o estado do decoder fica indisponível.
- A ferramenta registra falhas das próprias sondas. O diagnóstico de watchdog, RCS, BCS, CCS, GGTT, WindowServer e eventos anteriores exige evidência adicional do sistema ou do driver.
- As medidas de duas rodadas no app ficam na sessão atual. O comparador externo aceita relatórios de rodadas A/B equivalentes.

## Exportação ativa

O exportador de vídeo cobre a primeira faixa de vídeo local SDR. A saída MP4 é somente vídeo. HDR, cor de gama ampla explicitamente marcada, dimensões de origem acima de 4096 px em qualquer eixo e mídia protegida são rejeitados. O limite de 18.000 frames e os timeouts tornam este Preview apropriado a clips curtos. O modo CPU pode ser selecionado se Metal estiver indisponível. A seleção de encode, a eficiência e a fidelidade óptica no painel Acer aguardam qualificação. [Intervenções](ACTIVE-FEATURES.md)
