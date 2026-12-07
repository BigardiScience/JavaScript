extends GutTest
## Exercita o interpretador real com uma apresentação determinística.

class DialogueRuntime extends GameRuntime:
	var transcript: Array[String] = []
	var options_shown: Array = []
	var spawn_calls := 0

	func _ready() -> void:
		add_child(rpg)
		rpg.add_child(rpg.pause_menu)
		player = Actor.new()
		add_child(player)
		set_process(false)
		set_process_input(false)

	func say(who: String, text: String, _color := Color.WHITE) -> void:
		transcript.append(who + "/" + text)

	func choose(_question: String, options: Array) -> int:
		options_shown = options
		return 0

	func float_text(_pos: Vector3, _text: String, _col: Color) -> void:
		pass

	func spawn_cells(_cells: Dictionary, _size: float, _transparent := false) -> MeshInstance3D:
		spawn_calls += 1
		return null

var previous: GameRuntime
var scene: DialogueRuntime
var director: NPCDirector

func before_each() -> void:
	previous = Game.runtime
	scene = add_child_autofree(DialogueRuntime.new())
	Game.attach(scene)
	director = add_child_autofree(NPCDirector.new())
	director.chapter_id = &"test_dialogue"

func after_each() -> void:
	Flags.reset_chapter(director.chapter_id)
	Game.detach(scene)
	if is_instance_valid(previous):
		Game.attach(previous)

func test_todas_as_acoes_e_os_dois_ramos() -> void:
	await director.run([
		["fala", "a"], ["tatsuya", "b"], ["pensa", "c"], ["narra", "d"],
		["se_item", "chá", [], [["fala", "sem"]]], ["da", "chá"],
		["se_item", "chá", [["fala", "com"]], []],
		["se_flag", "f", [], [["fala", "antes"]]], ["flag", "f", true],
		["se_flag", "f", [["fala", "depois"]], []],
		["escolha", "?", [["oculta", [], "x"], ["visível", [["tira", "chá"]], "chá"]]]
	], "NPC")
	assert_eq(scene.transcript, ["NPC/a", "Tatsuya/b", "Tatsuya (pensando)/c", "/d", "NPC/sem", "NPC/com", "NPC/antes", "NPC/depois"])
	assert_eq(scene.options_shown, ["visível"])
	assert_eq(scene.count("chá"), 0)

func test_dados_e_esquemas_invalidos() -> void:
	assert_eq(NPCDirector.CATALOG.size(), 28)
	for data: NPCData in NPCDirector.CATALOG.values():
		assert_true(data.valid(), data.nome)
	for malformed: Variant in [[["outra", "x"]], [["da"]], [["se_flag", "f", 1, []]], [["escolha", "?", [["x", [123]]]]]]:
		assert_false(DialogueAction.valid(malformed))
	await director.run([["da", "item"], ["desconhecida", ""]], "NPC")
	assert_engine_error("Sequência de diálogo inválida")
	assert_eq(scene.count("item"), 0)

func test_estagios_e_efeitos_invalidos() -> void:
	assert_eq(Chapter01Cast.p_tatsuya(-1), Chapter01Cast.p_tatsuya(0))
	assert_eq(Chapter01Cast.p_tatsuya(4), Chapter01Cast.p_tatsuya(3))
	assert_engine_error("fora de 0..3: -1")
	assert_engine_error("fora de 0..3: 4")
	Chapter01Effects.blood(Vector3(NAN, 0, 0))
	Chapter01Effects.blood(Vector3(0, INF, 0))
	assert_eq(scene.spawn_calls, 0)
	Chapter01Effects.blood(Vector3.ZERO)
	assert_eq(scene.spawn_calls, 1)
	var volume := AABB(Vector3(-0.5, -0.5, -0.5), Vector3(44, 6, 26))
	for cell: Vector3i in Chapter01Effects.hologram():
		if not volume.has_point(Vector3(cell)):
			fail_test("Célula fora do holograma: %s" % cell)
			return
	pass_test("Volume do holograma válido")
