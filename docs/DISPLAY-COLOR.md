# Caracterização de cor do painel interno

O candidato instala `wxge-display` dentro do pacote WhateverXe Graphics Enhanced. O comando atribui um perfil ICC medido ao painel interno Innolux N156HGA-EA3 identificado como CMN15F5. A atribuição usa o ColorSync para o usuário da sessão gráfica e o Mac atual. Os aplicativos e serviços que consultam o perfil da tela podem usar a caracterização nas conversões de cor. A associação permanece após o comando terminar e independe do Companion. A seleção de aceleração, codecs, profundidade e dithering continua a cargo da pilha gráfica.

O perfil precisa ter sido medido no próprio painel, com as condições de uso pretendidas. O pacote não contém um ICC genérico. O comando aceita perfis RGB de monitor matriciais com curvas de caracterização ICC, e recusa perfis com LUT de calibração de vídeo ou caminhos alternativos de transformação. A matriz e as curvas descrevem a resposta do painel para os aplicativos com gerenciamento de cor. O comando não programa a tabela gamma do framebuffer. A profundidade física continua sendo de 6 bits por canal. [Apple ColorSync](https://developer.apple.com/documentation/colorsync) · [Core Graphics, espaço de cor da tela](https://developer.apple.com/documentation/coregraphics/cgdisplaycopycolorspace(_:)) · [ICC.1](https://www.color.org/icc_specs2.xalter) · [E6, painel e profundidade](https://github.com/rodrigosalesf/WhateverXe-Enhanced/blob/docs/intel-macos-driver-research/docs/E6-VISUAL-PERFORMANCE.md)

## Ativação e reversão

Instale o PKG de desenvolvimento compatível com Intel. A instalação não seleciona um perfil. Na sessão gráfica do próprio usuário, salve o ICC medido em `~/Library/ColorSync/Profiles/WhateverXe-Graphics-Enhanced/`. Mantenha o arquivo nesse local enquanto estiver ativo. Use um nome diferente se precisar substituir o perfil e restaure a seleção anterior primeiro.

```sh
tool='/Applications/WhateverXe Graphics Enhanced.app/Contents/MacOS/wxge-display'
icc='meu-painel.icc'
"$tool" validate "$HOME/Library/ColorSync/Profiles/WhateverXe-Graphics-Enhanced/$icc"
"$tool" apply "$icc"
```

O comando exige um painel CMN15F5 interno, ativo e sem espelhamento. Se existir outro perfil personalizado para o modo padrão, o comando preserva a seleção. A ativação só é confirmada depois que a associação e o ICC devolvido pelo ColorSync para a tela correspondem ao solicitado. Se essa confirmação falhar, o comando tenta retirar a atribuição recém-criada quando ela ainda corresponde ao caminho solicitado.

Para restaurar o perfil original do ColorSync, execute `"$tool" restore "$icc"` antes da desinstalação. O comando só limpa uma atribuição que aponte para o ICC informado. Também é possível selecionar o perfil original em Ajustes do Sistema › Monitores › Perfil de cor, inclusive depois de remover o pacote. O desinstalador de sistema preserva os perfis e as preferências de cada usuário. Depois de restaurar a tela, o arquivo ICC pode ser arquivado ou removido pelo usuário. Quando o comando reportar um estado inconclusivo, verifique a seleção em Ajustes do Sistema antes de prosseguir.

## Evidência necessária

A leitura do ICC ativo comprova a seleção no serviço de cor. Para qualificar o efeito no Acer, faça uma comparação entre o perfil original e o medido em um aplicativo com gerenciamento de cor, como Pré‑Visualização, usando a mesma imagem etiquetada e a mesma configuração do painel. Mantenha brilho, modo, ângulo de observação e ajustes que modificam a cor constantes. Compare amostras independentes com colorímetro e registre o erro de cor, a seleção do ICC e a reversão. Se a diferença ficar dentro da repetibilidade do instrumento, o teste não demonstra melhoria. A candidata ainda não tem evidência física no Tahoe 26.7.3 nem no Sequoia.
