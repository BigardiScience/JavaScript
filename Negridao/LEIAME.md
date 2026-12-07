# Negridão — ProjetoRPG (versão unificada)

Junta o projeto do Claude (motor, capítulo 1, figurantes, design do sistema) com o trabalho do ChatGPT/Codex (sistema de RPG jogável, recorte das folhas, testes).

## Como rodar

| O quê | Como |
| --- | --- |
| Jogar | `Jogar.bat` ou `powershell -ExecutionPolicy Bypass -File Iniciar.ps1` |
| Arena de testes do RPG | `Iniciar.ps1 -Modo arena`, ou F6 na tela de título |
| Testes automáticos | `Iniciar.ps1 -Modo testar` (resultados na pasta `testes/`) |
| Editor | `Abrir no Godot.bat` ou `Iniciar.ps1 -Modo editor` |

`Iniciar.ps1` procura o Godot 4.7.2 em `Downloads/Godot/` ou na variável `GODOT_EXE`.

Em Linux, os equivalentes de `Testar.bat` são:

```sh
mkdir -p testes
godot --headless --path . --import > testes/importacao.txt 2>&1
godot --headless --path . -- --rpg-test > testes/rpg.txt 2>&1
godot --headless --path . -- --auto > testes/capitulo.txt 2>&1
```

Confira `testes/integracao.json` e a linha `== TESTE FIM` em
`testes/capitulo.txt`.

Esc abre a pausa. Em Controles, você pode mudar as teclas e os botões do mouse e restaurar os padrões. Por padrão, J ou clique esquerdo ataca, pressionar o botão direito abre a janela de aparada com arma ou escudo e mantê-lo pressionado sustenta o bloqueio do escudo. O grimório não apara. Espaço esquiva, 1–4 usam habilidades e Tab abre a ficha. Na ficha, use os botões Atalho para atribuir ou retirar uma habilidade da barra.

## Sistema de RPG (Tormenta20 adaptado para tempo real)

- **Classes do livro básico (14):** Arcanista, Bárbaro, Bardo, Bucaneiro, Caçador, Cavaleiro, Clérigo, Druida, Guerreiro, Inventor, Ladino, Lutador, Nobre e Paladino. PV inicial, PV por nível e PM por nível seguem o livro. O Arcanista usa o caminho do Feiticeiro do Dragão (CAR), como na ficha do Tatsuya.
- **Multiclasse por nível, como no T20:** cada nível novo vai para a classe que você escolher no Tab. Os PV e PM somam o que essa classe dá. Há +1 ponto de atributo a cada 4 níveis, e a XP segue a tabela do livro (2º nível em 1.000; 20º em 190.000).
- **Habilidades:** 43 habilidades, 3 ou 4 por classe, liberadas nos níveis de classe 1, 3 e 5 (as do Arcanista também no 2). São adaptações próprias e usam PM. O PM regenera em combate e também quando o golpe acerta.
- **Shirogane:** a katana de gelo original de `Equipamentos.zip` é a arma inicial de duas mãos e exclusiva do Tatsuya. Ela ocupa o espaço de duas mãos, guarda o escudo e usa o ritmo dessa categoria. Saves antigos migram automaticamente. A mão de apoio aparece no cabo quando a arma é sacada. A guarda, corrida e golpes têm posições e ângulos próprios. Sua arte de 48×48 está em `sprites/armas/shirogane.png` e no ícone da ficha. O dano evolui com o nível (1d10 + 1d4 de gelo, até 2d8 + 4d6). Crítico em 19–20, dano ×2.
- **Inimigos:** Praga, Praga Robusta (esmaga em área, com alerta vermelho no chão) e Oni Infero (chefe). Todos escalam com o nível.
- **Dados:** `rpg/classes.json`, gerado por `ferramentas/gerar_classes.py`. Para ajustar números, edite o gerador e rode-o de novo.
- **Arma sacada:** o Tatsuya saca a arma equipada ao atacar ou entrar em combate e a guarda logo depois. A Shirogane tem arte própria e só Tatsuya pode usá-la. A Lâmina do Dragão Azul ocupa um espaço de equipamento comum.

## O que tem em cada pasta

