# Negridão · reestruturação do Capítulo 1

## 1. Diagnóstico

A base é o ZIP do commit `18273347f68f867b5846d9753b38a09a2bd9ed42`. A comparação inicial cobriu todos os 1.265 arquivos. O capítulo tinha 1.219 linhas e o arquivo de figurantes tinha 455. O catálogo terminava corretamente, com 28 NPCs.

| Severidade | Achado na base | Tratamento |
| --- | --- | --- |
| Crítica | O encontro esperava exclusivamente por vitória. O motor já reanimava o jogador após uma derrota, mas o capítulo não distinguia derrota recuperável de abandono da cena. | O encontro recebe vitória, derrota ou cancelamento. A derrota mantém a tentativa disponível. Só a vitória inicia o epílogo. |
| Alta | Sadie dependia de polling de posição. Atores e alvos de objetivos podiam sobreviver como referências inválidas após a troca de mapa. | O percurso de Liz habilita o gatilho ao chegar. O capítulo valida a geração do mapa e a validade do elenco nas continuações. |
| Alta | Estado de sala, dados persistentes e referências de nós compartilhavam um dicionário. A coleta de recompensas podia avançar antes da concessão ou aguardar diálogo antes de conceder. | Flags escalares por capítulo, objetivos no elenco transitório e concessão de itens antes da continuação narrativa. |
| Média | Dados, interpretação de conversas e construção do cenário dependiam do mesmo objeto. | Resources individuais, interpretador com validação recursiva, construtor e diretores de cena separados. |
| Baixa | Índice de aparência sem limite, caminhos do launcher pouco portáveis e titularidade ambígua de tweens. | Limites testados, seleção de executável e tweens vinculados aos nós animados. |

### Auditoria dos 20 pontos solicitados

| Nº | Local | Resultado |
| --- | --- | --- |
| 1 | `scenes/esgoto.gd · abrir_caixa` | Verifica o motor, o controlador RPG e a ficha antes de consultar o inventário. |
| 2 | `chapter_01_build.gd · build_quarto` | Reentrar no quarto reinicia rádio, máquina, janela, uniforme e luvas. As escolhas de NPC têm duração de capítulo. |
| 3 | `chapter_01_effects.gd · blood` | Verifica posição finita e validade do nó retornado. O motor original normalmente construía uma malha. O teste também cobre um retorno nulo. |
| 4 | `chapter_01_effects.gd · kill_rat` | Confere se a praga está na árvore e vincula o tween ao próprio ator. |
| 5 e 10 | `scenes/recepcao.gd` | Liz percorre os pontos enquanto o jogador pode segui-la. A chegada registra o gatilho de Sadie. |
| 6 | `chapter_01_combat.gd` e `main.gd` | Sinais explícitos de vitória, derrota e resultado do encontro. Troca de nível libera a espera. A retomada conserva as duas falas originais de derrota. |
| 7 | `scenes/esgoto.gd · _hidetaka` | A interação biométrica é registrada em `_hidetaka`. O callback `_digital` abre o portão. A publicação do objetivo ocorre depois do registro da interação, incluindo a contagem de sucata. |
| 8 | `scenes/quarto.gd · _comoda` | A luva ocupa uma única entrada no RPG. O texto apresentado permanece “Luvas pretas”. Se a mochila estiver cheia, a cômoda permite tentar outra vez. A carga do save antigo reconcilia a duplicata quando o equipamento já existe. |
| 9 | `chapter_01_cast.gd · p_tatsuya` | Os estágios 0 a 3 conservam os sprites originais. Índices externos geram aviso e usam o extremo mais próximo. |
| 11 | `npc_data.gd · prov` | Campo preservado e documentado. O carregador de sprites utiliza o valor como arte de reserva. |
| 12 | `dialogue_action.gd` e `npc_director.gd` | As dez ações já tinham execução. A nova versão valida aridade, tipos, condições e opções aninhadas antes dos efeitos. Uma escolha sem opção disponível é tratada. |
| 13 | `chapter_01_combat.gd · pragas` | Após a vitória, os três aliados voltam a seguir o jogador, com estado de repouso. |
| 14 | `scenes/esgoto.gd · abrir_caixa` | Tenta a coleta de cada item ausente antes de abrir o diálogo. O inventário decide capacidade por item. Itens recusados continuam disponíveis em outra interação. |
| 15 | `chapter_01_effects.gd · hologram` | Dicionário de células `Vector3i` e cores, altura limitada e teste do volume de 44 × 6 × 26. |
| 16 | `data/npcs/` | Arquivo de origem íntegro. Os 28 Resources foram comparados ao dicionário original, incluindo ordem, condições e réplicas. |
| 17 | `export_presets.cfg` | Preset Windows exporta os recursos, JSON do RPG e Resources de dados. Exclui testes, GUT e material de autoria. |
| 18 | `chapters/chapter_01/` | Aparências reunidas em `Chapter01Cast`, inclusive a variação de Hajimi com machado. Cada cenário tem seu roteiro. |
| 19 | `autoload/flag_store.gd` | Flags de uniforme e luvas usam o namespace `chapter_01`. Novo jogo reinicia o capítulo. Checkpoints legados continuam aceitos. |
| 20 | `Game.tile(x, z, height)` | A assinatura antiga era `at(tx, tz, y = 0)`. O terceiro argumento é a altura. O adaptador tipado mantém as posições e o deslocamento original de meio ladrilho. |

## 2. Pastas e responsabilidades

