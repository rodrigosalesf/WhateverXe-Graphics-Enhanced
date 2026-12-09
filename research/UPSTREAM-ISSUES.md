# Issues prioritárias e histórico ACC

Estados consultados na API do GitHub em 2026-12-09. Relatos são evidência da configuração descrita pelo autor.

| Issue | Estado e achado | Aplicabilidade |
| --- | --- | --- |
| [#293](https://github.com/b00t0x/WhateverXe/issues/293) | Aberta, atualização em 09/12. Alder Lake-P 4626, Sequoia, Graphics 0.4.6. Registra WAIT_ON_SCANLINE, RCS e watchdog após deadlock de término. | Teste de estabilidade/teardown no painel interno. Exige confirmação de progresso e proprietário da espera antes de qualquer recuperação. |
| [#290](https://github.com/b00t0x/WhateverXe/issues/290) | Aberta, atualização em 06/12. Alder Lake-H 46A6, Tahoe, eDP, fullscreen com AppleGVA ou perda de scanout. | Reproduzir eDP no 46A3 em um cliente real de playback. |
| [#245](https://github.com/b00t0x/WhateverXe/issues/245) | Aberta, atualização em 01/12. Tiger Lake 9A49, flicker quando uma superfície cobre eDP. | Verificar composição e caminho fullscreen separadamente. |
| [#48](https://github.com/b00t0x/WhateverXe/issues/48) | Aberta, atualização em 07/12. Tiger Lake-H, FairPlay e firmware. | Interoperabilidade DRM documentada, independente do pipeline de mídia livre. |
| [#60](https://github.com/b00t0x/WhateverXe/issues/60) | Fechada, atualização em 13/11. Congelamento de vídeo no App Store/Sequoia. | Graphics registra tradução do shader de conversão Gen11→Gen12. Requer teste de HLS por cliente em hardware. [Proveniência](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.6/docs/SOURCES.md) |
| [#235](https://github.com/b00t0x/WhateverXe/issues/235) | Origem do caso SurfacePitch de H.264 regular no Alder Lake-S. | O port Enhanced é opt-in e o 46A3 exige validação própria. [Port](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/92fd1a7cae694efa76bf3a3f65ee071c0317c2cf/docs/H264-SURFACE-PITCH.md) |

O acervo Enhanced de 08/12 catalogou 293 issues do upstream, 523 commits, 17 PRs e 15 releases. As tabelas ACC-01–16 e ACC-17–32 contêm as hipóteses, referências e limites para CSB, RCS/BCS/CCS, força de wake, fullscreen, WebKit, memória, energia e recuperação. A triagem atual priorizou o vínculo com o exportador, ownership e preservação de regressões. [Inventário fixado](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs/research/UPSTREAM-INVENTORY-2026-12-08.md) · [ACC-01–16](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs/research/UPSTREAM-ACCELERATION-RESEARCH-2026-12-08.md) · [ACC-17–32](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs/research/UPSTREAM-VISUAL-PERFORMANCE-AUDIT-2026-12-08.md)
