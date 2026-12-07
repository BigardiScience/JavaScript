class_name GameHUD extends CanvasLayer
## Exibe as caixas de diálogo, cartões, objetivos, vida e menu inicial.

var dlg_box: PanelContainer
var dlg_name: Label
var dlg_text: Label
var prompt_box: PanelContainer
var prompt_lbl: Label
var obj_box: PanelContainer
var obj_lbl: Label
var hud_box: PanelContainer
var hp_bar: ProgressBar
var hud_lbl: Label
var help_lbl: Label
var fade_rect: ColorRect
var tint_rect: ColorRect
var card_box: VBoxContainer
var card_title: Label
var card_sub: Label
var title_box: VBoxContainer
var title_menu: Label

## Estilo das janelas de diálogo e dos painéis.
func window_style(alpha := 0.94) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(.1, .13, .3, alpha)
	s.border_color = Color(.9, .93, 1)
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(12)
	s.shadow_color = Color(0, 0, .08, .6)
	s.shadow_offset = Vector2(3, 4)
	s.shadow_size = 1
	return s


## Cria um rótulo com a tipografia e o contorno do jogo.
func make_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = 4
	ls.outline_color = Color(.02, .03, .12)
	l.label_settings = ls
	return l


## Envolve o controle em um painel da interface.
func panel(child: Control, alpha := 0.94) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", window_style(alpha))
	p.add_child(child)
	add_child(p)
	return p


func _ready() -> void:

	tint_rect = ColorRect.new()
	tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint_rect.color = Color(.1, .45, 1, 0)
	tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint_rect)

	var vb := VBoxContainer.new()
	dlg_name = make_label("", 20, Color(1, .82, .4))
	dlg_text = make_label("", 21, Color.WHITE)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size.y = 68
	vb.add_child(dlg_name)
	vb.add_child(dlg_text)
	dlg_box = panel(vb)
	dlg_box.visible = false

	prompt_lbl = make_label("", 18, Color.WHITE)
	prompt_box = panel(prompt_lbl, 0.85)
	prompt_box.visible = false

	obj_lbl = make_label("", 17, Color.WHITE)
	obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj_lbl.custom_minimum_size.x = 224
	obj_box = panel(obj_lbl, 0.8)
	obj_box.visible = false

	var hv := VBoxContainer.new()
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(260, 18)
	hp_bar.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(.85, .2, .25)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color(.15, .05, .08)
	hp_bar.add_theme_stylebox_override("fill", fg)
	hp_bar.add_theme_stylebox_override("background", bgs)
	hud_lbl = make_label("", 16, Color.WHITE)
	hv.add_child(make_label("Tatsuya", 16, Color(.8, .9, 1)))
	hv.add_child(hp_bar)
	hv.add_child(hud_lbl)
	hud_box = panel(hv, 0.85)
	hud_box.visible = false

	help_lbl = make_label("", 15, Color(.85, .88, 1))
	add_child(help_lbl)

	card_box = VBoxContainer.new()
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_title = make_label("", 54, Color.WHITE)
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub = make_label("", 24, Color(.75, .8, 1))
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_box.add_child(card_title)
	card_box.add_child(card_sub)
	card_box.modulate.a = 0.0

	title_box = VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var t1 := make_label("NEGRIDÃO", 78, Color(.92, .15, .2))
	t1.label_settings.outline_size = 10
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var t2 := make_label("Tokyo, 2050", 24, Color(.8, .85, 1))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_menu = make_label("", 22, Color.WHITE)
	title_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(t1)
	title_box.add_child(t2)
	title_box.add_child(make_label(" ", 18, Color.WHITE))
	title_box.add_child(title_menu)
	add_child(title_box)

	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)
	add_child(card_box)
	# o diálogo fica acima do escurecimento, para o prólogo aparecer na tela preta
	move_child(dlg_box, get_child_count() - 1)


## Reposiciona os controles conforme o tamanho da janela.
func place_ui(show_help: bool) -> void:
	var size := get_viewport().get_visible_rect().size
	dlg_box.position = Vector2((size.x - dlg_box.size.x) / 2.0, size.y - dlg_box.size.y - 24)
	prompt_box.position = Vector2((size.x - prompt_box.size.x) / 2.0, size.y - prompt_box.size.y - 28)
	obj_box.position = Vector2(size.x - obj_box.size.x - 16, 16)
	hud_box.position = Vector2(16, 16)
	help_lbl.position = Vector2(16, size.y - help_lbl.size.y - 12)
	help_lbl.visible = show_help
	card_box.position = Vector2((size.x - card_box.size.x) / 2.0, size.y * 0.38)
	title_box.position = Vector2((size.x - title_box.size.x) / 2.0, size.y * 0.2)
