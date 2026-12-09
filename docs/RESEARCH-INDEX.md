# Acervo e decisões técnicas

## Fase 2 – Intervenções ativas

Consulta em 2026-12-09. O desenvolvimento parte da Preview 2 em `f775c6d`. O acervo abaixo preserva o histórico anterior e organiza a aplicação ao pipeline local e à integração do proprietário. As pastas de biblioteca e downloads disponibilizadas nesta execução estavam vazias. A verificação foi dirigida a fontes, builds e evidências pertinentes, sem uma nova revisão linha a linha de cada ramo ou comentário. [Branch de partida](https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/tree/develop/v1.0.0) · [Histórico Enhanced](https://github.com/rodrigosalesf/WhateverXe-Enhanced/branches)

| Documento | Escopo |
| --- | --- |
| [Active Graphics Engine](../research/ACTIVE-GRAPHICS-ENGINE.md) | Propriedade, hipóteses e classificação por nível |
| [Contratos](../research/INTEGRATION-CONTRACTS.md) | API local, ABI de ativação, SurfacePitch e fronteiras da kext |
| [Issues](../research/UPSTREAM-ISSUES.md) | Estado atual das issues solicitadas e referências ACC |
| [Apple](../research/APPLE-GRAPHICS-REFERENCES.md) | APIs oficiais, display, dispositivos e instrumentos |
| [Intel](../research/INTEL-XELP-REFERENCES.md) | Xe-LP, Display13, memória, compilador e mídia |
| [Linux e Mesa](../research/LINUX-MESA-REFERENCES.md) | Fences, recursos, scheduler e testes IGT |
| [Mídia](../research/MEDIA-ACCELERATION.md) | H.264, HEVC, demais codecs e interoperabilidade |
| [Cor](../research/COLOR-INTEGRITY.md) | BT.709, painel 6 bits, dithering e desligamento |
| [Metal](../research/METAL-COMPILER.md) | Protocolo de validação e compiladores |
| [Energia](../research/POWER-EFFICIENCY.md) | Evidência térmica, RPS/RPe, RC6 e ForceWake |
| [Experimentos](../research/FAILED-EXPERIMENTS.md) | Evidência negativa e inconclusiva, rollback |
| [Qualificação física](../research/HARDWARE-QUALIFICATION.md) | A/B no Acer, testes independentes e requisitos de evidência |

### Versões e branches de referência

| Origem | Data ou ref | Relevância |
| --- | --- | --- |
| E1, E2, E3, E4, E5 | Tags 25–29/11/2026, `639971e`, `b0ceed7`, `619b440`, `c24d6d8`, `c59720b` | Ciclo histórico, das validações e temporização do painel às ferramentas de qualificação e diagnóstico. [Releases](https://github.com/rodrigosalesf/WhateverXe-Enhanced/releases) |
| E5.1, E6, E7 | `a064a12`, `4c03038`, `e1cb056`; laboratório adicional de SurfacePitch `92fd1a7` | Admissão e recuperação, visual/memória, Metal, H.264 regular. [Experimentos](../research/FAILED-EXPERIMENTS.md) |
| CI486 e CI739 | `4c030384eca27280a9d578270c8a8cc67bee64c5` e `8f19810e8137f101ca24c17134bc2acc2b1bd74d` | Previews publicadas; CI486 é a referência conservadora de recuperação indicada no acervo; CI739 é posterior, com qualificação física específica pendente. [CI486](https://github.com/rodrigosalesf/WhateverXe-Enhanced/releases/tag/v0.8.6-enhanced-ci486) · [CI739](https://github.com/rodrigosalesf/WhateverXe-Enhanced/releases/tag/enhanced-ci739-preview) |
| Enhanced atual | `main` em `bd1e78084d614b59dabb66390b267b23c779ebd0`, `codex/next-release` em `c6a947fe7a203683ed87cc0d86246d526f9725dd` | A branch de integração é base de código e contém SurfacePitch, distinta da build física em uso. [Próxima revisão](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/c6a947fe7a203683ed87cc0d86246d526f9725dd) |
| ACC-17/19/21/24/26 | `28b8203`, `73da2f2`, `2edd0d3`, `bbac0a2`, `4a57ea8` | Recibos de apresentação, CCS0/ForceWake, compatibilidade WebKit, cursor Display13 e captura de memória delimitam novas hipóteses. Consulte os gates de cada branch. [Inventário ACC](../research/UPSTREAM-ISSUES.md) |
| WhateverXe original e Graphics 0.4.6 | WEX 0.8.7 `9092eb4`, Graphics `85767ab`, TGLCompat `5e3005d` | Fontes independentes sob seus avisos e payloads assinados por OS. PKG, AutoPkg, ABI do Compat e AuxKC são responsabilidades da pilha original. [WhateverXe](https://github.com/b00t0x/WhateverXe/releases) · [Graphics](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6) · [Proveniência dos payloads](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.6/docs/SOURCES.md) |

### Referências de interoperabilidade

Lilu e WhateverGreen documentam arquitetura de plugins, configuração e compatibilidade. MacKernelSDK é insumo de build, com licenças nos cabeçalhos. NootedRed registra caminhos e limites de GPUs AMD; os projetos Dortania são referências de distribuição e compatibilidade de metallibs. A referência GitHub especificada para NootedGreen respondeu 404 nesta consulta. O acervo Enhanced compara projetos de outras arquiteturas, com transferibilidade condicionada a GPU, ABI, funções e licença. [Lilu](https://github.com/acidanthera/Lilu) · [WhateverGreen](https://github.com/acidanthera/WhateverGreen) · [MacKernelSDK](https://github.com/acidanthera/MacKernelSDK) · [NootedRed](https://github.com/ChefKissInc/NootedRed) · [MetallibSupportPkg](https://github.com/dortania/MetallibSupportPkg) · [OCLP](https://github.com/dortania/OpenCore-Legacy-Patcher) · [Pesquisa multiarquitetura](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs/research/CROSS-ARCHITECTURE-GPU-RESEARCH-2026-12-08.md)

## Histórico da Preview 2

Consulta em 2026-12-09. Referência física solicitada: Acer Aspire A515-57, i5-12450H, Xe-LP `8086:46a3`, 20 GB, N156HGA-EA3 eDP 1080p de 6 bits, Tahoe 26.7.3 `25G342`, Sequoia secundário e Xcode 26.5 `17F42`. A revisão cobriu os pontos de integração e os estudos enumerados abaixo. Uma auditoria integral de todo o histórico, relatórios externos e drivers de referência continua pendente.

| Fonte e versão | Evidência e aplicabilidade | Limite e teste necessário |
| --- | --- | --- |
| Graphics v0.4.6, `85767abfcebaa200b4fee22a1a198d08c9bdb1b0` | Release publicada 2026-12-01. Baixei e conferi o SHA-256 do PKG oficial `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933`. O SHA-256 do JSON de procedência na tag é `756db8d35bb08b5dfec5d326ca3ee423f5916144de92786723ce1f048e6d6f2e`. | O Companion lê recibos e verifica quatro executáveis selecionados vinculados ao tag. Ativação original depende de Lilu e ABI. AutoPkg não emite recibos. [Release](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6) · [SOURCES e procedência](https://github.com/b00t0x/WhateverXe-Graphics/tree/v0.4.6/docs) |
| WhateverXe upstream 0.8.7, `9092eb48c4865df1136d5f472339ae5c8c735e5c`; TGLCompat `5e3005d4635503f96d5569fec99eb0a451fa3d12` | Ativação interna publica ABI 1 na raiz IORegistry. O TGLCompat 0.8.1 é build comum e mantém o piso 0.5.0. Os consumidores nativos dependem do TGLCompat, que consulta a ativação do WEX em runtime. | Expor a propriedade publicada permite diagnóstico somente leitura. Falta um contrato documentado para outra kext controlar engine ou compositor. [Fonte Compat](https://github.com/b00t0x/WhateverXe/tree/5e3005d4635503f96d5569fec99eb0a451fa3d12/AppleIntelTGLCompat) · [Upstream](https://github.com/b00t0x/WhateverXe/tree/0.8.7) |
| Enhanced CI739 `8f19810e8137f101ca24c17134bc2acc2b1bd74d`, CI486 `4c030384eca27280a9d578270c8a8cc67bee64c5`, main remoto `bd1e78084d614b59dabb66390b267b23c779ebd0` | CI739 é Preview publicado para referência A/B. ZIP RELEASE verificado com SHA-256 `b154af26985e5d86b1fb7f233517fc8e14455fbbf6d809af59aff5737b308a80`; executável no ZIP com `42fd8a1488dc613407b787b3c5f0991035d19b9fdb1056fd14c69070e4310f84`. CI486 permanece a referência de recuperação indicada. | CI739 carece de qualificação física integral no Acer. CI762 `149e70219ff927bfc37bc1c687bc8f900dc3d9a2` foi bem-sucedido em CI e continua candidato. [CI739](https://github.com/rodrigosalesf/WhateverXe-Enhanced/releases/tag/enhanced-ci739-preview) · [PR #80](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/80) · [Execução 48327671805](https://github.com/rodrigosalesf/WhateverXe-Enhanced/actions/runs/48327671805) |
| Enhanced pesquisa `d12c363e7b2fd6cb21546ebeda7183eebabd8824` e next-release `c6a947fe7a203683ed87cc0d86246d526f9725dd` | Roadmaps E1–E7, Display13, MBUS/HiDPI, ACC-17/19/21/24/26, GGTT/CSB e RPS distinguem observação de alteração ativa. ACC-17 embasa separar latência host da GPU. ACC-26 embasa limites e propriedade local de buffers. SurfacePitch orienta o teste de encode normal independente da sonda low-latency. | Históricos kernel informam hipóteses. Qualifique painel, energia e scheduler antes de propor intervenção. [Acervo](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs) |
| Laboratório Enhanced Metal 2 `84c677a0a590d730f8b6ffe9337a240f8df09d5e`, Metal 3 `e1cb05620ea555e07f58b29dc63ce6345495cb85`, telemetria `8bbbf01b9de22b619772bbf40b3b755d819e3a2f` | Compilar, criar pipeline, submeter, concluir e verificar readback são estágios separados. Exercício local implementa o mesmo contrato de evidência. O laboratório de memória usa registros com identidade explícita. | A disponibilidade de GPU families e timestamps é interrogada. Capacidade física deve ser demonstrada por função. [Metal 2](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/lab/metal2-render-validation) · [Metal 3](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/e7/metal3-backend-b) · [Telemetria](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/lab/telemetry-evidence) |
| Apple, documentação atual consultada em Exa e Context7 | MTLCommandBuffer timestamps, IOSurface de CVPixelBuffer, kVT hardware property e sessão low-latency. GPU families e decode anunciado registram declarações de API. | Hardware realmente selecionado requer consulta de sessão. Bitstream e frames exigem validação separada. [Metal](https://developer.apple.com/documentation/metal/mtlcommandbuffer/gpustarttime) · [VideoToolbox](https://developer.apple.com/documentation/videotoolbox/encoding-video-for-low-latency-conferencing) · [Core Video](https://developer.apple.com/documentation/corevideo/cvpixelbuffer) |
| Intel/Linux e compatibilidade gráfica | i915/Xe documentam ownership, ForceWake e potência. O media-driver contextualiza a diferença entre codec no silício e disponibilidade no macOS. Compiladores, traduzidores e APIs multiplataforma entram como referências para laboratórios. | Os projetos têm diferentes ABI, ownership, ambientes e licenças. Comparação de fonte orienta hipóteses e testes locais. [i915/Xe](https://docs.kernel.org/gpu/index.html) · [Intel Media Driver](https://github.com/intel/media-driver) · [Mesa](https://docs.mesa3d.org/) · [MoltenVK](https://github.com/KhronosGroup/MoltenVK) · [Dawn](https://github.com/google/dawn) · [ANGLE](https://github.com/google/angle) · [wgpu](https://github.com/gfx-rs/wgpu) |

## Arquivos históricos encontrados

Os cinco arquivos solicitados existem em refs do Enhanced. A branch de pesquisa contém os quatro primeiros. A ref de qualidade oferece a revisão histórica do workflow e o registro de procedimentos de análise.

| Arquivo | Ref consultada |
| --- | --- |
| `tools/metal_probe.swift` | [Pesquisa](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/tools/metal_probe.swift) |
| `tools/gpu_memory_probe.py` | [Pesquisa](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/tools/gpu_memory_probe.py) |
| `docs/E7-ROADMAP.md` | [Pesquisa](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs/E7-ROADMAP.md) |
| `docs/V1-CODE-ASSURANCE.md` | [QA](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/4122fd0ccdf2f418da6c8b997ec2059171ae83e6/docs/V1-CODE-ASSURANCE.md) |
| `.github/workflows/engineering-quality.yml` | [QA](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/4122fd0ccdf2f418da6c8b997ec2059171ae83e6/.github/workflows/engineering-quality.yml) |

## Issues prioritárias

| Issue | Situação na consulta | Aplicabilidade |
| --- | --- | --- |
| [#293](https://github.com/b00t0x/WhateverXe/issues/293) | Aberta. Alder Lake-P `4626`, Sequoia 15.8.3, 0.8.7 + 0.4.6, RCS e watchdog após travamento. | Regressão de estabilidade relevante. Diagnóstico de timeout local e teste desktop; recuperação pertence ao driver. |
| [#290](https://github.com/b00t0x/WhateverXe/issues/290) | Aberta. Alder Lake-H `46a6`, Tahoe `25G342`, versão 0.4.6, vídeo fullscreen no eDP. | Testar o painel interno separadamente; o relatório da outra GPU externa não qualifica o Acer. |
| [#245](https://github.com/b00t0x/WhateverXe/issues/245) | Aberta. Tiger Lake `9a49`, fim da série 0.4.5, strobe em fullscreen. | Comparação de composição e observação óptica. Transferência para Acer e 0.4.6 ainda incerta. |
| [#48](https://github.com/b00t0x/WhateverXe/issues/48) | Aberta. FairPlay/Apple Music em Tiger Lake-H, Graphics 0.4.0. | Evidência histórica sobre sessões protegidas. Testes da Companion usam mídia livre. |
| [#60](https://github.com/b00t0x/WhateverXe/issues/60) | Fechada. Sequoia 15.8.x e Graphics 0.4.1. Comentário descreve reprodução HLS e separa o caminho de reprodução local. | HLS/App Store é caso de qualificação distinto de um roundtrip de decoder. Verificar separadamente no alvo. |

Exa e Context7 retornaram documentação Apple. Firecrawl e Consensus exigiram reautenticação, ScholarGPT não estava conectado e Scite rejeitou a consulta. Os documentos do Enhanced oferecem referências bibliográficas secundárias sobre dithering e DVFS. A medição no painel e em energia exige método físico separado. [Pesquisa visual e energia](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/d12c363e7b2fd6cb21546ebeda7183eebabd8824/docs)

A referência de qualificação para frame pacing é o Metal System Trace em Instruments, com timestamps host e GPU. Perfis de contadores demonstrados em GPUs Apple exigem sondas independentes quando aplicados a Xe-LP. [WWDC 2026 Metal performance](https://developer.apple.com/videos/play/wwdc2026/388/) · [WWDC 2020 GPU counters](https://developer.apple.com/videos/play/wwdc2020/10603/)
