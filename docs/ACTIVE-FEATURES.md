# Intervenções e qualificação

| Recurso | Classificação | Estado e reversão |
| --- | --- | --- |
| Pool de IOSurfaces BGRA com limite de 16 buffers simultâneos | Implementada, aguardando qualificação física | O exportador ativa o pool no perfil Experimental com a opção habilitada. O relatório registra empréstimos, IDs observados, reutilizações e espera por pressão do pool. Selecione Original ou desligue a opção para voltar à alocação por frame. |
| Exportação MP4 SDR H.264, até 1280 × 720 | Implementada, aguardando qualificação física | AVFoundation decodifica e codifica. Core Image renderiza no dispositivo Metal selecionado pelo sistema ou em CPU, por escolha do operador. O arquivo contém a primeira faixa de vídeo. O relatório registra o renderizador. |
| SurfacePitch H.264 em WhateverXe-Enhanced | Experimental | O driver possui a rota e seus critérios de entrada. A proposta de integração publica build e estado. A ativação usa a opção de boot existente; a reversão requer removê-la e reiniciar. |
| Inventário, sondas VideoToolbox, IOSurface, Metal e laboratório | Diagnóstico | Continuam disponíveis no app e no executor. |
| Alterações de WindowServer, Mission Control, scanout e recuperação de GPU pela extensão complementar | Bloqueada | Adotar mudança no componente proprietário do caminho após evidência e qualificação. |
| P010 e saída HEVC/Main10, áudio, cache de shaders persistente, políticas de energia sistêmicas | Não implementada | A primeira entrega cobre o fluxo SDR descrito acima. |

Os perfis ativos Original, Conservador e Enhanced usam o caminho original da exportação até haver intervenções qualificadas para os perfis padrão. A opção Experimental tem efeito no próximo trabalho e o app permite restaurar o perfil anterior. A comparação A/B solicita ambos os modos explicitamente. [Contratos](INTEGRATION-CONTRACTS.md)
