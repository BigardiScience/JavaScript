extends GutTest
## Percorre encontros e gatilhos do capítulo com o motor real e apresentação abreviada.

class StoryRuntime extends GameRuntime:
	var endings := 0

	func say(_who: String, _text: String, _color := Color.WHITE) -> void:
		await get_tree().process_frame

	func wait(_t: float) -> void:
		await get_tree().process_frame

	func fade_out(_t := 0.5, _col := Color.BLACK) -> void:
		pass

	func fade_in(_t := 0.5) -> void:
		pass

	func tint(_on: bool, _col := Color(.1, .45, 1)) -> void:
		pass

	func card(title: String, _sub := "", _hold := 2.2) -> void:
		if title == "Fim do Capítulo 1":
			endings += 1

	func walk_to(a: Actor, pos: Vector3, _speed := 3.5) -> void:
		await get_tree().process_frame
		if is_instance_valid(a):
			a.position = pos

	func show_title() -> void:
		in_title = true

var scene: StoryRuntime
var chapter: Chapter01

func before_each() -> void:
	scene = add_child_autofree(StoryRuntime.new())
	scene.set_process(false)
	scene.set_process_input(false)
	scene.rpg.test_mode = true
	scene.in_title = false
	chapter = scene.chapter
	Flags.reset_chapter(chapter.chapter_id)

func test_derrota_retry_vitoria() -> void:
	await scene.goto("esgoto")
	chapter.combat.pragas()
	for frame in 120:
		if scene.in_combat:
			break
		await get_tree().process_frame
	assert_true(scene.in_combat)
	watch_signals(scene)
	await scene.player_down()
	assert_signal_emit_count(scene, "combat_lost", 1)
	assert_true(scene.in_combat)
	assert_false(scene.downed)
	assert_eq(scene.endings, 0)
	assert_eq(scene.hp, scene.max_hp)
	for enemy: Actor in scene.enemies:
		enemy.dead = true
	scene.update_combat(0.0)
	for frame in 20:
		await get_tree().process_frame
	assert_signal_emit_count(scene, "combat_won", 1)
	assert_eq(scene.endings, 1)
	assert_eq(scene.followers.size(), 3)
	for ally: Actor in scene.followers:
		assert_eq(ally.state, "idle")

func test_liz_registra_sadie_depois_de_chegar() -> void:
	await scene.goto("recepcao")
	var director: Chapter01Recepcao = chapter.directors["recepcao"]
	await director._liz_chega()
	assert_eq(scene.triggers.size(), 1)
	for frame in 5:
		await get_tree().process_frame
	assert_eq(scene.triggers.size(), 2)
	assert_eq(director.cast.liz.position, Game.tile(13, 0.6))
	await scene.run_callback(scene.triggers[1].cb)
	assert_false(director.cast.liz.visible)
	assert_eq(scene.interacts[-1].label, "Entrar na sala de reunião")

func test_caixa_e_checkpoint_do_quarto() -> void:
	await scene.goto("quarto")
	Flags.set_flag(chapter.chapter_id, &"radio", true)
	Flags.set_flag(chapter.chapter_id, &"maquina", true)
	Flags.set_flag(chapter.chapter_id, &"ajudou_fumiko", true)
	await scene.goto("quarto")
	assert_false(Flags.get_flag(chapter.chapter_id, &"radio"))
	assert_false(Flags.get_flag(chapter.chapter_id, &"maquina"))
	assert_true(Flags.get_flag(chapter.chapter_id, &"ajudou_fumiko"))
	await scene.goto("esgoto")
	chapter.sewer.abrir_caixa(["elmo_kaiho"], "Teste")
	assert_true(scene.rpg.rules.equipamento.possui("elmo_kaiho"))
	await get_tree().process_frame
