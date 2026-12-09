# Relatório de testes

| Ambiente | Verificação | Estado |
| --- | --- | --- |
| Linux x86_64 | C++17 com GCC e Clang 17, invariantes de ABI, versões, gate de hardware, percentis e gradiente | Passou |
| Linux x86_64 | ASan e UBSan na suíte do núcleo | Passou |
| Linux x86_64 | Clang Static Analyzer no núcleo | Executou sem diagnósticos |
| Linux x86_64 | Atualização, interrupção antes e depois da troca, finalização após commit e remoção repetida com primitivas de plataforma substituídas | Passou |
| Linux x86_64 | Comparação A/B com fixtures de tempo e rejeição de resultados inválidos | Passou |
| Linux x86_64 | Geração e identificação de fixtures VP8, VP9 e AV1 via FFmpeg/ffprobe | Passou |
| Linux x86_64 | Parsing dos fontes Swift, manifesto SwiftPM e execução da exportação JSON/CSV/TXT | Passou |
| macOS runner | SDK, SwiftUI, XCTest, PKGs, instalação e desinstalação | Workflow configurado e ainda sem execução |
| Acer físico, Tahoe e Sequoia | ABI em execução, mídia, painéis, Metal, suspensão e A/B | Pendente |

Na etapa inicial do núcleo, a compilação falhou pela ausência de interface e implementação. Após implementar as funções, as mesmas expectativas passaram. ShellCheck identificou a possibilidade de o FFmpeg consumir stdin do loop gerador, corrigida com `-nostdin`. A validação da recuperação detecta as fases de troca no estado de arquivos simulado, nos limites descritos no teste.

O manifesto SwiftPM inicialmente falhou ao usar a constante `.v15` com PackageDescription 5.10. A declaração passou após trocar para a forma de versão textual. O script de empacotamento confirmou a ausência de ferramentas macOS no Linux, retornando 69.
