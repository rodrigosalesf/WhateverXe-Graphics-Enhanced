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
