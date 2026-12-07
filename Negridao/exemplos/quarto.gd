extends Node3D
const Mundo := preload("res://world.gd")
var mundo := Mundo.new()

func _ready() -> void:
	mundo.iniciar(self)
	var banco := mundo.banco
	mundo.criar_bloco(Vector3(3, -0.25, 3), Vector3(6, 0.5, 6), banco.textura(&"madeira"), true)
	mundo.criar_bloco(Vector3(-0.25, 1.5, 3), Vector3(0.5, 3, 6), banco.textura(&"pedra"), true)
	mundo.gerar_parede_com_janela(Vector3(3, 0, -0.25))
	var pedra := banco.textura(&"pedra")
	mundo.criar_bloco(Vector3(6.25, 0.25, 3), Vector3(0.5, 0.5, 6), pedra, true)
	for x in [1.0, 5.0]:
		mundo.criar_bloco(Vector3(x, 0.25, 6.25), Vector3(2, 0.5, 0.5), pedra, true)
	mundo.gerar_cama(Vector3(1.5, 0, 2.25))
	mundo.gerar_mesa(Vector3(4.75, 0, 3.25))

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -32, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var abajur := OmniLight3D.new()
	abajur.position = Vector3(4.75, 1.9, 3.25)
	abajur.light_color = Color("ffd1a0")
	abajur.omni_range = 5.0
	abajur.shadow_enabled = true
	add_child(abajur)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9
	add_child(camera)
	var alvo := Vector3(3, 1, 3)
	camera.position = alvo + Vector3(9, 9, 9)
	camera.look_at(alvo, Vector3.UP)
	camera.make_current()
