# PRIMAL SURVIVAL — v1.5

> **DIÁRIO DAS IAs:** toda IA que mexer no jogo escreve aqui embaixo, no fim deste arquivo, uma seção nova (`## v1.6`, `## v1.7`...) contando o que fez. Veja também o `HANDOFF.md` (o que falta e quem faz o quê).
Abrir no Godot 4.3+: extraia o zip > Importar `project.godot` > Executar. (Na primeira abertura o Godot importa os ícones e modelos: leva alguns segundos.)
Ao exportar APK, em Exportar > Recursos > "Filtros para exportar arquivos não-recurso": `*.vxm,*.bin`.

## O que mudou na v0.6
- Chão suave (sem blocos), montanhas arredondadas com rocha nas encostas e neve nos picos, LOD de terreno por distância. A colisão usa a mesma malha que você vê (acabaram os blocos invisíveis).
- Mapa refeito: sem áreas só de pedra; costa irregular; campo atrás da praia de spawn para ter carnívoros por perto.
- Personagens estilizados (jogador e sobreviventes) com roupas diferentes.
- HUD no estilo ARK mobile: só o botão da Mochila (e o Chat do sobrevivente). Mochila com abas Inventário (boneco + slots de armadura + barra de atalhos), Fabricar, Perfil e Configurações. Ícones reais dos itens. Mapa é um ITEM (fabrique em Fabricar e use).
- Analógico fixo: o anel fica parado e só a bolinha mexe (empurre até o topo para correr). Botão "Câmera" alterna 1ª/3ª pessoa; mãos só aparecem em 1ª pessoa.
- Mãos em 1ª pessoa animadas (bater, pegar, comer, nadar, correr, arco, luneta, construir).
- Arco + flecha de pedra + flecha narcótica (narcobagas). Cerca para cercados.
- Sobreviventes conversáveis (legenda + voz TTS), recrutáveis para a sua tribo (siga-me, espere, trabalhe, domar, flechas, itens). Eles domam por nocaute de verdade.
- Um sobrevivente exclusivo (Lúcia) se prepara, doma um dino, faz um cercado e vem te procurar pelo mapa. Botão "Chat" mostra o diário dela.
- Pedra grande não sai com a mão (precisa de machado/picareta). Dinos não entram na água (exceto os que nadam).

## v0.7
- Jogador agora é um personagem masculino (cabelo curto, barba, ombros largos).
- Botão "Chat": pensamentos (roxo), pesquisas (amarelo) e ações da Lúcia. Tudo fica SALVO no jogo e você vê o histórico completo.
- A Lúcia nasce perdida ("Onde eu estou?!"), pesquisa, descobre que está num jogo inspirado em ARK e só então evolui: ferramentas -> armas/armadura -> casa -> arco, doma, cercado -> te procurar.
- Mais de 150 pensamentos diferentes (fome, sede, clima, hora do dia, bioma, atividade, bichos que ela vê, filosofia e mais).

## v0.8
- Mundos nunca se perdem: "Novo jogo" cria um mundo novo SEM apagar os outros. Menu > "Mundos salvos e backups" lista/joga/apaga mundos e restaura backups automáticos (10 por mundo, em user://saves/backups).
- Lúcia (antes Ana): recomeça do zero, pensa MUITO mais (pensamentos gerados + variados) e o Chat registra TUDO: andar, coletar, fabricar, caçar, domar (cada flecha e cada alimentação), cercado, etc. Só os pensamentos dela aparecem.
- Chat: escreva para a Lúcia de qualquer distância ("vem aqui logo!"): ela se apressa, doma um voador (Pteranodonte ou Quetzal) e vem te encontrar. Ela só te procura DEPOIS de domar um voador.
- Corrigido: mini-teleporte em rampas; fibra agora vem do MATO (não de árvores); recolher estrutura exige segurar 2s e devolve o item; mapa mostra só quem é da sua tribo; mãos com dedos e balanço.

## v0.9
- Desempenho: o Godot em modo Compatibilidade NÃO tem "escala 3D", então os presets antigos não faziam nada. Agora o mundo é desenhado numa resolução menor e esticado (preset batata 45% ... alto 90%). Árvores/pedras/arbustos novos têm ~30x menos triângulos que os de blocos.
- Árvores, pedras, arbustos, samambaias e palmeiras em malha suave (estilo cartoon).
- Ferramentas na mão com a orientação certa (lâmina para frente); arco na mão esquerda; tocha acende luz.
- Novos itens: Corda, Tocha, Cantil de água, Narcótico, Carne seca, Bandagem (+ Mapa, Arco, Flechas).
- Argentavis adicionado (voador). Lúcia busca Argentavis/Pteranodonte; o novo NPC Caio busca Quetzal/Argentavis. Só os pensamentos da Lúcia aparecem no Chat.
- Cavernas com salas subterrâneas (entre pela entrada da caverna; portal azul leva de volta) e 10 lugares secretos com tesouros.

## v1.0
- Personalizar HUD: Mochila > Configurações > "Personalizar HUD". Arraste qualquer botão/barra/analógico, escolha e use Menor/Maior, Restaurar, Salvar e sair.
- Trocar itens de lugar: arraste um item para outro slot, ou use "Mover para outro slot" nos detalhes e toque no destino (qualquer slot, inclusive a barra de atalhos).
- Chat: campo de texto e mensagens prontas agora ficam NO TOPO do painel; teclado virtual do Android é aberto explicitamente; pensamentos recentes da Lúcia aparecem num mini-painel na tela.
- Árvores/pedras/arbustos não ficam mais transparentes por dentro; câmera com plano próximo maior; rochas com colisão maior.
- Dinossauros: desviam de obstáculos/água em vez de parar do nada; novo ataque (arma o bote, investe e morde).
- Bots: sobem de nível e gastam pontos de atributo, fogem de agressivos, bebem/caçam/cozinham, fabricam tocha/corda/bandagem/flechas, constroem casas de 4 estilos com quintal cercado e demolem a casa antiga ao mudar de lugar.
- Mapa: nomes das regiões.

## v1.1
- CORREÇÃO DO CHAT: mundos salvos em versões antigas não tinham a Lúcia (por isso o chat ficava vazio e nada do que você escrevia aparecia). Agora ao continuar qualquer mundo antigo a Lúcia (e o Caio) são criados automaticamente e a história deles começa do zero.
- Física a 60 Hz (menos carga no celular).

## v1.2
- Dinossauros, ferramentas e mãos agora são SUAVES (malha arredondada pré-calculada, sem blocos). Arquivos .vsm em assets/voxel.
- Lúcia/Caio/sobreviventes conversam sobre QUALQUER assunto (afeto, piadas, sentimentos, dinos, mundo, jogo, planos...) com respostas variadas que não se repetem; o afeto da Lúcia evolui.

## v1.3
- Dinossauros com olhos, narinas e luz de contorno; malhas suaves refeitas.

## v1.4
- Resolução 3D automática: o jogo baixa/sobe a resolução sozinho para manter ~45 FPS.

## v1.5
- Ícones realistas (das suas imagens de referência) para estruturas, ferramentas, recursos, comida e armaduras.
- Voadores refeitos do zero (Pteranodonte, Quetzal, Argentavis, Tapejara, Dimorphodon): asas largas, bico, crista, olhos.
