# Viabilidade dos módulos e lotes

| Módulo | Implementado no Preview | Trabalho de qualificação ou pesquisa |
| --- | --- | --- |
| 1 Compatibility & ABI | Gate C++, PCI, ABI, kexts carregadas, recibos e hashes | Verificar IORegistry e API de kexts em Tahoe/Sequoia e registrar build Enhanced |
| 2 Graphics Stability | Timeouts do worker, conclusão Metal, histórico local de falhas de sonda | RCS/BCS/CCS, fences, CSB, hang e recuperação permanecem no Enhanced |
| 3 Graphics Performance | Tempo host/GPU e percentis de compute, benchmark CPU de IOSurface e comparador | Frame pacing de animações, navegador e WindowServer exige medidas externas |
| 4 Media Acceleration | Roundtrip H.264, low-latency, HEVC Main/Main10, 1080p/1440p/4K. CLI para primeiras amostras VP8, VP9 e AV1 | Validar demux, aceleração, frames, quedas e energia em todos os codecs selecionados |
| 5 Color Integrity | Rampa de seis bits renderizada offscreen em sRGB, tolerância e comparação por pixel | FRC/dithering físico, perfis ICC, RGB10, BT.601/709/2020 e range em fixtures específicas |
| 6 Surface & Memory | Pool CVPixelBuffer sobre IOSurface, mesma região local e verificação de stride | NV12 e P010 são fontes do teste de mídia. Qualificar cache de textura, vida útil, pressão e transferência |
| 7 Display & Compositor | Modo eDP via Core Graphics, evento de mudança de tela e retomada no app | Suspensão, desligamento e detecção de alterações ópticas no painel exigem hardware |
| 8 Power Efficiency | Estado térmico do sistema e processo sob demanda | RC6, clocks e energia exigem contadores confiáveis da pilha ou medição externa |
| 9 Metal Lab | AIR/metallib e executor de validação independente | Metal 3 por feature, MPS, ICB, archives, heaps, counters, MoltenVK, ANGLE, Dawn e WebGPU |
| 10 Media/DRM Research | Registro diagnóstico das fontes e limites de mídia protegida | Analisar interoperabilidade permitida com documentação e evidência pública |
| 11 Graphics Diagnostics | Metal, VT, memória, cor, JSON/CSV/TXT e comparação de relatórios | Diagnósticos prolongados, falhas do sistema e teste físico diferencial |
| 12 Package & Recovery | Geração PKG, verificação, backup, journal, recovery, uninstall e SBOM | Executar os testes nativos e registrar assinatura/notarização quando disponíveis |

A arquitetura usa um núcleo C++ com interface C, framework Swift com ponte Objective-C++ para VideoToolbox e IOKit, e um processo auxiliar chamado pelo app. O processo recebe um conjunto fixo de comandos, devolve JSON v1 e tem tempo de vida limitado. Os identificadores PCI, versão e metadados gráficos são usados como observações técnicas. Seriais, IDs de registro, usuários, paths de clips e dumps de logs não são exportados.

O Lote 01 produziu o índice e a matriz. Lotes 02–03 implementaram contratos e o núcleo. O Lote 04 encerrou em avaliação de viabilidade com uso de leitura em user-space. Lotes 05–12 produziram sondas e exportação. Lotes 13–15 implementaram SwiftUI, laboratório independente e empacotamento. O Lote 16 contém testes host e os gates nativos e físicos registrados no relatório.

A abordagem de Media/DRM usa conteúdo sintético ou arquivos não protegidos escolhidos pelo operador. AppleGVA, AppleGVACore, HDCP, FairPlay e Widevine são fronteiras de serviços e drivers. PAVP, HuC, VAME, CSME e HECI/MEI pertencem ao contexto de firmware e hardware. A ligação entre esses componentes e serviços no Acer depende de documentação suficiente e evidência de interoperabilidade. [Guia upstream](https://dortania.github.io/OpenCore-Post-Install/universal/drm.html) · [Relato upstream](https://github.com/b00t0x/WhateverXe/issues/48)

## Fase 2

A primeira intervenção ativa aplica reutilização de IOSurfaces em um exportador que gera MP4 H.264 SDR. Limitação de trabalho, backpressure e retomada via nova sessão pertencem ao exportador local. A proposta em WhateverXe-Enhanced reaproveita a ativação existente da correção SurfacePitch e informa a admissão da rota em um recibo versionado. Os demais módulos conservam os limites de propriedade e qualificação da matriz acima. [Intervenções e estados](ACTIVE-FEATURES.md) · [Contratos](INTEGRATION-CONTRACTS.md)
