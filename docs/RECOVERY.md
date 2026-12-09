# Recuperação e desinstalação

Os dois PKGs usam componentes nativos `--nopayload` com scripts. O estado instalado é registrado no manifesto assinado do próprio bundle e no diretório raiz `/Library/Application Support/io.github.rodrigosalesf.WhateverXeGraphicsEnhanced` com permissões 0700. O diretório contém o diário da instalação e, após atualização, uma versão anterior do aplicativo. Os scripts do Companion operam apenas no aplicativo e em seu estado próprio.

Para retirar o aplicativo, feche-o e abra `WhateverXe-Graphics-Enhanced-Uninstaller.pkg`. A remoção é idempotente. O diário de instalação e as preferências locais do usuário permanecem para consulta. Use **Falhas → Limpar histórico** antes da remoção quando desejar apagar os registros de sondas.

Em uma instalação interrompida, confira primeiro se o Instalador terminou. Use o script `wxge-recovery.sh` extraído da distribuição verificada.

```sh
sudo ./wxge-recovery.sh status
sudo ./wxge-recovery.sh rollback
```

O modo `rollback` restaura o estado anterior quando o diário ainda não confirmou o commit. Se a substituição já foi confirmada, o comando conclui o registro do backup. Para voltar à versão anterior nesse caso, use `sudo ./wxge-recovery.sh restore-previous`. Se a interrupção deixou um bloqueio, execute `sudo ./wxge-recovery.sh unlock` depois de confirmar que nenhum Instalador está ativo. O comando verifica se o PID registrado ainda responde. Uma cópia com assinatura danificada exige preservar o diário e identificar manualmente o bundle antes de removê-lo.

O rollback prepara e verifica a cópia de restauração antes de retirar o app ativo. O diário permanece disponível até a conclusão da limpeza do backup substituído. Em uma nova tentativa, o instalador remove diretórios temporários de extração abandonados dentro do estado próprio.

Para parar as cargas experimentais, selecione o perfil Conservador no aplicativo. Em falhas de boot relacionadas à pilha original, use a EFI de recuperação conhecida do mantenedor.