| Caminho | Conteúdo |
| --- | --- |
| `main.gd`, `world.gd`, `chapters/chapter_01/`, `data/npcs/` | Motor HD-2D, capítulo 1, 28 figurantes |
| `rpg/ficha.gd` | Regras: atributos, classes, PV/PM, XP, dados e salvamento |
| `rpg/controller.gd` | Combate, habilidades com efeitos visuais, IA dos inimigos, HUD, ficha (Tab) e arena |
| `rpg/integration_test.gd` | Testes automáticos do RPG (`Testar.bat`) |
| `rpg/bindings.gd`, `rpg/pause_menu.gd`, `rpg/equipamento.gd`, `rpg/paper_doll.gd` | Controles configuráveis, menu de pausa, equipamento e Paper Doll |
| `sprites/_figurantes_revisados/` | 13 figurantes em tiras de 7 poses |
| `design_rpg/` | Design numérico anterior e simulador Python (referência) |
| `ferramentas/` | Gerador das classes e recorte de sprites |

## Equipamento (Tormenta20) e mochila

Os itens seguem as Tabelas 3-3 (armas) e 3-4 (armaduras e escudos) do livro: dano, crítico, bônus na Defesa, penalidade de armadura e peso. São 23 armas simples e marciais, 11 armaduras e 2 escudos, mais as peças do Negridão (Shirogane, Uniforme e acessórios Kaihō) e dois itens superiores (espada longa cruel, couro batido ajustado). Katana e espada bastarda ficaram de fora (exóticas; a Shirogane já é a katana do Tatsuya).

Adaptação para combate em tempo real:
- **Ritmo e alcance:** arma leve golpeia 15% mais rápido; de duas mãos, 15% mais devagar e com mais alcance (pique e alabarda alcançam ainda mais). Com isso, o dano por segundo das armas marciais fica a até 15% da espada longa.
- **Armadura pesada:** sem Destreza na Defesa e deslocamento –3m, como no livro.
- **Penalidade de armadura:** armadura e escudo somam penalidade, que deixa a esquiva mais lenta (+0,04 s por ponto).
- **Proficiência:** arma marcial sem proficiência não pode ser usada. Armadura pesada e escudo sem proficiência podem ser vestidos, mas a penalidade também sai do dano dos golpes.
- **Carga:** até 3× o valor de Força em kg sem penalidade (o jogo usa 10 + 2 × modificador; Força +4 = 54 kg); acima disso, penalidade –2 e deslocamento –3m; nunca acima de 10× (180 kg).
- **Modo história x arena:** na história, Tatsuya começa só com a Shirogane e o Uniforme Kaihō e coleta o resto: as Luvas de treino na cômoda do quarto, a caixa de suprimentos Kaihō no acampamento do esgoto (Elmo Kaihō, calças e botas), o armário de manutenção na zona de tratamento (escudo leve e espada longa) e os espólios dos inimigos. Na arena (F6 na tela de título) todos os itens ficam liberados, sem limite de mochila, sem exigência de proficiência e com a carga contando só o que está vestido.
- **Escudos:** equipados na mão esquerda com uma arma de uma mão na direita. Aparecem nas costas. Ao segurar o botão de defesa, Tatsuya alcança o escudo com a mão esquerda, traz a peça para a guarda e reduz pela metade o dano de ataques frontais. O bônus de Defesa é passivo. Os dois escudos usam o mesmo movimento em `rpg/escudos/visual_escudo.gd`. O escudo leve de madeira com aro de aço usa seis quadros do PixelLab em `sprites/escudos/`, com um quadro nas costas e outro na guarda em cada direção. Um escudo novo herda o perfil do slot `escudo` e pode definir `sprite_escudo` e `escala_escudo` no catálogo.
- **Mochila:** até 12 itens. Ao tirar a arma da direita, o escudo volta à mochila junto. Ao trocar para uma arma de duas mãos, as duas peças também voltam juntas. Se faltar espaço, a operação inteira é bloqueada.
- **Focos de duas mãos:** o cajado arcano bate como um bastão e o grimório dá um golpe curto de 1d3, com o alcance de um soco. Ambos estão no estojo de focos do acampamento do esgoto e na arena. O Mago pode conjurar com qualquer um dos dois empunhado. O Bruxo puxa a varinha do cinto com a mão esquerda durante a conjuração.
- **Espólios:** a praga às vezes deixa armas simples e armaduras leves; a praga robusta deixa a Brunea na primeira vez e depois armas marciais; o Oni sempre deixa uma arma marcial, armadura pesada, escudo pesado ou item superior.

