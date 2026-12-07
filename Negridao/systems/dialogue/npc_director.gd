class_name NPCDirector extends Node
## Cria figurantes e interpreta seus diálogos sem conhecer a classe do capítulo.
signal npc_talked(id: String)
var chapter_id: StringName

# FIX: catálogo completo do ZIP, com recursos explícitos inclusive na exportação.
const CATALOG := {
	"fumiko": preload("res://data/npcs/fumiko.tres"),
	"kenji": preload("res://data/npcs/kenji.tres"),
	"tanaka": preload("res://data/npcs/tanaka.tres"),
	"yumi": preload("res://data/npcs/yumi.tres"),
	"goro": preload("res://data/npcs/goro.tres"),
	"haru": preload("res://data/npcs/haru.tres"),
	"shin": preload("res://data/npcs/shin.tres"),
	"daichi": preload("res://data/npcs/daichi.tres"),
	"aiko": preload("res://data/npcs/aiko.tres"),
	"ryo": preload("res://data/npcs/ryo.tres"),
	"sora": preload("res://data/npcs/sora.tres"),
	"nanami": preload("res://data/npcs/nanami.tres"),
	"bunta": preload("res://data/npcs/bunta.tres"),
	"kaito": preload("res://data/npcs/kaito.tres"),
	"chie": preload("res://data/npcs/chie.tres"),
	"isamu": preload("res://data/npcs/isamu.tres"),
	"wanuki": preload("res://data/npcs/wanuki.tres"),
	"saito": preload("res://data/npcs/saito.tres"),
	"ragnar": preload("res://data/npcs/ragnar.tres"),
	"sho": preload("res://data/npcs/sho.tres"),
	"ito": preload("res://data/npcs/ito.tres"),
	"mori": preload("res://data/npcs/mori.tres"),
	"kuro": preload("res://data/npcs/kuro.tres"),
	"hana": preload("res://data/npcs/hana.tres"),
	"taro": preload("res://data/npcs/taro.tres"),
	"gen": preload("res://data/npcs/gen.tres"),
	"rin": preload("res://data/npcs/rin.tres"),
	"daigo": preload("res://data/npcs/daigo.tres"),
}

func _ready() -> void:
	for id: String in CATALOG:
		if not CATALOG[id].valid():
			push_error("NPC inválido: " + id)

## cria o figurante no mapa; wander = área onde ele anda (vazio = parado)
func spawn(id: String, pos: Vector3, face := 0.0, wander := Rect2()) -> Actor:
	var d: NPCData = CATALOG.get(id)
	if d == null:
		push_warning("Figurante desconhecido: " + id)
		return null
	var a = Game.runtime.spawn({"sprite": d.sprite, "prov": d.prov, "npc_id": id,
		"classe_equipamento": d.classe_equipamento, "inventario": d.mochila_inicial,
		"equipado": d.equipado_inicial}, pos, face)
	a.set_meta("npc", id)
	if wander.size != Vector2.ZERO:
		a.area = wander
		Game.runtime.wanderers.append(a)
	Game.runtime.add_barker(a, d.latidos)
	return a


## coloca o "[E] Falar com ..." que acompanha o figurante
func talkable(a: Actor, id: String, r := 1.5, pos: Variant = null) -> void:
	var d: NPCData = CATALOG.get(id)
	if d == null:
		push_warning("Figurante desconhecido: " + id)
		return
	var nome: String = d.nome
	if pos == null:
		Game.runtime.interact_actor(a, "Falar com " + nome, talk.bind(id, a), r)
	else:
		Game.runtime.interact_add(pos, "Falar com " + nome, talk.bind(id, a), false, r)


## Executa a primeira conversa ou uma das réplicas de retorno.
func talk(id: String, a: Actor) -> void:
	var d: NPCData = CATALOG.get(id)
	if d == null:
		push_warning("Figurante desconhecido: " + id)
		return
	var old_state := ""
	if is_instance_valid(a):
		old_state = a.state
		a.state = "scripted"
		a.mv = 0.0
		if a.pose != "lie":
			Game.runtime.face_to(a, Game.runtime.player.position)
		Game.runtime.face_to(Game.runtime.player, a.position)
	npc_talked.emit(id)
	var key := "falou_" + id
	if not Flags.get_flag(chapter_id, key, false):
		Flags.set_flag(chapter_id, key, true)
		await run(d.conversa, d.nome)
	else:
		var rep: Array = d.de_novo
		if not rep.is_empty():
			await run([rep[randi() % rep.size()]], d.nome)
	if is_instance_valid(a):
		a.state = old_state if old_state != "scripted" else "idle"


## Interpreta ações validadas, inclusive condições e efeitos de inventário.
# FIX: as dez ações já existiam; índices de escolha e dados agora são validados.
func run(acts: Array, nome: String) -> void:
	if not DialogueAction.valid(acts):
		push_warning("Sequência de diálogo inválida: " + nome)
		return
	var generation := Game.runtime.level_gen
	for act: Array in acts:
		if not Game.active(generation):
			return
		var t: String = act[0]
		match t:
			DialogueAction.SPEAK:
				await Game.say(nome, act[1])
			DialogueAction.HERO:
				await Game.say("Tatsuya", act[1])
			DialogueAction.THINK:
				await Game.think(act[1])
			DialogueAction.NARRATE:
				await Game.narrate(act[1])
			DialogueAction.GIVE:
				Game.runtime.give(act[1])
				Game.runtime.float_text(Game.runtime.player.position + Vector3(0, 2.6, 0), "+ " + str(act[1]), Color(.75, 1, .8))
			DialogueAction.TAKE:
				Game.runtime.take(act[1])
			DialogueAction.SET_FLAG:
				Flags.set_flag(chapter_id, act[1], act[2])
			DialogueAction.HAS_ITEM:
				await run(act[2] if Game.runtime.count(act[1]) > 0 else act[3], nome)
			DialogueAction.HAS_FLAG:
				await run(act[2] if Flags.get_flag(chapter_id, act[1], false) else act[3], nome)
			DialogueAction.CHOOSE:
				var shown := []
				for op in act[2]:
					if op.size() < 3 or Game.runtime.count(op[2]) > 0:
						shown.append(op)
				var labels := []
				for op in shown:
					labels.append(op[0])
				if shown.is_empty():
					push_warning("Escolha sem alternativas disponíveis: " + nome)
					return
				var i: int = await Game.choose(act[1], labels)
				if not Game.active(generation) or i < 0 or i >= shown.size():
					return
				await run(shown[i][1], nome)
