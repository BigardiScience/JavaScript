class_name RpgBindings extends RefCounted
## Preferências e validação dos comandos do jogador.

const CONFIG := "user://controles.cfg"
const ACTIONS := {
	"attack": ["Ataque básico", KEY_J, -MOUSE_BUTTON_LEFT],
	"block": ["Bloquear / aparar", -MOUSE_BUTTON_RIGHT, 0],
	"dodge": ["Esquivar", KEY_SPACE, 0],
	"skill_1": ["Habilidade 1", KEY_1, 0],
	"skill_2": ["Habilidade 2", KEY_2, 0],
	"skill_3": ["Habilidade 3", KEY_3, 0],
	"skill_4": ["Habilidade 4", KEY_4, 0],
	"forward": ["Andar para a frente", KEY_W, KEY_UP],
	"back": ["Andar para trás", KEY_S, KEY_DOWN],
	"left": ["Andar para a esquerda", KEY_A, KEY_LEFT],
	"right": ["Andar para a direita", KEY_D, KEY_RIGHT],
	"sprint": ["Correr", KEY_SHIFT, 0],
	"interact": ["Interagir", KEY_E, 0],
	"lantern": ["Lanterna", KEY_F, 0],
	"camera_left": ["Girar câmera à esquerda", KEY_Q, 0],
	"camera_right": ["Girar câmera à direita", KEY_R, 0],
	"zoom_in": ["Aproximar câmera", KEY_EQUAL, -MOUSE_BUTTON_WHEEL_UP],
	"zoom_out": ["Afastar câmera", KEY_MINUS, -MOUSE_BUTTON_WHEEL_DOWN],
	"sheet": ["Ficha do personagem", KEY_TAB, 0],
	"next_wave": ["Próximo encontro na arena", KEY_N, 0],
}
const HELD := ["block", "forward", "back", "left", "right", "sprint"]

var keys: Dictionary = default_keys()


## Fornece o mapeamento inicial dos comandos.
func default_keys() -> Dictionary:
	var defaults := {}
	for id in ACTIONS:
		defaults[id] = [ACTIONS[id][1], ACTIONS[id][2]]
	return defaults


## Lê as preferências de controles salvas.
func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG) == OK:
		var saved := default_keys()
		for id in ACTIONS:
			saved[id] = config.get_value("controles", id, saved[id])
		if valid_keys(saved):
			keys = saved
	apply()


## Valida os códigos e detecta associações repetidas.
func valid_keys(values: Dictionary) -> bool:
	var used := {}
	for id in ACTIONS:
		var pair = values[id]
		if not pair is Array or pair.size() != 2 or pair == [0, 0]:
			return false
		for code in pair:
			if not code is int or not allowed(id, code):
				return false
			if code == 0:
				continue
			if used.has(code):
				return false
			used[code] = true
	return true


## Verifica se a tecla ou botão é permitido para a ação.
func allowed(id: String, code: int) -> bool:
	if code > 0:
		return code != KEY_ESCAPE and code != KEY_BACKSPACE
	if code == 0:
		return true
	var mouse := -code
	return mouse <= MOUSE_BUTTON_XBUTTON2 and (id not in HELD or mouse not in [4, 5, 6, 7])


## Instala o mapeamento atual no InputMap.
func apply() -> void:
	for id in ACTIONS:
		var action := action_name(id)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		Input.action_release(action)
		InputMap.action_erase_events(action)
		for code: int in keys[id]:
			if code > 0:
				var key := InputEventKey.new()
				key.physical_keycode = code as Key
				InputMap.action_add_event(action, key)
			elif code < 0:
				var mouse := InputEventMouseButton.new()
				mouse.button_index = -code as MouseButton
				InputMap.action_add_event(action, mouse)


## Resolve o nome da ação no InputMap.
func action_name(id: String) -> StringName:
	return StringName("rpg_" + id)


## Detecta se o evento acionou o comando.
func is_pressed(event: InputEvent, id: String) -> bool:
	return event.is_action_pressed(action_name(id))


## Consulta se o comando permanece pressionado.
func held(id: String) -> bool:
	return Input.is_action_pressed(action_name(id))


## Converte um evento de entrada em código de tecla ou botão.
func event_code(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if event is InputEventMouseButton:
		return -event.button_index
	return 0


## Formata um código de entrada para exibição.
func text_for(code: int) -> String:
	match code:
		0: return "—"
		KEY_SPACE: return "Espaço"
		KEY_UP: return "Seta para cima"
		KEY_DOWN: return "Seta para baixo"
		KEY_LEFT: return "Seta à esquerda"
		KEY_RIGHT: return "Seta à direita"
		-MOUSE_BUTTON_LEFT: return "Mouse esquerdo"
		-MOUSE_BUTTON_RIGHT: return "Mouse direito"
		-MOUSE_BUTTON_MIDDLE: return "Mouse central"
		-MOUSE_BUTTON_WHEEL_UP: return "Roda para cima"
		-MOUSE_BUTTON_WHEEL_DOWN: return "Roda para baixo"
		-MOUSE_BUTTON_WHEEL_LEFT: return "Roda à esquerda"
		-MOUSE_BUTTON_WHEEL_RIGHT: return "Roda à direita"
	if code < 0:
		return "Mouse %d" % -code
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(code as Key)
	var layout_key := DisplayServer.keyboard_get_keycode_from_physical(code as Key)
	return OS.get_keycode_string(code as Key if layout_key == KEY_NONE else layout_key)


## Formata o atalho configurado de um comando.
func label_for(id: String) -> String:
	var pair: Array = keys[id]
	return text_for(pair[0] if pair[0] != 0 else pair[1])


## Altera uma associação de controle válida.
func change(id: String, slot: int, code: int) -> String:
	if not allowed(id, code):
		return "Essa tecla ou botão não está disponível para esta ação."
	if code == keys[id][slot]:
		return ""
	if code == 0 and keys[id][1 - slot] == 0:
		return "Mantenha pelo menos uma tecla ou botão para esta ação."
	if code != 0:
		for other in ACTIONS:
			if code in keys[other]:
				return "%s já está em uso em %s." % [text_for(code), ACTIONS[other][0]]
	var next := keys.duplicate(true)
	next[id][slot] = code
	return save_settings(next)


## Grava as preferências de controles.
func save_settings(values: Dictionary) -> String:
	var config := ConfigFile.new()
	for id in ACTIONS:
		config.set_value("controles", id, values[id])
	var pending := CONFIG + ".tmp"
	if config.save(pending) != OK or DirAccess.rename_absolute(pending, CONFIG) != OK:
		DirAccess.remove_absolute(pending)
		return "Não foi possível salvar os controles."
	keys = values
	apply()
	return ""