Código: `rpg/equipamento.gd` (itens, mochila, trocas, espólios) e `rpg/ficha.gd` (carga, penalidade, Defesa, ritmo).

**Ícones:** cada item tem `sprites/icones/<id>.png` (48×48, pixel art com contorno azul-marinho, paleta do Tatsuya e dourado do menu) e cada espaço tem `sprites/icones/vazio_<slot>.png` (silhueta na moldura do menu). A ficha mostra o ícone ao lado de cada espaço e nas listas de escolha. Os ícones são gerados por `python ferramentas/gerar_icones.py`; para trocar por arte própria (por exemplo, do PixelLab), basta salvar um PNG com o mesmo nome por cima.

## Categorias e animações das armas

Na ficha, abra **Equipamento → Armas**. O slot determina a ocupação das
mãos, a categoria regula a cadência e `perfil_animacao` escolhe a postura.
A lista de duas mãos separa a Shirogane sob **Arma especial de Tatsuya**.
Se precisar guardar a arma de uma mão e o escudo para equipar uma arma
de duas mãos, a troca só ocorre quando ambos couberem na mochila.

| Arma | Categoria | Visual e postura |
| --- | --- | --- |
| Espada Básica | Uma mão | Lâmina comum do sprite original. Preserva o ID `espada_longa` nos saves. Guarda baixa e escudo na mão livre. |
| Lâmina do Dragão Azul | Uma mão | Espada superior com +1 de dano. Usa âncoras de pulso de uma mão. |
| Montante | Duas mãos | Arte e ícone próprios, guarda baixa, preparação mais longa e arco pesado. |
| Shirogane | Duas mãos exclusiva | Katana de gelo maior, transporte apoiado no ombro, guarda de combate com mão de apoio e arco de corte próprio. |

A caminhada usa o deslocamento que o personagem realmente conseguiu
percorrer. As pernas e a arma leem o mesmo quadro mesmo durante o saque
em movimento. O golpe básico tem posições de preparo, impacto e
recuperação sincronizadas com o tempo da arma. Fora de combate, a
Shirogane continua à vista enquanto Tatsuya caminha com ela sacada.

## Catálogo animado

As 26 armas do catálogo têm uma textura própria de campo e são liberadas
na arena. Na história, continuam disponíveis nos espólios ou, no caso
da Shirogane, no equipamento inicial. O slot e a categoria vêm de
`rpg/equipamento.gd`. Elas são reaproveitadas para decidir, respectivamente,
a presença da segunda mão e o ritmo do golpe.

`rpg/ataques_armas.gd` registra, por ID, as quatro poses de ataque,
o avanço do punho e a transferência de peso. Assim, estocadas de lança,
pique e florete, cortes de foice e machado e golpes de maça e martelo
seguem trajetórias diferentes. Os novos quadros de corpo e seus pontos de empunhadura ficam em
`sprites/tatsuya/`. O Paper Doll posiciona cada arma equipada sobre a mão
do quadro atual.
O braço e o cabo compartilham a posição do punho em cada passada. A
composição reserva margem transparente para os arcos dos golpes, mantendo
a origem do personagem, e o saque acompanha a passada desde o início.

As armas têm ícones separados na ficha de equipamento. Ao adicionar
uma arma, registre o slot, a categoria, o sprite e o pivô no catálogo
e defina seu arco em `rpg/ataques_armas.gd`. O gerador opcional
`ferramentas/gerar_sprites_armas.py` reaproveita os ícones do catálogo
para criar os sprites de campo. Shirogane, Montante, Dragão Azul e a
lâmina da Espada Básica conservam as artes específicas.

**Saque e guarda por direção.** Tatsuya usa quatro vistas relativas à câmera (frente, costas, direita e esquerda) durante a guarda, a caminhada armada e os golpes. Armas de uma mão usam a direita. O braço esquerdo acompanha o escudo ou a varinha quando usados. Nos ataques de duas mãos, os dois punhos acompanham o cabo. Uma base de pernas mais aberta e baixa, gerada no PixelLab, recebe o peso durante o impacto. Cortes, estocadas, pancadas e giros têm trajetórias e rastros próprios. As peças articuladas e as folhas de combate do PixelLab ficam em `sprites/tatsuya_combate/`.

## Lâmina do Dragão Azul (arma de sprite único)

