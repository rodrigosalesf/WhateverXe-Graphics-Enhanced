# Instalação do Preview

Em macOS Intel com Xcode, Python 3.9+ e Git, execute `xcrun swift test --arch x86_64` e `scripts/assemble-release.sh`. O workflow **Preview macOS** usa o mesmo script, verifica a estrutura dos PKGs e exercita instalação e remoção em um runner descartável.

O script produz `WhateverXe-Graphics-Enhanced-1.0.0.pkg`, `WhateverXe-Graphics-Enhanced-Uninstaller.pkg`, o .app em ZIP, `SHA256SUMS.txt`, `SBOM.json` e os relatórios em `dist/`. Valide os hashes de dentro dessa pasta com `shasum -a 256 -c SHA256SUMS.txt`.

O build local padrão aplica assinatura ad hoc ao aplicativo e gera PKGs sem assinatura. Os parâmetros `APP_SIGN_IDENTITY` e `PKG_SIGN_IDENTITY` selecionam certificados legítimos já instalados. A notarização exige uma execução própria e comprovação Apple. Use `pkgutil --check-signature` para verificar o estado de assinatura do pacote recebido.

O instalador valida plataforma, volume, integridade do arquivo do app e identidade do bundle. Ele registra as versões de Graphics vistas nos recibos. O perfil Experimental aplica o preflight da pilha ao iniciar cada sonda de GPU. Abra `/Applications/WhateverXe Graphics Enhanced.app` para inventário, diagnósticos e exportação. Sondas Metal e VideoToolbox exigem selecionar Experimental a cada abertura.

[Recuperação](RECOVERY.md) · [Compatibilidade](COMPATIBILITY.md)

Em **Exportação de vídeo**, selecione um clip SDR local, escolha o renderizador e salve em nome novo. Selecione Experimental e habilite a reutilização para usar o pool. **Executar A/B** produz dois MP4 e oferece exportação do relatório JSON. O app e o executor já incluem o motor. A proposta para o código aberto do driver exige build e instalação independentes. [Intervenções](ACTIVE-FEATURES.md) · [Contratos](INTEGRATION-CONTRACTS.md)
