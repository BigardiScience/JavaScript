class_name RpgPauseMenu extends CanvasLayer
## Menu de pausa, ficha do personagem e configuração de controles.

const BG := Color("#171d28")
const CARD := Color("#202938")
const LINE := Color("#3b4a5d")
const TEXT := Color("#edf1f4")
const MUTED := Color("#abb9c9")
const ACCENT := Color("#edbd81")

var m
var rpg
var root: ColorRect
var panel: PanelContainer
var body: VBoxContainer
var screen := ""
var sheet_from_pause := false
var capture_action := ""
var capture_slot := 0
var bind_status: Label
var bind_buttons: Dictionary = {}


## Liga o componente ao motor e prepara seus recursos.
func setup(host: GameRuntime, controller: RpgController) -> void:
	m = host
	rpg = controller
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = ColorRect.new()
	root.color = Color(0.035, 0.045, 0.065, 0.82)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = menu_theme()
	root.hide()
	add_child(root)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", surface(BG, LINE, 22))
	root.add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	get_viewport().size_changed.connect(layout)


## Cria o estilo de superfície dos painéis de pausa.
func surface(color: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


## Compõe o tema dos controles do menu.
func menu_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.set_stylebox("normal", "Button", surface(CARD, LINE, 6))
	theme.set_stylebox("hover", "Button", surface(Color("#2b3749"), Color("#71839a"), 6))
	theme.set_stylebox("pressed", "Button", surface(Color("#344255"), ACCENT, 6))
	theme.set_stylebox("disabled", "Button", surface(BG, LINE, 6))
	var focus := surface(Color.TRANSPARENT, ACCENT, 6)
	focus.set_border_width_all(2)
	theme.set_stylebox("focus", "Button", focus)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_disabled_color", "Button", MUTED)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "OptionButton", theme.get_stylebox(state, "Button"))
	theme.set_stylebox("tab_selected", "TabContainer", surface(CARD, ACCENT, 8))
	theme.set_stylebox("tab_unselected", "TabContainer", surface(BG, LINE, 8))
	theme.set_stylebox("tab_hovered", "TabContainer", surface(CARD, LINE, 8))
	return theme


## Cria um rótulo para o menu de pausa.
func label(value: String, font_size := 16, color := TEXT) -> Label:
	var result := Label.new()
	result.text = value
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result


## Cria um botão para a ação indicada.
func button(parent: Node, title: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = title
	result.custom_minimum_size.y = 38
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	result.pressed.connect(callback)
	parent.add_child(result)
	return result


## Limpa a área de conteúdo do menu.
func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	bind_buttons.clear()
	bind_status = null
	capture_action = ""


## Abre o menu de pausa.
func show_pause() -> void:
	open_screen("pause")
	var heading := label("Pausa", 30)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_child(heading)
	var resume := button(body, "Continuar", close)
	if m.player != null and m.busy == 0 and not m.downed:
		button(body, "Ficha do personagem", show_sheet.bind(true))
	button(body, "Controles", show_controls)
	button(body, "Voltar ao título", confirm_exit.bind(false))
	button(body, "Sair do jogo", confirm_exit.bind(true))
	resume.grab_focus()
	layout()


## Exibe a tela selecionada dentro da pausa.
func open_screen(next: String) -> void:
	screen = next
	rpg.cancel_guard()
	get_tree().paused = true
	root.show()
	panel.visible = next != "sheet"
	rpg.menu.visible = next == "sheet"
	clear_body()


## Fecha a pausa e devolve o controle ao jogo.
func close() -> void:
	capture_action = ""
	screen = ""
	rpg.menu.hide()
	root.hide()
	get_tree().paused = false


## Exibe a ficha do personagem.
func show_sheet(from_pause := false) -> void:
	sheet_from_pause = from_pause
	open_screen("sheet")
	rpg.atualizar_menu()
	rpg.menu_close.grab_focus()
	layout()


## Fecha a ficha e restaura a tela de origem.
func close_sheet() -> void:
	if sheet_from_pause:
		show_pause()
	else:
		close()


## Exibe as associações de controles.
func show_controls() -> void:
	open_screen("controls")
	var title := label("Controles", 28)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_child(title)
	bind_status = label("Selecione um campo para mudar a tecla ou o botão.", 14, MUTED)
	bind_status.max_lines_visible = 2
	bind_status.custom_minimum_size.y = 44
	body.add_child(bind_status)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sc)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	sc.add_child(rows)
	for id in rpg.bindings.ACTIONS:
		var heading: String = {"attack": "Combate", "forward": "Movimento", "interact": "Exploração"}.get(id, "")
		if not heading.is_empty():
			rows.add_child(label(heading, 17, ACCENT))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		rows.add_child(line)
		var name_label := label(rpg.bindings.ACTIONS[id][0], 15)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(name_label)
		var pair := []
		for slot in 2:
			var b := button(line, "", begin_capture.bind(id, slot))
			b.custom_minimum_size.x = 142
			b.add_theme_font_size_override("font_size", 14)
			b.accessibility_name = "%s, tecla %d" % [name_label.text, slot + 1]
			pair.append(b)
		bind_buttons[id] = pair
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	body.add_child(footer)
	var back := button(footer, "Voltar", show_pause)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var defaults := button(footer, "Restaurar padrão", restore_defaults)
	defaults.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh_keys()
	back.grab_focus()
	layout()


## Atualiza os rótulos dos comandos.
func refresh_keys() -> void:
	for id in bind_buttons:
		for slot in 2:
			var b: Button = bind_buttons[id][slot]
			var current: String = rpg.bindings.text_for(rpg.bindings.keys[id][slot])
			b.text = "Pressione…" if id == capture_action and slot == capture_slot else current
			b.tooltip_text = current


## Aguarda nova entrada para o comando selecionado.
func begin_capture(id: String, slot: int) -> void:
	capture_action = id
	capture_slot = slot
	bind_status.text = "Pressione uma tecla ou botão. Esc cancela. Backspace limpa o campo."
	refresh_keys()


## Aplica o evento capturado ao comando.
func finish_capture(event: InputEvent) -> void:
	var code: int = rpg.bindings.event_code(event)
	if code == 0:
		return
	var message := "Alteração cancelada."
	if code != KEY_ESCAPE:
		var error: String = rpg.bindings.change(capture_action, capture_slot, 0 if code == KEY_BACKSPACE else code)
		message = "Controle salvo." if error.is_empty() else error
		m.update_help()
	capture_action = ""
	bind_status.text = message
	refresh_keys()


## Restaura os controles padrão.
func restore_defaults() -> void:
	var error: String = rpg.bindings.save_settings(rpg.bindings.default_keys())
	bind_status.text = "Controles padrão restaurados." if error.is_empty() else error
	refresh_keys()
	m.update_help()


## Exibe a confirmação de saída.
func confirm_exit(quit_game: bool) -> void:
	open_screen("confirm")
	var question := label("Sair do jogo?" if quit_game else "Voltar ao título?", 26)
	question.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_child(question)
	var summary := label("Você poderá continuar a partir do último ponto salvo.", 15, MUTED)
	summary.max_lines_visible = 3
	body.add_child(summary)
	button(body, "Cancelar", show_pause).grab_focus()
	button(body, "Sair" if quit_game else "Voltar ao título", exit_game.bind(quit_game))
	layout()


## Conclui a saída para o título ou para o sistema.
func exit_game(quit_game: bool) -> void:
	close()
	if quit_game:
		m.salvar_ao_sair()
		get_tree().quit()
	else:
		m.show_title_from_game()


## Ajusta os painéis às dimensões da janela.
func layout() -> void:
	if screen.is_empty():
		return
	if screen == "sheet":
		rpg.layout_menu()
		return
	var viewport := get_viewport().get_visible_rect().size
	var limit := Vector2(maxf(1, viewport.x - 24), maxf(1, viewport.y - 24))
	var wanted_height: float = {"pause": 332.0, "controls": 580.0, "confirm": 218.0}[screen]
	var target := Vector2(minf(650 if screen == "controls" else 380, limit.x), minf(wanted_height, limit.y))
	panel.size = target
	panel.position = (viewport - panel.size) * 0.5
	# Wrapping resolves once the containers receive the new width.
	await get_tree().process_frame
	if screen.is_empty() or screen == "sheet":
		return
	if wanted_height == float({"pause": 332.0, "controls": 580.0, "confirm": 218.0}[screen]):
		panel.size = target
		panel.position = (viewport - panel.size) * 0.5


func _input(event: InputEvent) -> void:
	if screen.is_empty():
		return
	if not capture_action.is_empty() and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			finish_capture(event)
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and rpg.bindings.event_code(event) == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		match screen:
			"pause": close()
			"sheet": close_sheet()
			_: show_pause()
	elif screen == "sheet" and event is InputEventKey and rpg.bindings.is_pressed(event, "sheet"):
		get_viewport().set_input_as_handled()
		close_sheet()