Espada longa superior (1d8, 19/×2, +1 de dano pelo fogo azul), desenhada em 32×32 em `sprites/armas/lamina_dragao_azul.png` (ícone em `sprites/icones/`). Armas com `"sprite_arma"` usam um sprite só no Paper Doll: `POSE_ARMA` em `rpg/paper_doll.gd` define posição e rotação por direção (nas costas por cima do corpo, atrás de frente com o cabo no ombro, na bainha de lado e na mão quando sacada); o espelhamento de lado vem do Sprite3D. O pivô fica no punho. Ao andar e atacar com a arma sacada, a âncora segue
a mão de cada quadro. Os quadros originais ficam preservados para as demais
armas. A remoção de bainha pintada só se aplica à arte antiga.
Na história a Lâmina pode sair do Oni e na arena já está liberada.

## Paper Doll (equipamento visível no corpo)

Consulte o [guia de modelos, encaixes e equipamento individual de NPCs](docs/Paper_Doll_128.md).

O Tatsuya é desenhado por camadas num SubViewport 2D, que vira a textura do seu único Sprite3D. Assim as roupas não piscam (sem z-fighting), recebem a mesma luz do corpo, o cabelo some sob elmos fechados e a arma troca de camada conforme a direção: de costas, a bainha fica por cima; de frente, atrás do corpo; sacada de lado, na frente.

- Código: `rpg/paper_doll.gd`; ligação em `main.gd` (`update_paper_doll`, `frame_texture`).
- Dados: em `rpg/equipamento.gd`, cada item tem `"visual"` (pasta da camada) e, se for elmo fechado, `"esconde_cabelo": true`.
- Arte: `sprites/<visual>/` com os mesmos nomes e o mesmo canvas do novo corpo (128×128, pés alinhados). Quadro que faltar usa o parado da mesma direção. O item continua equipado mesmo enquanto a arte da camada estiver pendente.
- Cabelo separado: `sprites/tatsuya_cabelo/`. Hoje o cabelo está desenhado no corpo; para o elmo escondê-lo, o corpo precisa de uma versão sem cabelo.
- Teste rápido: na arena (F6 na tela de título), F7 põe e tira o Elmo Kaihō e F8 percorre Shirogane → Lâmina do Dragão Azul → Montante → Espada Básica.

Pastas de arte esperadas (no mínimo `frente.png`, `costas.png`, `lado.png`; depois `*_andar_1..4`, `lado_ataque_1..4` etc.): `tatsuya_cabelo`, `tatsuya_elmo_kaiho`, `tatsuya_uniforme`, `tatsuya_couro_batido`, `tatsuya_brunea`, `tatsuya_luvas_treino`, `tatsuya_calcas_viagem`, `tatsuya_botas_campo`, `tatsuya_espada_longa`, `tatsuya_montante`. Enquanto as camadas de arma não existirem, a lâmina continua vindo dos quadros armados atuais.

## Testes

Dê um duplo clique em `Testar.bat`. Ele faz três coisas e grava tudo na pasta `testes/`:

| Arquivo | O que confere |
| --- | --- |
| `importacao.txt` | Importação dos recursos pelo Godot |
| `integracao.json` e `rpg.txt` | 120 verificações do sistema de RPG: regras da ficha e das 14 classes, as 43 habilidades (dano, buff, cura e marca), golpe básico, atalhos, PM e recarga, aparar e bloquear, contra-ataque, IA dos três inimigos, salvamento, equipamento, pausa, controles, ficha (com ícones), mochila, trocas e itens do livro (carga, penalidade, equilíbrio das armas, espólios), Paper Doll e carregamento dos sprites. Qualquer erro de script durante o teste conta como falha. |
| `capitulo.txt` | Passa sozinho pelas seis cenas do capítulo 1 e por todas as interações, até `== TESTE FIM` |

## Exportar para .exe

O projeto já tem a predefinição **Windows Desktop** (`export_presets.cfg`), que inclui `rpg/*.json` e deixa de fora testes, ferramentas e material de referência. Os sprites são lidos pelos recursos importados, então funcionam no jogo exportado. No editor, use Projeto → Exportar. Na primeira vez, o Godot pede para baixar os modelos de exportação.

## Estado

- **GDD:** https://claude.ai/artifact/PojgTUMnHdobeLzrguEZtn


## Arquitetura de armas, posturas e corpos

Tudo que anima armas é separado por responsabilidade e usa herança, para que armas e
personagens novos herdem o comportamento sem código novo:

| Camada | Arquivo | Responsabilidade |
|---|---|---|
| Estilo de golpe | `rpg/armas/estilo_golpe.gd` + catálogo `rpg/armas/estilos_golpe.gd` | 4 quadros-chave da arma (preparo, carga, impacto, saída) e quanto o corpo avança, gira e agacha |
| Postura por tamanho | `rpg/posturas/postura_arma.gd` (base) → `postura_pequena`, `postura_media`, `postura_haste` (Artorias), `postura_grande` | guarda, passada, transporte fora de combate, amplitude e preparo do golpe, inclinação do tronco |
| Corpo do personagem | `rpg/corpos/corpo_humanoide.gd` (base) → `corpo_tatsuya.gd` | braço que segura a arma no ombro, mão recortada do próprio sprite, paleta da manga |
| Animação da arma | `rpg/armas/animacao_arma.gd` | junta estilo + postura + ajuste próprio de UMA arma |
| Catálogo / fachada | `rpg/ataques_armas.gd` | arma → estilo, ajuste, alcance e tamanho; único ponto consultado pelo Paper Doll e pelo `main.gd` |

- **Arma nova:** uma linha em `ARMAS` (e em `CLASSES` se não for média) em `rpg/ataques_armas.gd`.
- **Tamanho/postura nova:** uma classe em `rpg/posturas/` com `extends "res://rpg/posturas/postura_arma.gd"`, sobrescrevendo só o que muda, e uma linha em `POSTURAS`.
- **Corpo procedural legado:** `rpg/corpos/corpo_<nome>.gd` com `extends "res://rpg/corpos/corpo_humanoide.gd"`, informando os números do sprite dele (braço no ombro, braço da guarda alta, recorte da mão, paleta da manga, o que remover do sprite), e uma linha em `rpg/corpos/corpos.gd`. Ao carregar os sprites, o jogo gera sozinho as variantes `sem_bainha`, `porte_ombro` e `guarda_alta`; o personagem herda todas as posturas e golpes.
- **Lanças (postura do Artorias):** agachado e curvado à frente, braço erguido segurando a haste na altura da cabeça, cruzada sobre o ombro com a ponta para trás (`postura_haste.gd`).
- **Estilo de golpe novo:** `EstilosGolpe.registrar(EstiloGolpe.new(...))`.

## Golpes de habilidade (rpg/golpes)

`GolpeHabilidade` (base) define ritmo, arco da arma de lado/frente/costas, movimento do corpo
e efeitos de carga e impacto. Herdeiras: `AtaqueEspecial`, `GolpeDevastador`, `InvestidaImplacavel`;
registro em `rpg/golpes/golpes.gd`. Habilidade nova com animação: classe herdando a base + uma linha
no registro. O controller cria as partículas com `particulas(pos, cor, n, opcoes)`.

- **Ataque Especial** segue Tormenta20: gasta PM e soma +4 de dano por PM, até 1 PM no 1º nível,
  2 no 5º, 3 no 9º, 4 no 13º e 5 no 17º (`bonus_por_pm` em `classes.json`).

## Magia arcana (rpg/magia)

- `Magia` (base): círculo, escola, custo por círculo (1, 3, 6, 10, 15 PM), aprimoramentos cumulativos,
  limite de gasto pelo nível, resistência (CD = 10 + metade do nível + atributo-chave) e efeitos visuais.
  Magias: Raio Arcano (poder, 0 PM), Seta Infalível de Talude, Explosão de Chamas, Armadura Arcana, Bola de Fogo. Os cinco efeitos usam sprites do PixelLab inspirados na tecnologia do Negridão, em `sprites/magias/`. O Raio Arcano é uma descarga de energia, as setas são projéteis guiados, a Armadura Arcana é um campo holográfico e as duas magias de fogo usam plasma em cone ou em explosão.
- `CaminhoArcano` (base) → `Bruxo` (foco: sem ele, Misticismo CD 20 + custo; falhou, perde os PM),
  `Feiticeiro` (Carisma, linhagem), `Mago` (só lança o que memorizou). `LinhagemSobrenatural` → `LinhagemDraconica`.
- Canalizadores: `varinha_arcana` e `cajado_arcano` (mão secundária) são focos do Bruxo.
- `rpg/magia/grimorio.gd` registra magias e caminhos; `rules.caminho_arcano` fica no save.

A estrutura narrativa, a migração de checkpoints e os testes estão no [guia da refatoração](docs/REESTRUTURACAO.md).
