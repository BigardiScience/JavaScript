# Negridão · Paper Doll de 128 × 128

## Abrir e conferir

Abra o `project.godot` do projeto completo e deixe o Godot importar os arquivos. Se estiver incorporando a atualização em outra cópia do mesmo projeto, o ZIP de atualização segue os caminhos relativos à pasta de `project.godot`. Mescle os arquivos que você já tiver editado.

Na tela de título, F6 abre a arena. F8 alterna entre quatro armas e Tab dá acesso ao equipamento. Equipe a espada curta e um escudo para conferir a defesa. Pressionar o botão de defesa abre a aparada de 0,32 s (as luvas de treino acrescentam 0,04 s). Durante essa janela, um acerto válido é aparado. Com escudo, continuar segurando mantém a redução de dano frontal depois da janela. Soltar baixa o escudo. O grimório continua sem aparada.

## Entregar a próxima arte

1. Coloque o corpo em `sprites/<id_do_modelo>/`. Comece com `frente.png`, `costas.png` e `lado.png` (perfil olhando para a direita). Exporte cada quadro em RGBA de **128 × 128**, com o mesmo registro dos pés. Preserve as margens transparentes. Desenhe o corpo com a mão livre para que o equipamento possa mudar.
2. Acrescente os quadros da ação. Exemplos válidos incluem `frente_parry_1.png`, `frente_parry_2.png`, `lado_ataque_1.png` e `costas_andar_1.png`. Também é possível usar uma tira horizontal, como `frente_andar_sheet.png`, com altura 128 e largura igual a 128 vezes o número de quadros. Quadros avulsos nativos têm prioridade sobre uma tira da mesma ação. A lateral esquerda usa o espelhamento da direita ou a passada própria de `lado_andar_esquerda_sheet.png`.
3. Ao entregar o idle de uma direção, aquela direção passa a usar as poses de 128. Ausente uma ação, o corpo mostra o idle da própria direção. Personagens que ainda só têm a arte antiga continuam aparecendo durante a migração.
4. Para roupas, botas, luvas, cabelo e elmo, exporte **só a peça**, nas mesmas posições e com os mesmos nomes do corpo. Uma camada inteiramente transparente também é um quadro válido. Reserve o corpo sem cabelo e a pasta `<modelo>_cabelo` quando um elmo fechado precisar esconder todo o cabelo. O Tatsuya fornecido já traz cabelo e casaco nos pixels do corpo.
5. Para uma arma, mantenha seu PNG independente. Em `rpg/equipamento.gd`, `sprite_arma` aponta para a imagem e `pivo_arma` indica o ponto da pega **no PNG da arma**. Um pivô bem marcado permite que equipamentos de tamanhos diferentes ocupem a mesma mão.

O campo `visual` do item identifica a pasta da roupa. Por exemplo, o uniforme usa `sprites/tatsuya_uniforme/`. Para a figurante cujo modelo é `fig_aiko`, a versão da peça fica em `sprites/fig_aiko_uniforme/`. O atributo e a posse do item são independentes da disponibilidade da arte.

## Marcar a mão e os pontos do modelo

Crie `sprites/<id_do_modelo>/encaixes.tres`. Use o arquivo de Tatsuya como referência de formato. Cada chave identifica a direção e a ação. Cada entrada da lista corresponde a um quadro, na ordem dos PNGs ou das células da tira. Meça em pixels da imagem original, com a origem no canto superior esquerdo. No perfil esquerdo fornecido por uma tira, os pontos são registrados no perfil canônico voltado à direita.

Trecho do parry frontal de Tatsuya. No terceiro quadro a mão sobe junto ao rosto.

```ini
[gd_resource type="Resource" format=3]

[resource]
metadata/poses = {
"down/parry": [
    {"mao": Vector2(46, 89)},
    {"mao": Vector2(44, 84)},
    {"mao": Vector2(68, 59)},
    {"mao": Vector2(75, 66)},
    {"mao": Vector2(46, 89)}
]
}
```

