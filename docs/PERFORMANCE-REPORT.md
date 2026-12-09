# Desempenho e qualificação A/B

Nenhum ganho sistêmico, consumo ou latência do painel foi medido nesta execução. Os tempos do Metal descrevem um compute próprio com um aquecimento e 100 repetições. O host mede duração entre submissão e callback. A GPU fornece start/end de command buffer quando disponíveis. A sonda IOSurface mede escrita CPU da área útil e valida o stride e os bytes.

Use o mesmo Acer, GPU `8086:46a3`, painel N156HGA-EA3 1920×1080, macOS e fonte de energia. Fixe brilho, resolução, taxa de atualização, bateria, temperatura inicial, versões, conteúdo, processos de fundo e tempo de estabilização. Registre CPU, memória, fingerprint do build do driver conhecido, versões e SHA-256 do executor a cada rodada.

| Braço | Pilha | Captura |
| --- | --- | --- |
| A | Enhanced CI739 RELEASE e Graphics 0.4.6 | Execute o worker do ZIP extraído, sem instalar o Companion |
| B | Mesma pilha com o Companion instalado | Execute o mesmo worker do bundle instalado |

Execute `tests/hardware/capture.sh A /caminho/wxge-probe pasta-A` e o equivalente B. Obtenha pelo menos três pares quando possível, alternando ordem e registrando condições. Use `python3 tools/compare.py pasta-A pasta-B` para cotejar timings de uma dupla. Registre separadamente falhas, faltas de evidência e intervenções. Repita mídias com material de referência legal e condições fixas em 1080p, 1440p e 4K. Registre as ocorrências de fullscreen e os eventos de suspensão e retomada.

| Cenário físico | Evidência |
| --- | --- |
| Boot, login, desktop, suspensão, retomada e desligamento | Horários, falhas, eventos de tela e comparação óptica do painel |
| Mission Control, transparências, rolagem e Safari/WebGL | Gravação externa ou contagem comparável de frames, P95/P99 e frames perdidos |
| H.264, HEVC, vídeo fullscreen e uso prolongado | Primeira falha, intervalos, saídas válidas, hardware/software e frames perdidos |
| Carga gráfica pesada, temperatura, memória e energia | Duração, pressão de memória, margem térmica e medida energética externa ou do sistema |
| Gradientes, range e integridade visual | Padrão fixo, captura digital do conteúdo e observação física separada do resultado no painel |

Dados de runner virtualizado são evidência de build e execução nativa de user-space. A qualificação física requer o painel e GPU descritos. HDMI pode ser registrado à parte.