```text
res://
├── main.tscn, main.gd, world.gd
├── autoload/                 game_state.gd e flag_store.gd
├── core/                     actor.gd, chapter_base.gd, level_builder.gd
├── chapters/chapter_01/
│   ├── chapter_01.gd         composição e prólogo
│   ├── chapter_01_build.gd   geometria e colocação de atores
│   ├── chapter_01_cast.gd    aparências e elenco do mapa atual
│   ├── chapter_01_dialogue.gd
│   ├── scenes/               sonho, quarto, recepcao, reuniao, rua e esgoto
│   ├── chapter_01_combat.gd  encontro com as pragas e epílogo
│   └── chapter_01_effects.gd holograma, sangue, machado e morte roteirizada
├── data/npcs/                esquema NPCData e 28 arquivos .tres
├── systems/dialogue/         esquema das ações e diretor de NPCs
├── ui/game_hud.gd            diálogos, objetivos, vida, cartões e menu inicial
├── rpg/                      regras, equipamento, progressão, magias e combate
├── sprites/, texturas/       arte original
├── tests/narrative/          testes GUT
├── addons/gut/               GUT 9.5.0 e licença MIT
└── export_presets.cfg
```

## 3. Heranças

```text
Node
 ├─ GameState (autoload Game)
 ├─ FlagStore (autoload Flags)
 ├─ GameRuntime (cena principal)
 ├─ ChapterBase → Chapter01
 ├─ Chapter01Dialogue → um diretor para cada um dos seis cenários
 ├─ Chapter01Combat
 └─ NPCDirector
Node3D → Actor
CanvasLayer → GameHUD
Resource → NPCData
RefCounted
 ├─ LevelBuilder → Chapter01Build
 ├─ Chapter01Cast
 ├─ Chapter01Effects
 └─ DialogueAction
```

O orquestrador reúne o construtor, o elenco, o diretor do cenário e o encontro. O serviço `Game` expõe o diálogo e a navegação por ladrilhos. Construção 3D e operações de combate usam o motor tipado em `Game.runtime`. O diretor de figurantes recebe apenas o identificador de capítulo. Ele emite `npc_talked` e usa `Flags` para as escolhas persistentes. O serviço de flags emite `flag_changed`.

## 4. Código completo

Os arquivos da árvore acima são as implementações executadas por `main.tscn`. Cada NPC tem um Resource editável com nome, folha, arte de reserva, falas de proximidade, primeira conversa e réplicas. O código de cada cena referencia os Resources, dados do RPG e sprites pelos caminhos do projeto.

## 5. Changelog

- Separação do roteiro, construção, elenco, efeitos e combate. Extração de `Actor` e do HUD do script principal.
- Remoção do ciclo entre capítulo e figurantes. A coleta, as escolhas condicionais e a transição de objetivos passam por caminhos testados.
- Registro de tipos reutilizáveis com `class_name`, anotações de tipos nas APIs e documentação no código. Referências de alvos de projéteis são fracas durante o tween.
- Compatibilidade com saves no início de cada cenário. Objetos do Godot ficam fora do dicionário persistente. O modelo continua sendo um checkpoint de entrada, não uma gravação no meio de uma fala.
- Launcher do editor aceita `GODOT_EXE`, o local convencional em Downloads e `godot.exe` no PATH.
- GUT incorporado ao projeto para executar a suíte sem baixar plugins. O carregador possui uma adaptação de uma linha para a configuração opcional de avisos no Godot 4.7.

## 6. Testes

Na raiz, com Godot 4.7.2 no PATH:

```sh
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/narrative -gexit
godot --headless --path . -- --rpg-test
godot --headless --path . -- --auto
```

A suíte GUT cobre isolamento e restauração das flags, catálogo, dez operações do parser, ambos os lados das condições, escolhas bloqueadas, entradas malformadas, limites de aparência, holograma e sangue. Os testes de cena exercitam o ciclo derrota → retomada → vitória, a chegada de Liz e a disponibilidade dos itens da caixa antes do avanço do diálogo. A suíte de RPG mantém um diagnóstico de erro **intencional** para testar seu próprio contador. O resultado aparece no final do log.

A auditoria comparou todas as propriedades de cada NPC com a origem, 159 chamadas narrativas literais (incluindo pensamentos vinculados a interações) e os arquivos de sprites, texturas, design e regras JSON. Para homologação manual no Windows, abra um checkpoint com equipamento antigo, siga Liz com o controle real e jogue o combate final com arma e escudo.

## 7. Checklist de migração e exportação

1. Guarde uma cópia de `user://negridao.cfg`. No Windows com a configuração padrão, esse arquivo fica em `%APPDATA%\Godot\app_userdata\Negridão`. O launcher PowerShell usa a pasta local `dados` como raiz de APPDATA.
2. Extraia o projeto completo em **outra pasta**. Isso evita manter scripts antigos com UIDs já migrados.
3. Abra `project.godot` com Godot 4.7.2. Aguarde a primeira importação. Os Autoloads `Flags` e `Game` já estão configurados.
4. Execute as três suítes acima. Em Windows, `Iniciar.ps1 -Modo testar` também faz a importação e grava os logs em `testes`.
5. Para testar a migração, use **Continuar** com uma cópia do save. Confira localização, inventário, luvas e conversas repetidas. **Novo jogo** reinicia o estado do capítulo.
6. Para exportar, instale os templates da mesma versão do editor, crie a pasta de saída e execute `godot --headless --path . --export-release "Windows Desktop" exportar/Negridao.exe`. Distribua o EXE e o PCK juntos.
7. Para voltar à versão de origem, reabra a pasta anterior e restaure a cópia do save. Não é necessária conversão manual de diálogos, mapas ou inventário.