| Campo | O que medir |
|---|---|
| `mao` | Centro da luva que empunha a arma. No ataque de Tatsuya, marque a mão direita durante todo o arco, inclusive quando passa atrás da cabeça. |
| `arma_atras` | Use `true` nos quadros em que o corpo deve cobrir a arma sacada. |
| `oeste` | Na lateral voltada à esquerda, este dicionário substitui os pontos que mudam com a perspectiva. Meça na célula canônica antes do espelhamento. |
| `porte` | Posição do pivô da arma quando guardada, para esta vista. |
| `apoio` | Centro da segunda mão quando a arte mostra uma pega de duas mãos. |
| `escudo`, `escudo_costas` | Centro do escudo levantado e guardado. |
| `varinha_mao`, `varinha_cinto` | Pivô da varinha na mão esquerda e no cinto. |
| `queixo` | Coordenada Y logo abaixo do rosto ou cabelo a proteger em frente e costas. A composição reutiliza os pixels e a transparência dessa região. |
| `sola` | Linha Y de contato com o chão quando roupa, arma ou efeito passa abaixo dos pés. |
| `angulo_parry` | Rotação em graus para ajustar a diagonal da arma naquela pose. |

A tira frontal `frente_golpeespada_sheet.png` do Tatsuya é espelhada por célula ao carregar. Os pontos de `down/golpeespada` usam a célula já espelhada, com a mão direita à esquerda da tela no início do golpe.

As direções dos encaixes são `down`, `up` e `side`. Use ações como `idle`, `walk`, `walk_left`, `atk`, `parry`, `cast`, `guard` ou `hit`. Um NPC novo pode usar esse recurso sem uma classe de corpo em GDScript. Para exibir sua arma em repouso e sacada, marque `porte` e `mao` nos quadros relevantes. As posições de Tatsuya pertencem às proporções da arte dele.

## Equipar um NPC no Inspetor

Abra, por exemplo, `res://data/npcs/aiko.tres`. Em **Equipamento individual**, preencha a classe quando houver exigência de proficiência. Em **Mochila inicial**, use os IDs dos itens. Em **Equipado inicial**, use pares de slot e ID, como `uma_mao → espada_curta` e `escudo → escudo_leve`. Um item já configurado como equipado pode ficar fora da lista da mochila.

Para o elenco criado pelo roteiro, selecione o nó raiz de `main.tscn`. Em **Perfis equipamento NPC**, use o ID persistente do personagem como chave e um recurso `NPCData` como valor. Hajimi usa `hajimi`, inclusive nas cenas em que troca de aparência. Os demais IDs nomeados do elenco principal são `klein`, `hiroshi`, `liz`, `joseph` e `hidetaka`. As configurações iniciais valem para uma nova ficha. O save recupera as trocas feitas em jogo.

## Equipar por script

```gdscript
func armar_guarda(npc: Actor) -> void:
    var bolsa := npc.equipamento_npc
    if bolsa == null:
        return
    if not bolsa.possui("espada_curta"):
        bolsa.obter("espada_curta")
    var erro := npc.trocar_equipamento("uma_mao", "espada_curta")
    if erro.is_empty():
        Game.runtime.show_weapon(npc, true)
    else:
        push_warning(erro)
```

Para guardar a arma, chame `Game.runtime.show_weapon(npc, false)`. Para transferi-la do slot de volta à mochila, use `npc.trocar_equipamento("uma_mao", "")`. Ao criar um ator por script com `Game.runtime.spawn`, passe um `npc_id` estável para restaurar o inventário entre cenas e em saves. Dois NPCs podem compartilhar o mesmo sprite e ter fichas diferentes. Um ator sem ID persistente tem equipamento local à sua instância.


## Ampliar o catálogo de slots

Os oito slots atuais estão em `rpg/slots_equipamento.gd`. Use IDs de texto estáveis. Eles também são as chaves dos recursos de NPC e dos saves.

1. Acrescente o novo ID e seu rótulo em `NOMES`. A linha da ficha, as opções de troca, o equipamento do NPC e a restauração do save percorrem esse cadastro. Um save anterior terá o novo slot vazio.
2. Cadastre a peça em `rpg/equipamento.gd`, com o ID em `slot` e os atributos desejados. O novo slot armazena uma peça. Os conflitos de empunhadura são específicos das mãos.
3. Se a peça aparecer no corpo, indique a pasta em `visual` e registre a profundidade da camada em `ORDEM_CAMADAS`. O nome da camada é o ID do slot. `CAMADAS_COMPARTILHADAS` atende aos slots que desenham na mesma camada, como as duas opções de empunhadura. Uma peça apenas de ficha pode omitir `visual`.
4. Os ícones da ficha seguem `sprites/icones/<id_do_item>.png` e `sprites/icones/vazio_<id_do_slot>.png`. Bônus já agregados pela ficha, como Defesa e PM, passam pela mesma soma dos outros equipamentos. Um efeito de jogo inédito precisa de sua própria regra.
