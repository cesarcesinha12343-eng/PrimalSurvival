# Estado e bugs conhecidos (v0.4)
Testes automáticos que passam (Godot 4.7.2 e 4.3): lógica do mundo (coleta, fabricação, engramas, atributos, construção, doma, nocaute, montaria, IA, salvar/carregar), interface (todos os painéis) e fluxo completo (menu > novo jogo > jogar > menu > continuar).
NÃO testado: aparelho real, FPS real (120 fps não está garantido; use "Muito leve"), toque multitoque real, Android.
Bugs/limitações conhecidas:
- Desempenho no celular fraco ainda não medido; se travar, reduza a qualidade na Pausa.
- Sem som. Sem multiplayer (arquitetura de rede foi cortada nesta versão).
- Doma passiva: eficiência cai se você apressa a criatura; criaturas muito agitadas não aceitam comida.
- Colisão do terreno é suave (aproxima os degraus de bloco).
- Ao exportar APK é preciso incluir `*.vxm` nos filtros de arquivos não-recurso.
