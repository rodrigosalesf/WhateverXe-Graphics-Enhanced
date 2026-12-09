# Critério de produto: aprimoramento sistêmico

O produto final deve melhorar a pilha gráfica consumida por aplicativos normais sem que o operador precise abrir o Companion. Não é um editor, player ou exportador de vídeo. Não contabilizar sondas, benchmarks internos ou recibos de estado como intervenções.

## Ponto de partida

- [WhateverXe-Enhanced](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/codex/next-release): dono dos caminhos E6 de RPS, display, eDP e sincronização.
- [WhateverXe Graphics 0.4.6](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6): dependências e ABI da pilha.
- [PR SurfacePitch #81](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/81): recibo de estado experimental, não uma nova correção.
- [Acervo histórico](https://github.com/rodrigosalesf/WhateverXe-Enhanced/tree/docs/intel-macos-driver-research): recuperar resultados existentes e regressões antes de alterar política.
- Plataforma prioritária: Intel 8086:46A3 em Tahoe 26.7; painel interno eDP de 6 bits. HDMI não é gate inicial.

## Ordem de intervenção

1. Estabilidade e fluidez do desktop: identificar falhas reais nos caminhos de apresentação, sincronização e recuperação já existentes; testar alterações no componente proprietário do caminho.
2. Integridade de imagem: preservar identidade EDID, profundidade, modos válidos e políticas E6 já avaliadas; comparar gradientes e transições no painel físico.
3. Mídia sistêmica: trabalhar em caminhos VideoToolbox/TGLCompat realmente consumidos por aplicações comuns; preservar ABI e validar encode/decode em hardware, não exportação própria.
4. Eficiência energética: preservar limites e políticas térmicas; medir benefício durante uso normal.
5. Metal avançado separado, sem bloquear as demais frentes.

## Gate de qualificação

Para cada proposta: identificar causa e caminho de produção; teste de regressão anterior à correção; alterações em branch independente do dono do driver; build e CI; ativação reversível e identidade da build; evidência de execução da intervenção, não só admissão; A/B no mesmo Acer em aplicativo externo ao Companion; regressões de inicialização, vídeo, uso normal e recuperação. Não autorizar release sistêmica até haver pelo menos uma intervenção comprovada no hardware. Documentar separadamente o que está bloqueado.

Manter a Preview 3 como histórico, sem modificar seu tag ou artefatos. Nenhuma nova kext vazia, configuração de EFI automática, alteração de segurança do macOS ou cópia de binários proprietários.

## Integração do primeiro candidato

O primeiro caminho implementado usa a associação de perfil de tela oferecida pelo ColorSync. O utilitário empacotado faz uma atribuição explícita por usuário e verifica o perfil devolvido para a tela. O processamento subsequente pertence ao macOS e aos aplicativos com gerenciamento de cor. A caracterização requer um ICC medido no painel alvo. [Ativação, reversão e qualificação](DISPLAY-COLOR.md)

| Caminho na pilha 0.4.6 | Proprietário e extensão viável |
| --- | --- |
| Inicialização e AuxKC | O PKG original instala kexts sob `/Library/Extensions` e refaz a AuxKC. Lilu/WhateverXe publicam a ABI de ativação, e TGLCompat valida a ligação ao dispositivo antes que os drivers nativos operem. AutoPkg usa o mesmo mecanismo AuxKC sem o recibo regular. O PKG Enhanced usa um identificador próprio e não participa dessa transação. |
| Renderização e compilação | `AppleIntelTGLGraphics` possui a submissão de trabalho. Metal, OpenGL e OpenCL usam os bundles em `/Library/GPUBundles`. O adaptador de compilação da pilha usa GPUCompiler para serializar AIR e um backend TGL por versão de sistema. Superfícies, fences, código de shaders e capacidades expostas exigem integração com esses donos. |
| Composição e scanout | Core Animation e WindowServer entregam a apresentação ao framebuffer. `AppleIntelTGLGraphicsFramebuffer` e os hooks de Display13 controlam modos, planos, profundidade e energia. O ColorSync oferece um ponto público de integração separado para a caracterização da tela. |
| Vídeo | Aplicativos podem criar sessões VideoToolbox, que admitem o VA e os componentes AppleGVA quando a configuração é compatível. O VA e o acelerador possuem os contratos de superfície e execução. A correção de SurfacePitch do Enhanced #81 age no interpretador de comandos do acelerador; o recibo registra a instalação da rota. |
| Compatibilidade | Graphics 0.4.6 instala grupos por OS e um TGLCompat 0.8.1 comum, produzido de `5e3005d`. O VA e o Metal em Tahoe/Sequoia têm adaptadores próprios e verificações de ABI. A associação pública de perfil evita acoplar o complemento a símbolos privados dessas versões. |

[Graphics 0.4.6, arquitetura e proveniência](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.6/docs/SOURCES.md) · [AuxKC](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.6/tools/auxkc.sh) · [TGLCompat](https://github.com/b00t0x/WhateverXe/tree/5e3005d4635503f96d5569fec99eb0a451fa3d12/AppleIntelTGLCompat) · [VideoToolbox](https://developer.apple.com/documentation/videotoolbox) · [IOSurface](https://developer.apple.com/documentation/iosurface)

Os PRs #84, #85 e #86 do Enhanced permanecem candidatos da camada proprietária da execução. A integração unificada, a seleção de fórmula de watermark e a preservação de ownership do scheduler têm contratos e escopos próprios. O candidato ColorSync funciona sem incorporá-los. O teste publicado de SurfacePitch em 0.4.6 cobre o registro de H.264 regular em um `4680`, com qualificação do `46A3` pendente. [#81](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/81) · [#84](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/84) · [#85](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/85) · [#86](https://github.com/rodrigosalesf/WhateverXe-Enhanced/pull/86) · [Relato e correção original](https://github.com/b00t0x/WhateverXe/issues/235#issuecomment-7506029912)
