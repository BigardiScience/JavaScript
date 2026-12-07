class_name GameRuntime extends Node
## Negridão - motor do jogo: mapas, personagens, câmera, diálogos, combate e menu.
## A história fica em chapters/chapter_01; os modelos e malhas em world.gd.

func _exit_tree() -> void:
	Game.detach(self)
	rpg.m = null

const W := preload("res://world.gd")
const AtaquesArmas := preload("res://rpg/ataques_armas.gd")
const Corpos := preload("res://rpg/corpos/corpos.gd")
const TirasTatsuya := preload("res://rpg/corpos/tiras_tatsuya.gd")
const SemBainha := preload("res://rpg/tatsuya_sem_bainha.gd")

const PITCH := 0.62
const RAD := 0.28
const RAT_LUNGE_TIME := 0.24
const PRAGA_TAIL_SPIN_TIME := 0.9
const STEP := 0.55
const PH := 2.0
const CS := 0.14
const VS := 0.5
const FS := 0.25
const YMIN := -12
const PIXEL_H := 340.0
const SPRITE_DIR := "res://sprites/"
const FIGURANT_FRAME_SIZE := Vector2i(72, 123)
const FIGURANT_POSES := [
	["down", "idle"], ["down", "walk"], ["down", "walk"],
	["up", "idle"], ["up", "walk"], ["side", "idle"], ["side", "walk"],
]
const DIR_NAMES := {"frente": "down", "costas": "up", "lado": "side"}
const ANIM_NAMES := {"parado": "idle", "andar": "walk", "correr": "run", "ataque": "atk", "sentado": "sit", "bote": "windup", "comendo": "eat",
	"dano": "hit", "esquiva": "dodge", "magia": "cast", "aparar": "parry", "morte": "death", "vitoria": "victory"}
const SAVE := "user://negridao.cfg"
const RPG = preload("res://rpg/controller.gd")
const PaperDoll = preload("res://rpg/paper_doll.gd")
const Equipamento = preload("res://rpg/equipamento.gd")
var rpg = RPG.new()

const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;
uniform float alpha = 0.8;
uniform sampler2D atlas : filter_nearest;
uniform bool use_tex = false;
void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(w.x * 1.7 + TIME * 1.1) * sin(w.z * 1.4 - TIME * 0.9);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (1.0 + 0.08 * floor(s * 2.0 + 0.5));
	if (use_tex) {
		vec2 uv = w.xz + vec2(TIME * 0.15, TIME * 0.05) + vec2(sin(w.z * 2.0 + TIME), cos(w.x * 2.0 + TIME)) * 0.04;
		ivec2 px = clamp(ivec2(floor(fract(uv / 2.0) * 64.0)), ivec2(0), ivec2(63));
		c *= pow(texelFetch(atlas, ivec2(64, 192) + px, 0).rgb, vec3(2.2));
	}
	float g = fract(sin(dot(floor(w.xz * 3.0), vec2(12.9898, 78.233))) * 43758.5453);
	c = mix(c, vec3(0.9), step(0.985, fract(g + TIME * 0.1)) * 0.35);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	ALPHA = alpha;
}
"""

## pós-processo HD-2D: desfoque de maquete nas bordas, brilho nas luzes, vinheta e cor
const POST_SHADER := """
shader_type canvas_item;
uniform float tilt = 1.0;
uniform float bloom = 0.6;
uniform float vignette = 0.38;
uniform float sat = 1.1;
uniform float contrast = 1.06;
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 base = texture(TEXTURE, UV);
	float d = abs(UV.y - 0.52) * 2.0;
	float b = smoothstep(0.42, 1.0, d) * tilt;
	vec3 acc = vec3(0.0);
	vec3 br = vec3(0.0);
	float w = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			vec2 o = vec2(float(x), float(y));
			float k = exp(-dot(o, o) / 3.0);
			vec3 sm = texture(TEXTURE, UV + o * px * 1.6).rgb;
			acc += sm * k;
			br += max(sm - vec3(0.72), vec3(0.0)) * k;
			w += k;
		}
	}
	acc /= w;
	br /= w;
	vec3 c = mix(base.rgb, acc, b);
	c += br * bloom * 2.2;
	c = (c - 0.5) * contrast + 0.5;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, sat);
	vec2 v = UV - 0.5;
	c *= 1.0 - vignette * smoothstep(0.3, 0.85, length(v * vec2(1.0, 1.3)));
	COLOR = vec4(clamp(c, 0.0, 1.0), base.a);
}
"""

## feixe de luz entrando pela janela (somado à cena)
const BEAM_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float strength = 0.22;
void fragment() {
	float e = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	float f = mix(1.0, 0.1, UV.y);
	float n = 0.85 + 0.15 * sin(TIME * 0.6 + UV.x * 7.0);
	ALBEDO = col.rgb * strength * e * f * n;
}
"""

## voxels com textura: a cor do vértice guarda o número da textura no alfa (ver tex())
const VOXEL_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : filter_nearest;
uniform float period = 2.0;
uniform int tsize = 64;
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < 0.99) {
		int s = int(round(COLOR.a * 32.0)) - 1;
		vec3 n = abs(wnor);
		vec2 uv = n.y > 0.5 ? wpos.xz : (n.x > 0.5 ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y));
		ivec2 px = clamp(ivec2(floor(fract(uv / period) * float(tsize))), ivec2(0), ivec2(tsize - 1));
		ivec2 cell = ivec2(s % 4, s / 4);
		vec3 t = texelFetch(atlas, cell * tsize + px, 0).rgb;
		c *= pow(t, vec3(2.2));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""
const TEX := {"madeira": 0, "reboco": 1, "papel": 2, "lambri": 3, "marmore": 4, "carpete": 5, "metal": 6, "asfalto": 7,
	"pedra": 8, "tijolo": 9, "concreto": 10, "cerca": 11, "bueiro": 12, "agua": 13, "ferrugem": 14, "rocha_aether": 15}

signal advanced
signal chosen(index: int)
enum Encounter { WON, LOST, CANCELLED }
signal combat_won
signal combat_lost
signal combat_result(outcome: Encounter)


# ---------- estado ----------
var svc: SubViewportContainer
var sv: SubViewport
var world_root: Node3D
var level_root: Node3D
var env: Environment
var sun: DirectionalLight3D
var cam: Camera3D
var lamp: OmniLight3D
var glow: OmniLight3D
var marker: MeshInstance3D
var chapter: ChapterBase

var mundo := W.new()
var tiles := {}
var water_tiles := {}
var nowalk := {}
var cfg := {}
var interacts := []
var triggers := []
var actors := []
var followers := []
var wanderers := []
var enemies := []
var allies := []
var doors := {}
var trail := []
var level_id := ""
var level_gen := 0

var player: Actor
var busy := 0
var in_title := true
var in_combat := false
var hp := 65.0
var max_hp := 65.0
var energy := 5
var buff_t := 0.0
var atk_cd := 0.0
var lanterna: SpotLight3D
var lanterna_on := true
var escuro := false
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.ZERO
var iframe := 0.0
var downed := false
var items := {}
var objective_target = null

var yi := 0
var yaw := PI / 4
var zoom := 11.0
var zooms := [8.0, 11.0, 15.0]
var zi := 1
var can_rotate := false
var cam_t := Vector3.ZERO
var shake_t := 0.0
var shake_amp := 0.0
var clock := 0.0
var title_rocks := []
var post_mat: ShaderMaterial
var tex_mat: ShaderMaterial
var atlas_tex: ImageTexture
var flickers := []
var critters := []
var barkers := []
var barks := []
var sprite_lib := {}
var layer_lib := {}
var shadow_tex: ImageTexture

# interface
var ui: GameHUD
var dialog_open := false
var typing := false
var choosing := 0
var auto_test := false
var test_step := ""
var test_tick := 0
var test_file: FileAccess
var test_shots := false
var combat_t := 0.0


# ================= montagem =================
func _ready() -> void:
	randomize()
	svc = SubViewportContainer.new()
	svc.stretch = true
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_mat = ShaderMaterial.new()
	var psh := Shader.new()
	psh.code = POST_SHADER
	post_mat.shader = psh
	svc.material = post_mat
	add_child(svc)
	sv = SubViewport.new()
	sv.own_world_3d = true
	svc.add_child(sv)
	world_root = Node3D.new()
	sv.add_child(world_root)

	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = env
	world_root.add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_bias = 0.6
	sun.shadow_normal_bias = 2.0
	world_root.add_child(sun)
	sun.basis = Basis.looking_at(-Vector3(-0.3, 0.85, 0.45).normalized(), Vector3.UP)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 240.0
	world_root.add_child(cam)
	cam.current = true

	lamp = OmniLight3D.new()
	lamp.omni_range = 9.0
	lamp.visible = false
	world_root.add_child(lamp)
	# lanterna do Tatsuya: cone de luz na direção em que ele olha (F liga/desliga)
	lanterna = SpotLight3D.new()
	lanterna.spot_range = 13.0
	lanterna.spot_angle = 24.0
	lanterna.spot_attenuation = 0.8
	lanterna.light_color = Color(1, .95, .82)
	lanterna.light_energy = 9.0
	lanterna.shadow_enabled = true
	lanterna.visible = false
	world_root.add_child(lanterna)
	# feixe visível: cone aditivo que sai da lanterna e some com a distância
	var feixe := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 1.9
	cone.height = 7.0
	cone.radial_segments = 24
	cone.cap_top = false
	cone.cap_bottom = false
	feixe.mesh = cone
	var fsh := Shader.new()
	fsh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 cor : source_color = vec3(1.0, 0.93, 0.75);
uniform float forca = 0.22;
void fragment() {
	float ao_longo = pow(1.0 - UV.y, 1.6);
	float borda = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = cor * forca * ao_longo * borda;
}
"""
	var fmat := ShaderMaterial.new()
	fmat.shader = fsh
	feixe.material_override = fmat
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feixe.rotation = Vector3(PI / 2, 0, 0)
	feixe.position = Vector3(0, 0, -3.5)
	lanterna.add_child(feixe)
	glow = OmniLight3D.new()
	glow.omni_range = 4.0
	glow.light_color = Color(.85, .95, 1)
	glow.light_energy = 2.0
	glow.visible = false
	world_root.add_child(glow)

	marker = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 0.28, 0.28)
	marker.mesh = bm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1, .84, .3)
	mm.no_depth_test = true
	marker.material_override = mm
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	world_root.add_child(marker)

	level_root = Node3D.new()
	world_root.add_child(level_root)

	ui = GameHUD.new()
	add_child(ui)
	Game.attach(self)
	chapter = Chapter01.new()
	add_child(chapter)
	add_child(rpg)
	rpg.setup(self)
	get_viewport().size_changed.connect(on_resize)
	on_resize()
	auto_test = OS.get_cmdline_user_args().has("--auto")
	test_shots = OS.get_cmdline_user_args().has("--fotos")
	if OS.get_cmdline_user_args().has("--rpg-test"):
		rpg.test_mode = true
		var suite = load("res://rpg/integration_test.gd").new()
		add_child(suite)
		suite.run(self)
		return
	if OS.get_cmdline_user_args().has("--arena"):
		rpg.start_arena()
		return
	if auto_test:
		rpg.test_mode = true
		Engine.time_scale = 8.0
		run_tests()
	else:
		show_title()


## Ajusta a resolução interna e a largura do diálogo à janela.
func on_resize() -> void:
	var h := get_viewport().get_visible_rect().size.y
	svc.stretch_shrink = maxi(2, roundi(h / PIXEL_H))
	if is_instance_valid(ui.dlg_text):
		ui.dlg_text.custom_minimum_size.x = clampf(get_viewport().get_visible_rect().size.x - 60, 0, 760)


# ================= interface =================
# ================= tela de título =================
## Monta o cenário do menu inicial e indica se há checkpoint.
func show_title() -> void:
	in_title = true
	busy = 0
	dialog_open = false
	ui.dlg_box.visible = false
	new_level({"bg": Color(.02, .02, .05), "amb": Color(.4, .4, .6), "amb_e": 0.3, "sun_e": 0.4, "zooms": [12.0], "rotate": false})
	var red: ArrayMesh = W.mesh(W.rock(Color(.75, .08, .1), Color(.45, .03, .06), 3), 0.22, Vector3.ZERO, 0.15)
	var black: ArrayMesh = W.mesh(W.rock(Color(.08, .07, .1), Color(.18, .1, .25), 9), 0.22, Vector3.ZERO, 0.15)
	title_rocks.clear()
	var i := 0
	for mesh in [red, black]:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = voxel_material()
		level_root.add_child(mi)
		mi.position = Vector3(-2.2 if i == 0 else 2.2, 0.5, 0)
		title_rocks.append(mi)
		i += 1
	add_light(Vector3(-2.2, 1.5, 2.5), Color(1, .2, .2), 2.5, 7.0)
	add_light(Vector3(2.2, 1.5, 2.5), Color(.5, .3, 1), 2.0, 7.0)
	cam_t = Vector3(0, 0.5, 0)
	var has_save := FileAccess.file_exists(SAVE)
	ui.title_menu.text = "[Enter] Novo jogo" + ("     [C] Continuar" if has_save else "") + "\n[F6] Arena de sistemas RPG     [Esc] Sair"
	ui.title_box.visible = true
	ui.obj_box.visible = false
	ui.hud_box.visible = false
	update_help()
	await fade_in(0.8)


## Reinicia a ficha e o capítulo antes do prólogo.
func start_new() -> void:
	inventarios_npc.clear()
	dados_npc_salvos.clear()
	rpg.reset()
	Flags.reset_chapter(chapter.chapter_id)
	in_title = false
	ui.title_box.visible = false
	items = {}
	hp = max_hp
	energy = 5
	begin()
	await fade_out(0.6)
	for k in level_root.get_children():
		k.queue_free()
	title_rocks.clear()
	for p in Chapter01.PROLOGUE:
		await say("", p, Color(.85, .88, 1))
	await goto("sonho")


## Restaura o checkpoint e reinicia a entrada no cenário salvo.
func continue_game() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK:
		return
	in_title = false
	ui.title_box.visible = false
	items = c.get_value("jogo", "itens", {})
	rpg.load_save(c)
	inventarios_npc.clear()
	dados_npc_salvos = c.get_value("rpg", "npcs", {})
	hp = max_hp
	energy = 5
	begin()
	await fade_out(0.4)
	await goto(c.get_value("jogo", "cena", "sonho"))


# ================= níveis =================
## Libera o nível anterior, cancela seu combate e configura luz, câmera e colisão.
func new_level(c: Dictionary) -> void:
	rpg.cancel_guard()
	rpg.guardar_arma()
	rpg.attack.clear()
	rpg.cancelar_contra_ataque()
	level_gen += 1
	# FIX: libera esperas de entrada e cancela a tentativa do mapa anterior.
	if choosing > 0:
		chosen.emit(-1)
	else:
		advanced.emit()
	choosing = 0
	typing = false
	dialog_open = false
	ui.dlg_box.hide()
	downed = false
	combat_result.emit(Encounter.CANCELLED)
	for k in level_root.get_children():
		k.queue_free()
	cfg = c
	mundo.iniciar(level_root, VS, FS)
	tiles = {}
	water_tiles = {}
	nowalk = {}
	interacts = []
	triggers = []
	actors = []
	followers = []
	wanderers = []
	enemies = []
	allies = []
	doors = {}
	trail = []
	flickers = []
	critters = []
	barkers = []
	for b in barks:
		if is_instance_valid(b["node"]):
			b["node"].queue_free()
	barks = []
	objective_target = null
	in_combat = false
	player = null
	env.background_color = c.get("bg", Color(.1, .1, .14))
	env.ambient_light_color = c.get("amb", Color(.72, .76, .9))
	env.ambient_light_energy = c.get("amb_e", 0.55)
	sun.light_energy = c.get("sun_e", 1.0)
	sun.light_color = c.get("sun_col", Color(1, .95, .85))
	sun.visible = sun.light_energy > 0.0
	lamp.visible = c.get("lamp", false)
	lamp.light_color = c.get("lamp_col", Color(1, .85, .6))
	lamp.light_energy = c.get("lamp_e", 1.4)
	escuro = c.get("escuro", false)
	lanterna.visible = escuro and lanterna_on
	glow.visible = false
	post_mat.set_shader_parameter("tilt", c.get("tilt", 1.0))
	post_mat.set_shader_parameter("bloom", c.get("bloom", 0.6))
	post_mat.set_shader_parameter("vignette", c.get("vignette", 0.38))
	post_mat.set_shader_parameter("sat", c.get("sat", 1.1))
	can_rotate = c.get("rotate", false)
	zooms = c.get("zooms", [8.0, 11.0, 15.0])
	zi = mini(1, zooms.size() - 1)
	zoom = zooms[zi]
	yi = 0
	yaw = PI / 4
	ui.tint_rect.color.a = 0.0
	ui.hud_box.visible = false
	ui.prompt_box.visible = false
	ui.obj_box.visible = false
	update_help()


## Carrega um checkpoint no início do cenário e inicia seu roteiro.
func goto(id: String) -> void:
	if id not in chapter.scenes:
		push_warning("Checkpoint com cenário desconhecido: " + id)
		return
	rpg.scene_reward(level_id, id)
	busy = 0
	level_id = id
	var c := ConfigFile.new()
	c.set_value("jogo", "cena", id)
	c.set_value("jogo", "itens", items)
	c.set_value("rpg", "state", rpg.rules.serialize())
	c.set_value("rpg", "npcs", salvar_inventarios_npc())
	c.set_value("jogo", "flags", Flags.snapshot(chapter.chapter_id))
	if not rpg.test_mode:
		c.save(SAVE)
	chapter.build(id)
	build_meshes()
	if player:
		cam_t = player.position + Vector3(0, 1.0, 0)
	await chapter.start(id)


## Mapa de blocos: cada bloco tem 1x1 unidade (2x2 voxels).
func carve(x0: int, z0: int, x1: int, z1: int, t := ".") -> void:
	for z in range(z0, z1):
		for x in range(x0, x1):
			tiles[Vector2i(x, z)] = t


## transforma os blocos em chão e paredes (as paredes da frente ficam baixas)
func fill_tiles() -> void:
	var floors: Dictionary = cfg.get("floors", {})
	var wall_c: Color = cfg.get("wall", Color(.5, .5, .55))
	var wall_top: Color = cfg.get("wall_top", wall_c.darkened(0.25))
	var far_h: int = cfg.get("wall_far", 7)
	var near_h: int = cfg.get("wall_near", 1)
	for key in tiles:
		var t: Vector2i = key
		var kind: String = tiles[key]
		var fc: Color = floors.get(kind, Color(.5, .5, .5))
		for dz in 2:
			for dx in 2:
				var vx := t.x * 2 + dx
				var vz := t.y * 2 + dz
				var c := fc
				if cfg.get("checker", false) and kind == "." and (t.x + t.y) % 2 == 0:
					c = fc.darkened(0.08)
				if kind == "~":
					water_tiles[t] = true
					nowalk[Vector2i(vx, vz)] = true
					mundo.solidos.pintar(Vector3i(vx, -6, vz), fc)
					mundo.solidos.pintar(Vector3i(vx, -5, vz), fc)
				else:
					for y in range(-4, 0):
						mundo.solidos.pintar(Vector3i(vx, y, vz), c if y == -1 else c.darkened(0.2))
	var walls := {}
	for key in tiles:
		var t: Vector2i = key
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var n := t + Vector2i(dx, dz)
				if not tiles.has(n):
					walls[n] = true
	for key in walls:
		var w: Vector2i = key
		var near := tiles.has(w + Vector2i(-1, 0)) or tiles.has(w + Vector2i(0, -1)) or tiles.has(w + Vector2i(-1, -1))
		var h := near_h if near else far_h
		for dz in 2:
			for dx in 2:
				for y in range(-6, h):
					var c := wall_c if y < h - 1 else wall_top
					if y == 0 and cfg.has("wall_base"):
						c = cfg["wall_base"]
					mundo.solidos.pintar(Vector3i(w.x * 2 + dx, y, w.y * 2 + dz), c)


## Preenche uma caixa da grade de voxels.
func vox_box(d: Dictionary, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	for y in range(roundi(y0 / VS), roundi(y1 / VS)):
		for z in range(roundi(z0 / VS), roundi(z1 / VS)):
			for x in range(roundi(x0 / VS), roundi(x1 / VS)):
				d[Vector3i(x, y, z)] = c


## caixa sólida (colide), em unidades do mundo
func solid(x0: float, y0: float, z0: float, x1: Variant, y1: Variant = null, z1: Variant = null, c: Variant = null) -> void:
	var a := Vector3(x0, y0, z0)
	if x1 is Color and y1 == null and z1 == null and c == null:
		mundo.solidos.pintar(Vector3i((a / VS).round()), x1)
	elif (x1 is float or x1 is int) and (y1 is float or y1 is int) and (z1 is float or z1 is int) and c is Color:
		mundo.solidos.preencher(a, Vector3(x1, y1, z1), c)
	else:
		push_error("solid() aceita um canto e cor, ou dois cantos e cor.")


## caixa decorativa (não colide)
func decor(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	mundo.decoracao.preencher(Vector3(x0, y0, z0), Vector3(x1, y1, z1), c)


## caixa translúcida (vidro, holograma)
func see_through(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	mundo.vidros.preencher(Vector3(x0, y0, z0), Vector3(x1, y1, z1), c)


## detalhe pequeno (voxels de 0,25), não colide
func detail(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	mundo.detalhes.preencher(Vector3(x0, y0, z0), Vector3(x1, y1, z1), c)


## Insere uma caixa na grade de detalhes finos.
func fine_box(d: Dictionary, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	for y in range(roundi(y0 / FS), roundi(y1 / FS)):
		for z in range(roundi(z0 / FS), roundi(z1 / FS)):
			for x in range(roundi(x0 / FS), roundi(x1 / FS)):
				d[Vector3i(x, y, z)] = c


## peça avulsa feita de voxels (some/aparece durante as cenas)
func spawn_cells(d: Dictionary, vs: float, transparent := false) -> MeshInstance3D:
	var mesh_v: ArrayMesh = W.mesh(d, vs)
	var mat := voxel_material()
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_v
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if transparent else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	level_root.add_child(mi)
	return mi


## letreiro de texto no cenário
func sign_text(pos: Vector3, text: String, col: Color, size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.modulate = col
	l.outline_modulate = Color(.1, .02, .02)
	l.font_size = size
	l.outline_size = 8
	l.pixel_size = 0.01
	l.position = pos
	level_root.add_child(l)
	return l


## Remove as células contidas no volume.
func clear_box(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	for y in range(roundi(y0 / VS), roundi(y1 / VS)):
		for z in range(roundi(z0 / VS), roundi(z1 / VS)):
			for x in range(roundi(x0 / VS), roundi(x1 / VS)):
				mundo.solidos.erase(Vector3i(x, y, z))


## porta/portão que desce quando abre
func door(id: String, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color, style := "desce") -> void:
	var d := {}
	vox_box(d, x0, y0, z0, x1, y1, z1, c)
	var painel := W.Grade.new(VS, mundo.banco)
	level_root.add_child(painel)
	for k in d:
		mundo.solidos.set_cell_item(k, W.Grade.LOGICO)
		painel.pintar(k, d[k])
	doors[id] = {"cells": d, "style": style, "open": false, "node": painel}


## Retira a colisão da porta e anima sua abertura.
func open_door(id: String) -> void:
	if not doors.has(id):
		return
	var dd: Dictionary = doors[id]
	dd["open"] = true
	for k in dd["cells"]:
		mundo.solidos.erase(k)
	if dd.has("node") and is_instance_valid(dd["node"]):
		var n: Node3D = dd["node"]
		var style: String = dd.get("style", "desce")
		if style == "some":
			n.visible = false
		elif style == "esq" or style == "dir":
			var tw2 := n.create_tween()
			tw2.tween_property(n, "position:x", -0.95 if style == "esq" else 0.95, 0.7)
		else:
			var tw := n.create_tween()
			tw.tween_property(n, "position:y", -3.5, 0.8)


## Restaura as células da porta e sua posição de repouso.
func close_door(id: String) -> void:
	if not doors.has(id):
		return
	var dd: Dictionary = doors[id]
	dd["open"] = false
	for k in dd["cells"]:
		mundo.solidos.set_cell_item(k, W.Grade.LOGICO)
	if dd.has("node") and is_instance_valid(dd["node"]):
		var n: Node3D = dd["node"]
		n.visible = true
		var tw := n.create_tween()
		tw.tween_property(n, "position", Vector3.ZERO, 0.5)


## Consulta a posição lógica da porta pelo identificador.
func is_open(id: String) -> bool:
	return doors.has(id) and doors[id].get("open", false)


## cor que pinta o voxel com uma textura do atlas (texturas/atlas.png)
func tex(nome: String, tint := Color.WHITE) -> Color:
	return Color(tint.r, tint.g, tint.b, (int(TEX.get(nome, 0)) + 1) / 32.0)


## Obtém o material compartilhado do atlas do cenário.
func get_tex_mat() -> Material:
	if atlas_tex == null:
		var atlas_resource = load("res://texturas/atlas.png") as Texture2D
		var img = atlas_resource.get_image() if atlas_resource else null
		if img == null or img.is_empty():
			return voxel_material()
		atlas_tex = ImageTexture.create_from_image(img)
	if tex_mat == null:
		tex_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = VOXEL_SHADER
		tex_mat.shader = sh
		tex_mat.set_shader_parameter("atlas", atlas_tex)
	return tex_mat


## Cria o material usado para desenhar malhas de voxels.
func voxel_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Anexa uma malha ao nível ativo.
func add_mesh(mesh: ArrayMesh, mat: Material, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level_root.add_child(mi)
	return mi


## Converte as grades do cenário em malhas para renderização.
func build_meshes() -> void:
	if not water_tiles.is_empty():
		var wc: Color = cfg.get("water", Color(.25, .4, .35))
		var wb := W.MB.new()
		var one := [1.0, 1.0, 1.0, 1.0]
		for key in water_tiles:
			var t: Vector2i = key
			var y := -0.9
			wb.quad([Vector3(t.x, y, t.y), Vector3(t.x, y, t.y + 1), Vector3(t.x + 1, y, t.y + 1), Vector3(t.x + 1, y, t.y)], Vector3.UP, wc, one)
		var wmesh: ArrayMesh = wb.mesh()
		if wmesh:
			var wm := ShaderMaterial.new()
			var sh := Shader.new()
			sh.code = WATER_SHADER
			wm.shader = sh
			get_tex_mat()
			if wc.a < 0.99 and atlas_tex:
				wm.set_shader_parameter("atlas", atlas_tex)
				wm.set_shader_parameter("use_tex", true)
			add_mesh(wmesh, wm, false)


## Cria um ponto de luz no nível e devolve seu nó.
func add_light(pos: Vector3, col: Color, energy_v: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy_v
	l.omni_range = rng
	level_root.add_child(l)
	return l


## lâmpada que pisca de vez em quando
func flicker(l: OmniLight3D, strength := 0.6) -> void:
	flickers.append({"l": l, "base": l.light_energy, "k": strength, "t": randf() * 5.0})


## poeira flutuando numa caixa (centro, tamanho)
func dust(center: Vector3, size: Vector3, col := Color(1, .95, .82, .7), n := 40) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = size * 0.5
	p.direction = Vector3(0.4, 0.3, 0.2)
	p.spread = 180.0
	p.gravity = Vector3(0, -0.015, 0)
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.1
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	qm.material = mat
	p.mesh = qm
	var g := Gradient.new()
	g.set_color(0, Color(col.r, col.g, col.b, 0.0))
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.3, col)
	g.add_point(0.7, col)
	p.color_ramp = g
	p.position = center
	level_root.add_child(p)
	return p


## feixe de luz: borda de cima (a, b) descendo até o chão deslocado por "drop"
func light_beam(a: Vector3, b: Vector3, drop: Vector3, col := Color(1, .9, .7), strength := 0.22) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [a, b, b + drop, a + drop]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BEAM_SHADER
	sm.shader = sh
	sm.set_shader_parameter("col", col)
	sm.set_shader_parameter("strength", strength)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level_root.add_child(mi)
	return mi


## bichinhos do cenário: "barata" corre e para; "rato" foge pra um buraco quando você chega perto
func critter(kind: String, area: Rect2, n := 1, hole := Vector3.ZERO) -> void:
	for i in n:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.roughness = 1.0
		if kind == "rato":
			bm.size = Vector3(0.22, 0.12, 0.42)
			mat.albedo_color = Color(.36, .34, .36)
		else:
			bm.size = Vector3(0.09, 0.04, 0.15)
			mat.albedo_color = Color(.24, .13, .07)
		bm.material = mat
		mi.mesh = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pos := Vector3(randf_range(area.position.x, area.end.x), bm.size.y * 0.5 + 0.01, randf_range(area.position.y, area.end.y))
		mi.position = pos
		level_root.add_child(mi)
		critters.append({"node": mi, "kind": kind, "area": area, "goal": pos, "t": randf() * 2.0, "hole": hole, "fled": false})


## Move os pequenos animais do cenário.
func update_critters(dt: float) -> void:
	for c in critters:
		var n: MeshInstance3D = c["node"]
		if not is_instance_valid(n) or not n.visible:
			continue
		var goal: Vector3 = c["goal"]
		var spd := 1.6
		if c["kind"] == "rato":
			spd = 3.5
			if not c["fled"] and player and is_instance_valid(player) and Vector2(player.position.x - n.position.x, player.position.z - n.position.z).length() < 2.6:
				c["fled"] = true
				goal = c["hole"]
				goal.y = n.position.y
				c["goal"] = goal
				spd = 6.0
			if c["fled"]:
				spd = 6.0
				if n.position.distance_to(goal) < 0.15:
					n.visible = false
					continue
		c["t"] -= dt
		if c["t"] <= 0.0 and not c["fled"]:
			var ar: Rect2 = c["area"]
			c["goal"] = Vector3(randf_range(ar.position.x, ar.end.x), n.position.y, randf_range(ar.position.y, ar.end.y))
			c["t"] = randf_range(0.6, 3.0)
			goal = c["goal"]
		var to := goal - n.position
		to.y = 0.0
		if to.length() > 0.05:
			var stepv := to.normalized() * minf(spd * dt, to.length())
			n.position += stepv
			n.rotation.y = atan2(to.x, to.z)


## Atualiza as luzes com cintilação.
func update_flickers(dt: float) -> void:
	for f in flickers:
		var l: OmniLight3D = f["l"]
		if not is_instance_valid(l):
			continue
		f["t"] -= dt
		var e: float = f["base"]
		if f["t"] < 0.0:
			if f["t"] < -0.35:
				f["t"] = randf_range(1.5, 6.0)
			else:
				e *= 1.0 - float(f["k"]) * (0.5 + 0.5 * sin(clock * 70.0))
		else:
			e *= 1.0 + sin(clock * 3.1 + float(f["base"])) * 0.04
		l.light_energy = e


## centro de um bloco do mapa
func at(tx: float, tz: float, y := 0.0) -> Vector3:
	return Vector3(tx + 0.5, y, tz + 0.5)


# ================= personagens =================
@export var perfis_equipamento_npc: Dictionary[String, NPCData] = {}
var inventarios_npc: Dictionary = {}
var dados_npc_salvos: Dictionary = {}

func salvar_inventarios_npc() -> Dictionary:
	var dados := dados_npc_salvos.duplicate(true)
	for id in inventarios_npc:
		dados[id] = inventarios_npc[id].serialize()
	return dados

func _iniciar_inventario_npc(a: Actor, params: Dictionary) -> void:
	var id: String = params.get("npc_id", "")
	var perfil: NPCData = perfis_equipamento_npc.get(id)
	a.classe_equipamento = perfil.classe_equipamento if perfil != null else params.get("classe_equipamento", "")
	if not id.is_empty() and inventarios_npc.has(id):
		a.equipamento_npc = inventarios_npc[id]
		return
	var eq := Equipamento.new()
	eq.personagem = id if not id.is_empty() else a.sid
	var iniciais := params
	if perfil != null:
		iniciais = {"inventario": perfil.mochila_inicial, "equipado": perfil.equipado_inicial}
	eq.restore(dados_npc_salvos.get(id, iniciais), a.classe_equipamento, false)
	a.equipamento_npc = eq
	if not id.is_empty():
		inventarios_npc[id] = eq


## Cria um ator a partir da aparência e da posição inicial.
func spawn(params: Dictionary, pos: Vector3, face_v := 0.0, eh_jogador := false) -> Actor:
	var a := Actor.new()
	a.params = params
	a.kind = "human"
	level_root.add_child(a)
	setup_sprite(a, params.get("sprite", "civil_0"))
	if not eh_jogador:
		_iniciar_inventario_npc(a, params)
	a.position = pos
	a.feet = ground_or(pos.x, pos.z, pos.y)
	a.face = face_v
	a.home = pos
	actors.append(a)
	return a

## Cria uma praga e prepara seu estado de combate.
func spawn_rat(pos: Vector3, face_v := 0.0) -> Actor:
	var a := Actor.new()
	a.kind = "rat"
	a.char_h = 1.9
	level_root.add_child(a)
	setup_sprite(a, "rato_abissal")
	a.position = pos
	a.feet = ground_or(pos.x, pos.z, pos.y)
	a.face = face_v
	a.home = pos
	a.hp = 45.0
	a.max_hp = 45.0
	rpg.init_enemy(a)
	actors.append(a)
	return a

## ---------- sprites ----------
## Usa a folha revisada quando disponível e recorre às artes individuais ou provisórias.
func load_sprites(id: String, prov := "") -> Dictionary:
	if sprite_lib.has(id):
		return sprite_lib[id]
	var base := id
	var modelo_visual := id
	var cut := id.rfind("_")
	if cut > 0:
		base = id.substr(0, cut)
	var lib := load_praga_atlas() if id == "rato_abissal" else load_figurant_atlas(id)
	# Atualização por animação: uma pasta nova pode substituir parte do atlas.
	if not lib.is_empty() and ResourceLoader.list_directory(SPRITE_DIR).has(id + "/"):
		var avulsos := load_folder(id)
		var frames: Dictionary = lib["frames"]
		for dir in avulsos.get("frames", {}):
			var poses_novas: Dictionary = avulsos["frames"][dir]
			var parados: Array = poses_novas.get("idle", [])
			if not parados.is_empty() and _quadro_nativo(parados[0]) and frames.has(dir):
				for antiga in frames[dir].keys():
					if not _quadro_nativo(frames[dir][antiga][0]):
						frames[dir].erase(antiga)
			for anim in poses_novas:
				var lista: Array = avulsos["frames"][dir][anim]
				if not lista.is_empty() and lista[0]["tex"].get_size() == Vector2(PaperDoll.CANVAS_NATIVO):
					if not frames.has(dir):
						frames[dir] = {}
					frames[dir][anim] = lista
					for q in lista:
						q["ph"] = avulsos["ph"]
	if lib.is_empty():
		for tries in [["pasta", id], ["pasta", base], ["folha", id], ["folha", base], ["folha", prov], ["folha", "civil_0"]]:
			lib = load_folder(tries[1]) if tries[0] == "pasta" else load_sheet(tries[1])
			if not lib.is_empty():
				if tries[0] == "pasta":
					modelo_visual = tries[1]
				break
	if lib.has("frames"):
		lib["modelo_visual"] = modelo_visual
		_aplicar_encaixes(id, lib["frames"])
	sprite_lib[id] = lib
	return lib


## Lê uma imagem do projeto. Usa o recurso importado (funciona no .exe exportado)
## e só cai para o PNG cru quando o arquivo ainda não foi importado.
func read_image(path: String) -> Image:
	var img: Image
	if ResourceLoader.exists(path, "Texture2D"):
		var t := load(path) as Texture2D
		if t != null:
			img = t.get_image()
	if (img == null or img.is_empty()) and FileAccess.file_exists(path):
		img = Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


## Lista os PNG de uma pasta do projeto, inclusive no jogo exportado (onde só existem os .import).
func list_pngs(path: String) -> Array:
	var names := []
	for f in ResourceLoader.list_directory(path):
		if f.to_lower().ends_with(".png") and not names.has(f):
			names.append(f)
	if names.is_empty():
		var d := DirAccess.open(path)
		if d != null:
			for f in d.get_files():
				if f.to_lower().ends_with(".png"):
					names.append(f)
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return names


## Primeira linha: poses. As oito linhas seguintes são o chicote; as últimas, a mordida.
func load_praga_atlas() -> Dictionary:
	var atlas: Texture2D = preload("res://sprites/praga/rato_abissal.png")
	var cell := 128 if atlas.get_size() == Vector2(9 * 128, 17 * 128) else 152
	var frames := {}
	var directions := ["down", "down_right", "right", "up_right", "up", "up_left", "left", "down_left"]
	for i in directions.size():
		var dset := {}
		for anim in ["idle", "tail", "atk"]:
			var row: int = 0 if anim == "idle" else i + (1 if anim == "tail" else 9)
			var columns := [i] if anim == "idle" else range(9)
			# A pose frontal está na última coluna das poses. A linha sul do chicote mostra o perfil.
			if anim == "tail" and i == 0:
				row = 0
				columns = [7]
			var list := []
			for column in columns:
				var frame := AtlasTexture.new()
				frame.atlas = atlas
				frame.region = Rect2(column * cell, row * cell, cell, cell)
				frame.filter_clip = true
				# Mantém a linha de apoio da pose durante toda a animação.
				var foot := float(frame.get_image().get_used_rect().end.y) - cell * 0.5 if cell == 128 else 26.0
				list.append({"tex": frame, "foot": foot})
			dset[anim] = list
		frames[directions[i]] = dset
	var altura := 51.0
	if cell == 128:
		var repouso: Texture2D = frames["down"]["idle"][0]["tex"]
		altura = maxf(1.0, repouso.get_image().get_used_rect().size.y)
	return {"frames": frames, "ph": altura, "directions": directions}


## Folha revisada (recorte do Codex): tira de 7 quadros de 64x115 em sprites/_figurantes_revisados/<id>.png
func load_figurant_atlas(id: String) -> Dictionary:
	var path := SPRITE_DIR + "_figurantes_revisados/" + id + ".png"
	var img := read_image(path)
	if img == null:
		return {}
	var atlas: Texture2D = ImageTexture.create_from_image(img)
	if ResourceLoader.exists(path, "Texture2D"):
		atlas = load(path) as Texture2D
	var celula := FIGURANT_FRAME_SIZE
	if img.get_size() == Vector2i(128 * FIGURANT_POSES.size(), 128):
		celula = PaperDoll.CANVAS_NATIVO
	if img.get_size() != Vector2i(celula.x * FIGURANT_POSES.size(), celula.y):
		return {}
	var frames := {}
	var ph := 0.0
	var hana := id == "fig_hana"
	for col in FIGURANT_POSES.size():
		# Hana tem só a frente e a pose lateral usada pelo jogo original.
		if hana and celula != PaperDoll.CANVAS_NATIVO and col != 0 and col != 6:
			continue
		var region := Rect2i(Vector2i(col * celula.x, 0), celula)
		var used := img.get_region(region).get_used_rect()
		if not used.has_area():
			return {}
		var dir: String = FIGURANT_POSES[col][0]
		var anim: String = "idle" if hana and celula != PaperDoll.CANVAS_NATIVO else FIGURANT_POSES[col][1]
		var tex := AtlasTexture.new()
		tex.atlas = atlas
		tex.region = Rect2(region)
		tex.filter_clip = true
		if not frames.has(dir):
			frames[dir] = {}
		if not frames[dir].has(anim):
			frames[dir][anim] = []
		frames[dir][anim].append({"tex": tex, "foot": used.end.y - celula.y / 2.0})
		if col == 0:
			ph = used.size.y
	return finish_directional_sprites(frames, ph)


## Carrega os quadros de animação organizados em uma pasta.
func load_folder(id: String) -> Dictionary:
	var path := SPRITE_DIR + id + "/"
	var names := list_pngs(path)
	if names.is_empty():
		return {}
	var frames := {}
	var ph := 0.0
	var ph_side := 0.0
	var tiras := {}
	for f in names:
		var nome: String = f.get_basename().to_lower()
		if nome.ends_with(".png"):
			if nome in names:
				continue
			nome = nome.get_basename()
		var parts := nome.split("_")
		if not DIR_NAMES.has(parts[0]):
			continue
		var dk: String = DIR_NAMES[parts[0]]
		var anim := "idle"
		if parts.size() >= 2 and not parts[1].is_valid_int():
			anim = ANIM_NAMES.get(parts[1], parts[1])
		var img := read_image(path + f)
		if img == null:
			continue
		if nome.ends_with("_sheet"):
			if dk == "side" and "esquerda" in parts:
				anim += "_left"
			var sola := -1
			if id == "tatsuya" and TirasTatsuya.ARQUIVOS.has(f):
				sola = 119 if dk == "side" else 118
			# A tira frontal do Tatsuya foi desenhada com o braço do arco à direita da imagem.
			var espelhar: bool = anim.ends_with("_left") or (id == "tatsuya" and f == "frente_golpeespada_sheet.png")
			var celulas := TirasTatsuya.recortar(img, espelhar, sola)
			if celulas.is_empty():
				push_warning("Tira vazia ou fora da grade de 128 × 128: " + path + f)
			else:
				if not tiras.has(dk):
					tiras[dk] = {}
				tiras[dk][anim] = celulas
			continue
		var avulso_tatsuya := id == "tatsuya" and img.get_size() == PaperDoll.CANVAS_NATIVO
		var used := img.get_used_rect()
		if not frames.has(dk):
			frames[dk] = {}
		if not frames[dk].has(anim):
			frames[dk][anim] = []
		var quadro := {"tex": ImageTexture.create_from_image(img), "foot": used.end.y - img.get_height() / 2.0}
		frames[dk][anim].append(quadro)
		var corpo = Corpos.para(id)
		if corpo != null and (avulso_tatsuya or not f.begins_with("lado_andar_")):
			var limpa: Image = img if avulso_tatsuya else corpo.remover_bainha(f.get_basename(), img)
			quadro["sem_bainha"] = quadro["tex"] if avulso_tatsuya else ImageTexture.create_from_image(limpa)
			if avulso_tatsuya and dk == "side" and anim in ["idle", "walk"]:
				quadro["porte_ombro"] = quadro["tex"]
				quadro["guarda_alta"] = quadro["tex"]
			elif dk == "side" and anim in ["idle", "walk"]:
				var passo: int = frames[dk][anim].size() - 1
				frames[dk][anim][-1]["porte_ombro"] = ImageTexture.create_from_image(corpo.desenhar_braco_no_ombro(limpa, passo))
				frames[dk][anim][-1]["guarda_alta"] = ImageTexture.create_from_image(corpo.desenhar_braco_guarda_alta(limpa, passo))
		if id == "tatsuya" and not avulso_tatsuya and not f.begins_with("lado_andar_"):
			var clash_pose := make_clash_pose(f, img, used.end.y - img.get_height() / 2.0)
			for pose in clash_pose:
				if not frames[dk].has(pose):
					frames[dk][pose] = []
				frames[dk][pose].append(clash_pose[pose])
		if dk == "down" and anim == "idle" and ph == 0.0:
			ph = used.size.y
		if dk == "side" and anim == "idle" and ph_side == 0.0:
			ph_side = used.size.y
	for dir in tiras:
		if not frames.has(dir):
			frames[dir] = {}
		for acao in tiras[dir]:
			var existentes: Array = frames[dir].get(acao, [])
			if not existentes.any(_quadro_nativo):
				frames[dir][acao] = tiras[dir][acao]
	if frames.is_empty():
		return {}
	for dir in ["down", "side", "up"]:
		var idles: Array = frames.get(dir, {}).get("idle", [])
		if not idles.is_empty() and idles.any(_quadro_nativo):
			var tex_idle: Texture2D = idles.filter(_quadro_nativo)[0]["tex"]
			ph = maxf(1.0, tex_idle.get_image().get_used_rect().size.y)
			break
	if ph == 0.0:
		ph = ph_side if ph_side > 0.0 else 100.0
	# Uma direção migra quando recebe o seu idle nativo. Ações antigas dessa
	# direção cedem ao idle até receberem os próprios quadros novos.
	for dir in frames:
		var poses: Dictionary = frames[dir]
		var parados: Array = poses.get("idle", [])
		var idle_nativo: Array = parados.filter(_quadro_nativo)
		if idle_nativo.is_empty():
			continue
		for acao in poses.keys():
			var novos: Array = poses[acao].filter(_quadro_nativo)
			if novos.is_empty():
				poses.erase(acao)
			else:
				poses[acao] = novos
	_aplicar_encaixes(id, frames)
	return finish_directional_sprites(frames, ph)


## Cada entrada identifica direção e ação. Os pontos usam pixels da célula original.
func _aplicar_encaixes(id: String, frames: Dictionary) -> void:
	var caminho := SPRITE_DIR + id + "/encaixes.tres"
	var poses := {}
	if ResourceLoader.exists(caminho):
		var perfil := load(caminho) as Resource
		if perfil != null:
			poses = perfil.get_meta("poses", {})
	for dir in frames:
		for acao in frames[dir]:
			var pontos: Array = poses.get(str(dir) + "/" + str(acao), [])
			var quadros: Array = frames[dir][acao]
			for i in quadros.size():
				var q: Dictionary = quadros[i]
				if _quadro_nativo(q):
					q["acao_arte"] = acao
				if i >= pontos.size() or not pontos[i] is Dictionary:
					continue
				q["encaixes"] = pontos[i]
				if pontos[i].has("sola"):
					q["foot"] = float(pontos[i]["sola"]) - q["tex"].get_height() * 0.5
				if acao == "parry" and pontos[i].has("mao"):
					q["punho_aparar"] = pontos[i]["mao"]



func _quadro_nativo(q: Dictionary) -> bool:
	var tex: Texture2D = q["tex"]
	return tex.get_size() == Vector2(PaperDoll.CANVAS_NATIVO)


# Remove somente as partes da arma embainhada pintadas nas costas.
## Prepara a pose de confronto usada no contra-ataque.
func make_clash_pose(file: String, original: Image, foot: float) -> Dictionary:
	var mask: PackedVector2Array
	var blade_x := 0
	var slash := false
	var walking := file.begins_with("lado_andar_")
	match file:
		"lado_andar_1.png", "lado_andar_2.png", "lado_andar_3.png", "lado_andar_4.png":
			mask = PackedVector2Array([Vector2(38, 19), Vector2(45, 19), Vector2(50, 28), Vector2(50, 35), Vector2(45, 33), Vector2(38, 26)])
		"lado.png":
			mask = PackedVector2Array([Vector2(38, 18), Vector2(44, 18), Vector2(49, 28), Vector2(48, 31), Vector2(44, 30), Vector2(38, 24)])
		"lado_ataque_1.png":
			mask = PackedVector2Array([Vector2(27, 26), Vector2(34, 26), Vector2(39, 34), Vector2(39, 39), Vector2(35, 39), Vector2(27, 32)])
			blade_x = 63
		"lado_ataque_2.png":
			mask = PackedVector2Array([Vector2(24, 26), Vector2(31, 25), Vector2(35, 33), Vector2(39, 38), Vector2(33, 38), Vector2(24, 31)])
			blade_x = 68
			slash = true
		"lado_ataque_3.png":
			mask = PackedVector2Array([Vector2(31, 28), Vector2(37, 28), Vector2(43, 37), Vector2(42, 42), Vector2(38, 41), Vector2(31, 34)])
			blade_x = 69
			slash = true
		"lado_ataque_4.png":
			mask = PackedVector2Array([Vector2(30, 27), Vector2(36, 27), Vector2(42, 36), Vector2(42, 41), Vector2(38, 42), Vector2(30, 33)])
			blade_x = 65
		_:
			return {}
	var img: Image = original.duplicate()
	for y in range(18, 43):
		for x in range(24, 51):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), mask):
				img.set_pixel(x, y, Color.TRANSPARENT)
	var base := {"tex": ImageTexture.create_from_image(img), "foot": foot}
	if blade_x == 0:
		return {"stride_base" if walking else "clash_draw": base}
	return {
		"armed_shirogane": base,
		"armed_espada_longa": base.duplicate(),
		"armed_montante": {"tex": make_weapon_texture(img, blade_x, slash, true), "foot": foot},
	}


# Os passos originais conservam pernas e pés. Só a lâmina acompanha a mão.
## Compõe os quadros de caminhada com arma equipada.
func make_armed_walk(side: Dictionary) -> void:
	var steps: Array = side.get("stride_base", [])
	if steps.size() != 4:
		return
	var hands := [Vector2i(62, 52), Vector2i(63, 54), Vector2i(62, 54), Vector2i(63, 53)]
	for style in ["shirogane", "espada_longa", "montante"]:
		var strikes: Array = side.get("armed_" + style, [])
		if strikes.is_empty():
			continue
		var sword: Image = strikes[0]["tex"].get_image()
		var blade := Image.create(sword.get_width() - 60, 22, false, Image.FORMAT_RGBA8)
		for x in blade.get_width():
			for y in range(4, mini(22, 10 + floori(x * 0.32))):
				blade.set_pixel(x, y, sword.get_pixel(x + 60, y + 49))
		var sequence := []
		for i in steps.size():
			var frame: Image = steps[i]["tex"].get_image()
			frame.blend_rect(blade, Rect2i(Vector2i.ZERO, blade.get_size()), hands[i] - Vector2i(0, 4))
			sequence.append({"tex": ImageTexture.create_from_image(frame), "foot": steps[i]["foot"]})
		side["armed_walk_" + style] = sequence


## Gera a textura da arma usada na composição do personagem.
func make_weapon_texture(source: Image, blade_x: int, slash: bool, greatsword: bool) -> ImageTexture:
	var result: Image = source.duplicate()
	var base_tint := Color("#efc27e") if greatsword else Color("#b9cbce")
	var scalar := 1.36 if greatsword and not slash else 1.0
	var y_min := 0 if slash else 51
	var y_max := 73 if slash else 72
	for y in range(y_min, mini(y_max, source.get_height())):
		for x in range(blade_x, source.get_width()):
			var origin := blade_x + floori((x - blade_x) / scalar)
			var pixel := source.get_pixel(origin, y)
			var brightness := pixel.get_luminance()
			var dye := base_tint.darkened(0.9 * (1.0 - brightness)).lerp(Color.WHITE, brightness * 0.30)
			dye.a = pixel.a
			result.set_pixel(x, y, dye)
	return ImageTexture.create_from_image(result)


## Completa as animações direcionais da biblioteca de sprites.
func finish_directional_sprites(frames: Dictionary, ph: float) -> Dictionary:
	# poucos passos (figurantes): intercala a pose parada entre eles
	for dk2 in frames:
		var ds: Dictionary = frames[dk2]
		if ds.has("walk") and ds.has("idle") and ds["walk"].size() < 4 and ds["walk"][0]["tex"].get_size() != Vector2(PaperDoll.CANVAS_NATIVO):
			var seq := []
			for wf in ds["walk"]:
				seq.append(wf)
				seq.append(ds["idle"][0])
			ds["walk"] = seq
	return {"frames": frames, "ph": ph, "folha": false}


## Recorta os quadros de uma folha de sprites.
func load_sheet(id: String) -> Dictionary:
	var p := SPRITE_DIR + "_provisorio/" + id + ".png"
	var img := read_image(p)
	if img == null:
		return {}
	var tex := ImageTexture.create_from_image(img)
	var frames := {}
	var rat := id == "praga"
	var cw := 96 if rat else 64
	var ch := 64
	if img.get_size() == Vector2i(10 * 128, 128 if rat else 3 * 128):
		cw = 128
		ch = 128
	var rows := ["side"] if rat else ["down", "up", "side"]
	var anims := {"idle": [0, 1], "walk": [2, 3, 4, 5], "windup": [6], "atk": [7], "eat": [8, 9]} if rat else {"idle": [0, 1], "walk": [2, 3, 4, 5], "atk": [6, 7, 8], "sit": [9]}
	for r in rows.size():
		var dk: String = rows[r]
		frames[dk] = {}
		for anim in anims:
			var list := []
			for c in anims[anim]:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(c * cw, r * ch, cw, ch)
				var sola := float(at.get_image().get_used_rect().end.y) if ch == 128 else 60.0
				list.append({"tex": at, "foot": sola - ch / 2.0})
			frames[dk][anim] = list
	var altura := 32.0 if rat else 48.0
	if ch == 128:
		var repouso: Texture2D = frames[rows[0]]["idle"][0]["tex"]
		altura = maxf(1.0, repouso.get_image().get_used_rect().size.y)
	return {"frames": frames, "ph": altura, "folha": true}


## Obtém a textura de sombra compartilhada pelos atores.
func get_shadow_tex() -> ImageTexture:
	if shadow_tex == null:
		var img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 32:
				var dx := (x + 0.5 - 16.0) / 16.0
				var dy := (y + 0.5 - 8.0) / 8.0
				var r := dx * dx + dy * dy
				img.set_pixel(x, y, Color(0.05, 0.03, 0.08, clampf((1.0 - r) * 0.9, 0.0, 0.55)))
		shadow_tex = ImageTexture.create_from_image(img)
	return shadow_tex


## Prepara os nós visuais do ator e sua biblioteca de animação.
func setup_sprite(a: Actor, id: String) -> void:
	for k in a.get_children():
		k.queue_free()
	a.doll = null
	a.doll_sig = ""
	a.sid = id
	a.lib = load_sprites(id, str(a.params.get("prov", "")))
	var s := Sprite3D.new()
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.double_sided = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(s)
	a.spr = s
	var sh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 1.3) if a.kind == "rat" else Vector2(1.0, 0.5)
	sh.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = get_shadow_tex()
	sh.material_override = sm
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sh.rotation.x = -PI / 2
	sh.position.y = 0.03
	a.add_child(sh)
	a.shadow = sh

## Arte de uma camada do Paper Doll (`sprites/<id>/`). Não cai para outra pasta:
## se não existir, devolve vazio e a camada não aparece.
func load_layer(id: String) -> Dictionary:
	if layer_lib.has(id):
		return layer_lib[id]
	var lib := {}
	if id != "" and ResourceLoader.list_directory(SPRITE_DIR).has(id + "/"):
		lib = load_folder(id)
	layer_lib[id] = lib
	return lib


## Atualiza as camadas do ator a partir dos slots da sua própria ficha.
## Sem camadas ou gestos a compor, o ator usa diretamente a textura do corpo.
func update_paper_doll(a: Actor) -> void:
	var eq: RpgEquipamento = rpg.rules.equipamento if a == player else a.equipamento_npc
	if eq == null:
		return
	var equipado: Dictionary = eq.equipado
	var gesto_sem_equipamento := a == player and a.act_t > 0.0 and (a.act in ["atk", "cast"] or RPG.Golpes.para(a.act) != null)
	var sig := a.sid + str(equipado)
	if sig == a.doll_sig:
		if a.doll == null and not gesto_sem_equipamento:
			return
		if a.doll != null and a.doll.valido() and (not a.doll_temporario or gesto_sem_equipamento):
			return
	a.doll_sig = sig
	var visuais := {}
	var modelo: String = a.lib.get("modelo_visual", a.sid)
	for slot in equipado:
		var item: Dictionary = Equipamento.ITENS.get(equipado[slot], {})
		if Equipamento.eh_escudo(item):
			var grupo = PaperDoll.VisualEscudo
			var caminho: String = item.get("sprite_escudo", grupo.SPRITE_PADRAO)
			if not ResourceLoader.exists(caminho, "Texture2D"):
				caminho = grupo.SPRITE_PADRAO
			if ResourceLoader.exists(caminho, "Texture2D"):
				visuais["escudo"] = {
					"textura": load(caminho),
					"escala": item.get("escala_escudo", grupo.ESCALA_PADRAO),
					"quadros": equipado[slot] == "escudo_leve" and caminho == grupo.SPRITE_PADRAO,
				}
			continue
		if item.get("foco") == "varinha":
			visuais["varinha"] = preload("res://sprites/icones/varinha_arcana.png")
			continue
		if item.has("sprite_arma") and ResourceLoader.exists(str(item["sprite_arma"]), "Texture2D"):
			visuais["arma"] = {
				"unica": load(str(item["sprite_arma"])),
				"punho": item.get("pivo_arma", PaperDoll.PIVO_ARMA),
				"escala": float(item.get("escala_arma", 1.0)),
				"duas_maos": slot == "duas_maos",
				"perfil": item.get("perfil_animacao", ""),
				"id": equipado[slot],
			}
			continue
		var pasta: String = item.get("visual", "")
		if a != player and pasta.begins_with("tatsuya_"):
			pasta = modelo + "_" + pasta.trim_prefix("tatsuya_")
		var lib := load_layer(pasta)
		if not lib.is_empty():
			visuais[Equipamento.Slots.camada(slot)] = {"lib": lib, "cobre": bool(item.get("esconde_cabelo", false))}
	var cabelo := load_layer(modelo + "_cabelo")
	a.doll_temporario = visuais.is_empty() and cabelo.is_empty()
	if a.doll_temporario and not gesto_sem_equipamento:
		if a.doll != null:
			a.doll.liberar()
		a.doll = null
		return
	if a.doll == null or not a.doll.valido():
		a.doll = PaperDoll.new(a)
		a.doll.corpo_ator = Corpos.para(modelo)
	if visuais.has("varinha"):
		a.doll.equipar_varinha(visuais["varinha"])
	else:
		a.doll.desequipar_varinha()
	if not cabelo.is_empty():
		a.doll.equipar_visual("cabelo", cabelo)
	elif a.doll.tem_camada("cabelo"):
		a.doll.desequipar_visual("cabelo")
	var camadas_anteriores: Array = a.doll.camadas.keys()
	for camada in camadas_anteriores:
		if camada not in ["corpo", "cabelo"] and not visuais.has(camada):
			a.doll.desequipar_visual(camada)
	for camada in visuais:
		if camada in ["cabelo", "varinha"]:
			continue
		if visuais.has(camada) and visuais[camada].has("unica"):
			if a.doll.id_arma != visuais[camada]["id"]:
				a.doll.equipar_arma_unica(visuais[camada]["unica"], visuais[camada]["punho"], visuais[camada]["escala"], visuais[camada]["duas_maos"], visuais[camada]["perfil"], visuais[camada]["id"])
		elif camada == "escudo" and visuais.has(camada) and visuais[camada].has("textura"):
			var escudo: Dictionary = visuais[camada]
			a.doll.equipar_escudo(escudo["textura"], escudo["escala"], escudo["quadros"])
		elif visuais.has(camada):
			a.doll.equipar_visual(camada, visuais[camada]["lib"], visuais[camada]["cobre"])
		else:
			a.doll.desequipar_visual(camada)


## Textura final do quadro: o próprio sprite ou a composição do Paper Doll.
func frame_texture(a: Actor, frame: Dictionary, dir: String, anim: String, idx: int, sacada: bool) -> Texture2D:
	var tex: Texture2D = frame["tex"]
	if rpg == null or (a != player and a.equipamento_npc == null):
		return tex
		
	update_paper_doll(a)
	var eq: RpgEquipamento = rpg.rules.equipamento if a == player else a.equipamento_npc
	if eq.arma().is_empty():
		tex = frame.get("sem_bainha", tex)
	if a.doll == null:
		return tex
	if a.doll.arma_unica != null:
		tex = frame.get("sem_bainha", tex)
		if anim in ["porte", "porte_walk"] and a.doll.postura != null and a.doll.postura.braco_no_ombro():
			tex = frame.get("porte_ombro", tex)
		elif dir == "side" and sacada and not a.doll.empunhadura_dupla and a.doll.postura != null and a.doll.postura.usa_braco_erguido(anim):
			tex = frame.get("guarda_alta", tex)
	var saque: float = rpg.saque_progresso() if a == player and a.doll.arma_unica != null and not a.dead else -1.0
	return a.doll.quadro(tex, dir, anim, idx, sacada, saque, a.act != "death", frame.get("punho_aparar", Vector2.INF), frame.get("encaixes", {}), frame.get("acao_arte", anim))


## Troca a aparência de um ator existente.
func restyle(a: Actor, params: Dictionary) -> void:
	a.params = params
	setup_sprite(a, params.get("sprite", a.sid))

## Nos momentos de roteiro, a mesma arma equipada passa da bainha à mão.
func show_weapon(a: Actor, on: bool) -> void:
	if a == null:
		return
	if a != player:
		a.arma_npc_sacada = on
		return
	if on:
		rpg.sacar_em_cena()
	else:
		rpg.guardar_arma()


## animação curta (dano, esquiva, magia, morte, vitória), se a arte tiver
func set_act(a: Actor, act: String, t: float) -> void:
	a.act = act
	a.act_t = t
	a.act_len = t

## Cria o protagonista na posição e na direção indicadas.
func place_player(params: Dictionary, pos: Vector3, face_v := 0.0) -> Actor:
	player = spawn(params, pos, face_v, true)
	cam_t = player.position + Vector3(0, 1.0, 0)
	return player


## Consulta o piso e usa a altura fornecida quando não encontra chão.
func ground_or(x: float, z: float, y: float) -> float:
	var g := ground_at(x, z, y + 1.0)
	return g if g > -900.0 else y


# ================= colisão com a grade =================
## Verifica a colisão do movimento com a grade do nível.
func blocked(x: float, z: float, feet: float, r := RAD) -> bool:
	for cz in range(floori((z - r) / VS), floori((z + r) / VS) + 1):
		for cx in range(floori((x - r) / VS), floori((x + r) / VS) + 1):
			if nowalk.has(Vector2i(cx, cz)):
				return true
			var has_floor := false
			var y := floori((feet + PH) / VS)
			while y >= YMIN:
				if mundo.ocupado(Vector3i(cx, y, cz)):
					var bottom := y * VS
					var top := bottom + VS
					if top > feet + STEP + 0.001 and bottom < feet + PH:
						return true
					if top <= feet + STEP + 0.001:
						has_floor = true
						break
				y -= 1
			if not has_floor:
				return true
	return false


## Busca a altura do piso abaixo de um ponto.
func ground_at(x: float, z: float, feet: float) -> float:
	var best := -999.0
	for cz in range(floori((z - RAD) / VS), floori((z + RAD) / VS) + 1):
		for cx in range(floori((x - RAD) / VS), floori((x + RAD) / VS) + 1):
			var y := floori((feet + STEP) / VS + 0.001) - 1
			while y >= YMIN:
				if mundo.ocupado(Vector3i(cx, y, cz)):
					best = maxf(best, (y + 1) * VS)
					break
				y -= 1
	return best


## Move o ator no plano do chão, aplicando as regras de colisão.
func move_actor(a: Actor, dir: Vector2, speed: float, dt: float, collide := true) -> float:
	if dir.length() < 0.001:
		return 0.0
	var ox := a.position.x
	var oz := a.position.z
	var nx := a.position.x + dir.x * speed * dt
	var nz := a.position.z + dir.y * speed * dt
	if not collide or not blocked(nx, a.position.z, a.feet):
		a.position.x = nx
	if not collide or not blocked(a.position.x, nz, a.feet):
		a.position.z = nz
	var d := Vector2(a.position.x - ox, a.position.z - oz).length()
	a.walk += d * (2.4 if a.kind == "human" else 1.6)
	# O jogador pode se deslocar durante o golpe, mantendo a direção do corte.
	if a != player or not rpg.attack.get("arma", false) or dodge_t > 0.0:
		a.face = lerp_angle(a.face, atan2(dir.x, dir.y), minf(1.0, dt * 12.0))
	if a != player:
		var g := ground_at(a.position.x, a.position.z, a.feet)
		if g > -900.0:
			a.feet = g
	return d


# ================= diálogos e cenas =================
## Reserva o controle para uma sequência roteirizada.
func begin() -> void:
	busy += 1


## Devolve uma reserva de controle ao terminar a sequência.
func end() -> void:
	busy = maxi(0, busy - 1)


## Mostra o nome e a fala e aguarda o avanço.
func say(who: String, text: String, color := Color.WHITE) -> void:
	var generation := level_gen
	dialog_open = true
	ui.dlg_box.visible = true
	ui.dlg_name.text = who
	ui.dlg_name.visible = who != ""
	ui.dlg_text.label_settings.font_color = color
	ui.dlg_text.text = text
	ui.dlg_text.visible_characters = 0
	typing = true
	ui.prompt_box.visible = false
	if auto_test:
		tlog("   " + who + ": " + text.left(60))
		await get_tree().process_frame
		if not Game.active(generation):
			return
		dialog_open = false
		ui.dlg_box.visible = false
		return
	await advanced
	if not Game.active(generation):
		return
	dialog_open = false
	ui.dlg_box.visible = false


## Apresenta o texto na voz do narrador.
func narrate(text: String) -> void:
	await say("", text, Color(.78, .82, .95))


## Apresenta o pensamento de Tatsuya.
func think(text: String) -> void:
	await say("Tatsuya (pensando)", text, Color(.7, .9, 1))


## Aguarda uma opção e devolve seu índice ou -1 em cancelamento.
func choose(question: String, options: Array) -> int:
	var generation := level_gen
	if options.is_empty():
		push_warning("Escolha sem opções.")
		return -1
	if auto_test:
		tlog("   escolha: " + str(options[0]))
		return 0
	var t := question + "\n"
	for i in options.size():
		t += "\n[%d] %s" % [i + 1, options[i]]
	dialog_open = true
	ui.dlg_box.visible = true
	ui.dlg_name.visible = false
	ui.dlg_text.label_settings.font_color = Color(1, .92, .7)
	ui.dlg_text.text = t
	ui.dlg_text.visible_characters = -1
	typing = false
	choosing = options.size()
	var i: int = await chosen
	if not Game.active(generation):
		return -1
	choosing = 0
	dialog_open = false
	ui.dlg_box.visible = false
	return i


## Suspende a sequência pelo intervalo em segundos.
func wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


## Cobre a cena com a cor da transição.
func fade_out(t := 0.5, col := Color.BLACK) -> void:
	if not is_instance_valid(ui.fade_rect):
		return
	ui.fade_rect.color = Color(col.r, col.g, col.b, ui.fade_rect.color.a)
	var tw := ui.fade_rect.create_tween()
	tw.tween_property(ui.fade_rect, "color:a", 1.0, t)
	await tw.finished


## Revela a cena reduzindo a opacidade da cobertura.
func fade_in(t := 0.5) -> void:
	if not is_instance_valid(ui.fade_rect):
		return
	var tw := ui.fade_rect.create_tween()
	tw.tween_property(ui.fade_rect, "color:a", 0.0, t)
	await tw.finished


## Mostra o título e subtítulo de uma passagem narrativa.
func card(title: String, sub := "", hold := 2.2) -> void:
	if not is_instance_valid(ui.card_box) or not is_instance_valid(ui.card_title) or not is_instance_valid(ui.card_sub):
		return
	ui.card_title.text = title
	ui.card_sub.text = sub
	var generation := level_gen
	var tw := ui.card_box.create_tween()
	tw.tween_property(ui.card_box, "modulate:a", 1.0, 0.6)
	await tw.finished
	await wait(hold)
	if not Game.active(generation) or not is_instance_valid(ui.card_box):
		return
	var tw2 := ui.card_box.create_tween()
	tw2.tween_property(ui.card_box, "modulate:a", 0.0, 0.6)
	await tw2.finished


## Anima o filtro de cor sobre o jogo.
func tint(on: bool, col := Color(.1, .45, 1)) -> void:
	if not is_instance_valid(ui.tint_rect):
		return
	var tw := ui.tint_rect.create_tween()
	tw.tween_property(ui.tint_rect, "color", Color(col.r, col.g, col.b, 0.3 if on else 0.0), 0.5)
	await tw.finished


## anda em linha reta até o ponto (para cenas)
func walk_to(a: Actor, pos: Vector3, speed := 3.5) -> void:
	var gen := level_gen
	if not is_instance_valid(a) or speed <= 0.0:
		return
	var old_state := a.state
	a.state = "scripted"
	while is_instance_valid(a) and gen == level_gen:
		var d := Vector2(pos.x - a.position.x, pos.z - a.position.z)
		if d.length() < 0.12:
			break
		var dt := maxf(get_process_delta_time(), 0.001)
		move_actor(a, d.normalized(), minf(speed, d.length() / dt), dt, false)
		a.mv = 1.0
		await get_tree().process_frame
	if is_instance_valid(a):
		a.mv = 0.0
		a.state = old_state if old_state != "scripted" else "idle"


## Orienta o ator na direção de um ponto do mundo.
func face_to(a: Actor, pos: Vector3) -> void:
	a.face = atan2(pos.x - a.position.x, pos.z - a.position.z)


## Aplica tremor temporário à câmera.
func shake(t := 0.4, amp := 0.25) -> void:
	shake_t = t
	shake_amp = amp


## Faz um texto subir e desaparecer acima do mundo.
func float_text(pos: Vector3, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0)
	l.font_size = 42
	l.outline_size = 10
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	level_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", pos.y + 1.2, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9)
	tw.tween_callback(l.queue_free)


## Cria uma luz transitória no local do impacto.
func flash_light(pos: Vector3, col: Color, energy_v := 6.0, t := 0.5) -> void:
	var l := add_light(pos, col, energy_v, 8.0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, t)
	tw.tween_callback(l.queue_free)


## Atualiza o objetivo e o alvo do marcador.
func objective(text: String, target: Variant = null) -> void:
	ui.obj_lbl.text = "Objetivo\n" + text
	ui.obj_box.visible = text != ""
	objective_target = target


## Registra uma interação por proximidade no nível atual.
func interact_add(pos: Vector3, label: String, cb: Callable, once := true, r := 1.6) -> Dictionary:
	var e := {"pos": pos, "label": label, "cb": cb, "once": once, "r": r, "on": true}
	interacts.append(e)
	return e


## conversa com um personagem: a área de interação acompanha ele
func interact_actor(a: Actor, label: String, cb: Callable, r := 1.5) -> Dictionary:
	var e := interact_add(a.position, label, cb, false, r)
	e["actor"] = a
	return e


## Consome a quantidade solicitada se houver saldo.
func take(item: String, n := 1) -> bool:
	if count(item) < n:
		return false
	items[item] = count(item) - n
	if items[item] <= 0:
		items.erase(item)
	return true


## fala solta em balão sobre a cabeça (não para o jogo)
func bark(a: Actor, text: String, t := 3.2) -> void:
	if not is_instance_valid(a):
		return
	for b in barks:
		if b["a"] == a and is_instance_valid(b["node"]):
			b["node"].queue_free()
	var box := PanelContainer.new()
	var st := ui.window_style(0.82)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	box.add_theme_stylebox_override("panel", st)
	var l := ui.make_label(text, 15, Color(1, .96, .88))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(l)
	ui.add_child(box)
	box.modulate.a = 0.0
	barks.append({"a": a, "node": box, "t": t, "max": t})


## falas soltas que um personagem diz de vez em quando quando você passa perto
func add_barker(a: Actor, lines: Array) -> void:
	if lines.is_empty():
		return
	barkers.append({"a": a, "lines": lines, "t": randf_range(1.5, 8.0), "last": -1})


## Posiciona e remove os balões de fala dos figurantes.
func update_barks(dt: float) -> void:
	if player and is_instance_valid(player) and busy == 0 and not dialog_open and not in_combat:
		for b in barkers:
			var a: Actor = b["a"]
			if not is_instance_valid(a) or not a.visible:
				continue
			if Vector2(a.position.x - player.position.x, a.position.z - player.position.z).length() > 7.0:
				continue
			b["t"] -= dt
			if b["t"] <= 0.0:
				var lines: Array = b["lines"]
				var i := randi() % lines.size()
				if lines.size() > 1 and i == b["last"]:
					i = (i + 1) % lines.size()
				b["last"] = i
				bark(a, str(lines[i]))
				b["t"] = randf_range(9.0, 18.0)
	var keep := []
	for b in barks:
		var node: PanelContainer = b["node"]
		var a2 = b["a"]
		if not is_instance_valid(node):
			continue
		b["t"] -= dt
		if b["t"] <= 0.0 or not is_instance_valid(a2) or dialog_open:
			node.queue_free()
			continue
		var head: Vector3 = a2.position + Vector3(0, a2.char_h + 0.35, 0)
		if cam.is_position_behind(head):
			node.visible = false
		else:
			node.visible = true
			var sp := cam.unproject_position(head) * float(svc.stretch_shrink)
			node.position = sp - Vector2(node.size.x / 2.0, node.size.y)
		var age: float = b["max"] - b["t"]
		node.modulate.a = minf(1.0, minf(age * 5.0, b["t"] * 2.0))
		keep.append(b)
	barks = keep


## Registra um gatilho espacial e seu callback.
func trigger_add(rect: Rect2, cb: Callable, once := true) -> Dictionary:
	var t := {"rect": rect, "cb": cb, "once": once, "on": true}
	triggers.append(t)
	return t


## Reserva o controle enquanto executa uma interação válida.
func run_callback(cb: Callable) -> void:
	if not cb.is_valid():
		return
	var generation := level_gen
	begin()
	await cb.call()
	if Game.active(generation):
		end()


## Acrescenta o item ao inventário narrativo.
func give(item: String, n := 1) -> void:
	items[item] = int(items.get(item, 0)) + n


## Consulta a quantidade do item narrativo.
func count(item: String) -> int:
	return int(items.get(item, 0))


## Atualiza as instruções de controle do HUD.
func update_help() -> void:
	if in_title:
		ui.help_lbl.text = ""
		return
	ui.help_lbl.text = "Esc  Pausa"
	if not in_combat:
		ui.help_lbl.text += "   ·   %s  Ficha" % rpg.bindings.label_for("sheet")
	if rpg.arena:
		objective("" if in_combat else "%s  Próximo encontro" % rpg.bindings.label_for("next_wave"))
	ui.help_lbl.reset_size()


# ================= combate =================
## Registra aliados e inimigos e inicia o encontro.
func start_combat(enemy_list: Array, ally_list: Array) -> void:
	rpg.cancelar_contra_ataque()
	enemies = enemy_list
	allies = ally_list
	in_combat = true
	combat_t = 0.0
	downed = false
	player.home = player.position
	for e in enemies:
		e.state = "chase"
		e.home = e.position
	ui.hud_box.visible = true
	update_help()


## Procura o inimigo vivo mais próximo dentro do alcance.
func nearest_enemy(from: Vector3, max_d := 99.0) -> Actor:
	var best: Actor = null
	var bd := max_d
	for e in enemies:
		if e.dead:
			continue
		var d := Vector2(e.position.x - from.x, e.position.z - from.z).length()
		if d < bd:
			bd = d
			best = e
	return best


## Solicita o golpe básico do protagonista.
func player_attack() -> void:
	rpg.start_attack()


## Aplica dano, recuo e eventual morte ao inimigo.
func hurt_enemy(e: Actor, dmg: float, dir: Vector2, holy := false) -> void:
	if e.dead:
		return
	e.hp -= dmg
	e.flash = 0.18
	float_text(e.position + Vector3(0, 2.0, 0), str(roundi(dmg)), Color(.75, .95, 1) if holy else Color(1, .95, .6))
	var nx := e.position.x + dir.x * 0.7
	var nz := e.position.z + dir.y * 0.7
	if not blocked(nx, nz, e.feet, 0.5) and e.params.get("rpg", {}).get("category", "comum") != "chefe":
		e.position.x = nx
		e.position.z = nz
	if e.hp > 0:
		set_act(e, "hit", 0.25)
	if e.hp <= 0:
		set_act(e, "death", 0.9)
		e.dead = true
		rpg.on_kill(e)
		e.state = "dying"
		e.st_t = 1.2
		e.warn = 0.0
		shake(0.2, 0.12)


## Resolve o dano recebido e inicia a recuperação se os PV acabarem.
func hurt_player(dmg: float, source: Actor = null, kind: String = "fisico") -> void:
	if iframe > 0.0 or downed:
		return
	dmg = rpg.receive(dmg, source, kind)
	if dmg <= 0: return
	hp -= dmg
	rpg.rules.hp = hp
	iframe = 0.45
	player.flash = 0.25
	set_act(player, "hit", 0.35)
	shake(0.25, 0.18)
	float_text(player.position + Vector3(0, 2.4, 0), "-" + str(roundi(dmg)), Color(1, .35, .35))
	if hp <= 0:
		hp = 0
		player_down()


## Derrota inicia a recuperação e mantém os inimigos sobreviventes no encontro.
func player_down() -> void:
	if downed or not is_instance_valid(player):
		return
	var generation := level_gen
	downed = true
	combat_lost.emit()
	combat_result.emit(Encounter.LOST)
	set_act(player, "death", 3.0)
	begin()
	await narrate("Tatsuya cai de joelhos. As pragas cercam a equipe...")
	if not Game.active(generation):
		return
	await fade_out(0.5)
	if not Game.active(generation):
		return
	hp = max_hp
	rpg.rules.hp = hp
	rpg.rules.mana = rpg.rules.stats().mana
	rpg.rules.statuses.clear()
	rpg.attack.clear()
	rpg.cancel_guard()
	rpg.cancelar_contra_ataque()
	dodge_t = 0.0
	energy = 5
	buff_t = 0.0
	for e in enemies:
		if not e.dead:
			e.hp = e.max_hp
			e.position = e.home
			e.state = "chase"
			e.warn = 0.0
	player.position = player.home
	player.feet = ground_or(player.position.x, player.position.z, 0.0)
	await fade_in(0.5)
	if not Game.active(generation):
		return
	await narrate("Levanta, Tatsuya. Ainda não acabou.")
	if not Game.active(generation):
		return
	downed = false
	iframe = 1.0
	end()


## Move e ataca com um aliado durante o encontro.
func ally_ai(a: Actor, dt: float) -> void:
	var tgt := nearest_enemy(a.position)
	if tgt == null:
		a.mv = 0.0
		return
	var to := Vector2(tgt.position.x - a.position.x, tgt.position.z - a.position.z)
	a.cd -= dt
	if to.length() > 2.6:
		move_actor(a, to.normalized(), 3.8, dt)
		a.mv = 1.0
	else:
		a.mv = 0.0
		a.face = lerp_angle(a.face, atan2(to.x, to.y), minf(1.0, dt * 8.0))
		if a.cd <= 0.0:
			a.cd = 1.7
			a.swing = 1.0
			hurt_enemy(tgt, rpg.dano_aliado(tgt), to.normalized())


## Atualiza os combatentes e anuncia o resultado do encontro.
func update_combat(dt: float) -> void:
	atk_cd -= dt
	iframe -= dt
	buff_t = maxf(0.0, buff_t - dt)
	glow.visible = buff_t > 0.0
	if glow.visible:
		glow.position = player.position + Vector3(0, 1.4, 0)
	for e in enemies:
		if e.state == "dying":
			e.st_t -= dt
			e.fade = clampf(e.st_t / 1.0, 0.0, 1.0)
			if e.st_t < 0.5:
				e.lift -= dt * 1.5
			if e.st_t <= 0.0:
				e.visible = false
				e.state = "gone"
		elif not e.dead and busy == 0 and not downed:
			rpg.update_enemy(e, dt)
	if busy == 0 and not downed:
		for a in allies:
			ally_ai(a, dt)
	var alive := 0
	for e in enemies:
		if not e.dead:
			alive += 1
	if alive == 0 and in_combat and not downed:
		in_combat = false
		show_weapon(player, false)
		rpg.guardar_arma()
		glow.visible = false
		set_act(player, "victory", 2.5)
		update_help()
		combat_won.emit()
		combat_result.emit(Encounter.WON)


# ================= entrada =================
func _input(event: InputEvent) -> void:
	var code := 0
	if event is InputEventKey and event.pressed and not event.echo:
		code = rpg.bindings.event_code(event)
	if not in_title and code == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		rpg.pause_menu.show_pause()
		return

	if in_title:
		if busy > 0 or rpg.handle_input(event):
			return
		if code == KEY_ENTER or code == KEY_KP_ENTER:
			start_new()
		elif code == KEY_C and FileAccess.file_exists(SAVE):
			continue_game()
		elif code == KEY_ESCAPE:
			get_tree().quit()
		return

	if rpg.handle_counter_input(event) or rpg.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if choosing > 0:
		if code >= KEY_1 and code < KEY_1 + choosing:
			chosen.emit(code - KEY_1)
		return
	if dialog_open:
		var adv: bool = code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or rpg.bindings.is_pressed(event, "interact")
		adv = adv or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
		if adv:
			if typing:
				typing = false
				ui.dlg_text.visible_characters = -1
			else:
				advanced.emit()
		return

	if busy > 0 or player == null:
		return
	if rpg.bindings.is_pressed(event, "lantern"):
		lanterna_on = not lanterna_on
		lanterna.visible = escuro and lanterna_on
		if escuro:
			float_text(player.position + Vector3(0, 2.6, 0), "Lanterna " + ("ligada" if lanterna_on else "desligada"), Color(1, .95, .8))
		return
	# Ataque livre, inclusive fora de combate.
	if not downed and rpg.bindings.is_pressed(event, "attack"):
		if atk_cd <= 0.0:
			player_attack()
		return
	if in_combat and not downed and rpg.bindings.is_pressed(event, "dodge"):
		if dodge_cd <= 0.0 and not rpg.Rules.controlled(rpg.rules.statuses):
			var dir := input_dir()
			if dir.length() < 0.1:
				dir = Vector2(sin(player.face), cos(player.face))
			dodge_dir = dir.normalized()
			dodge_t = 0.22
			dodge_cd = (0.55 if rpg.rules.talent_active("passo") else 0.8) - float(rpg.rules.equipamento.item("calcas").get("esquiva", 0.0)) + 0.04 * rpg.rules.penalidade_armadura()
			rpg.cancel_guard()
			rpg.attack.clear()
			set_act(player, "dodge", 0.3)
			iframe = 0.22
		return
	if rpg.bindings.is_pressed(event, "interact"):
		var e = current_interact()
		if e != null:
			if e["once"]:
				e["on"] = false
			ui.prompt_box.visible = false
			run_callback(e["cb"])
		return
	if can_rotate and rpg.bindings.is_pressed(event, "camera_left"):
		yi -= 1
	elif can_rotate and rpg.bindings.is_pressed(event, "camera_right"):
		yi += 1
	elif rpg.bindings.is_pressed(event, "zoom_in"):
		zi = maxi(0, zi - 1)
	elif rpg.bindings.is_pressed(event, "zoom_out"):
		zi = mini(zooms.size() - 1, zi + 1)


## Persiste o progresso disponível antes de sair.
func salvar_ao_sair() -> void:
	if player != null and busy == 0 and not downed and not rpg.arena:
		rpg.save()


## Encerra a sessão de jogo e retorna ao título.
func show_title_from_game() -> void:
	salvar_ao_sair()
	get_tree().change_scene_to_file("res://main.tscn")


## Calcula a direção de movimento a partir dos controles ativos.
func input_dir() -> Vector2:
	var ix := float(rpg.bindings.held("right")) - float(rpg.bindings.held("left"))
	var iz := float(rpg.bindings.held("forward")) - float(rpg.bindings.held("back"))
	var sy := sin(yaw)
	var cy := cos(yaw)
	var v := Vector2(-sy * iz + cy * ix, -cy * iz - sy * ix)
	return v.normalized() if v.length() > 1.0 else v


## Encontra a interação ativa mais próxima do protagonista.
func current_interact() -> Variant:
	if player == null:
		return null
	var best = null
	var bd := 999.0
	for e in interacts:
		if not e["on"]:
			continue
		var p: Vector3 = e["pos"]
		if e.has("actor"):
			if not is_instance_valid(e["actor"]) or not e["actor"].visible:
				continue
			p = e["actor"].position
		var d := Vector2(p.x - player.position.x, p.z - player.position.z).length()
		if d < float(e["r"]) and d < bd:
			bd = d
			best = e
	return best


# ================= quadro a quadro =================
func _process(delta: float) -> void:
	rpg.tick_counter(delta)
	var dt := minf(delta, 0.05)
	if rpg.counter_window > 0.0:
		dt *= 0.16
	clock += dt
	if typing:
		ui.dlg_text.visible_characters += maxi(1, roundi(dt * 60.0))
		if ui.dlg_text.visible_characters >= ui.dlg_text.get_total_character_count():
			typing = false
			ui.dlg_text.visible_characters = -1
	yaw += (PI / 4 + yi * PI / 2 - yaw) * minf(1.0, dt * 9.0)
	zoom += (float(zooms[zi]) - zoom) * minf(1.0, dt * 10.0)

	if in_title:
		for i in title_rocks.size():
			var r: MeshInstance3D = title_rocks[i]
			if is_instance_valid(r):
				r.rotation.y += dt * (0.4 if i == 0 else -0.3)
				r.rotation.x += dt * 0.15
				r.position.y = 0.5 + sin(clock * 1.2 + i * 2.0) * 0.25
		yaw = PI / 4 + sin(clock * 0.2) * 0.3
		update_camera(dt)
		ui.place_ui(not in_title and not in_combat and not dialog_open and busy == 0)
		return

	rpg.tick(dt)
	if auto_test and Time.get_ticks_msec() - test_tick > 20000:
		tlog("!! TRAVOU em: " + test_step)
		get_tree().quit(1)
	if in_combat:
		combat_t += dt
	if auto_test and in_combat and combat_t > 2.0:
		if test_shots and not has_meta("foto_combate"):
			set_meta("foto_combate", true)
			await shot("combate")
		for e in enemies:
			if not e.dead:
				hurt_enemy(e, 999, Vector2.ZERO)
	if player and is_instance_valid(player):
		if rpg.counter_window <= 0.0 and rpg.counter_windup <= 0.0:
			update_player(dt)
		update_followers(dt)
		update_wanderers(dt)
		if in_combat or not enemies.is_empty():
			update_combat(dt)
		update_triggers()
		update_prompt()
		lamp.position = player.position + Vector3(0, 2.2, 0)
		update_lanterna()
	for a in actors:
		if is_instance_valid(a):
			animate(a, dt)
	update_critters(dt)
	update_flickers(dt)
	update_barks(dt)
	update_marker()
	update_camera(dt)
	ui.place_ui(not in_title and not in_combat and not dialog_open and busy == 0)


## Atualiza a posição e o foco da lanterna.
func update_lanterna() -> void:
	if not lanterna.visible:
		return
	var fwd := Vector3(sin(player.face), 0, cos(player.face))
	lanterna.position = player.position + Vector3(0, 1.5, 0) + fwd * 0.3
	lanterna.look_at(lanterna.position + fwd * 4.0 + Vector3(0, -1.1, 0), Vector3.UP)


## Processa movimento e ações do protagonista.
func update_player(dt: float) -> void:
	dodge_cd -= dt
	if not in_combat:
		atk_cd -= dt
	if busy == 0 and not downed and not rpg.Rules.controlled(rpg.rules.statuses):
		if dodge_t > 0.0:
			dodge_t -= dt
			move_actor(player, dodge_dir, 13.0, dt)
			player.mv = 1.0
		else:
			var dir := input_dir()
			if dir.length() > 0.15:
				var spd := 7.0 if (rpg.bindings.held("sprint") and not in_combat) else 4.3
				spd *= rpg.rules.stats().move * (0.45 if rpg.block else 1.0) * (0.7 if rpg.rules.statuses.has("lentidao") else 1.0)
				var distancia: float = move_actor(player, dir, spd, dt)
				player.mv = 1.0 if distancia > 0.0001 else 0.0
			else:
				player.mv = 0.0
	elif player.state != "scripted":
		player.mv = maxf(0.0, player.mv - dt * 6.0)
	if player.state != "scripted":
		var g := ground_at(player.position.x, player.position.z, player.feet)
		if g > -900.0:
			if g > player.feet:
				player.feet = g
			elif g < player.feet:
				player.feet = maxf(g, player.feet - dt * 9.0)
	var p2 := Vector2(player.position.x, player.position.z)
	if trail.is_empty() or p2.distance_to(trail[-1]) > 0.3:
		trail.append(p2)
		if trail.size() > 80:
			trail.pop_front()


## Move a equipe ao longo do caminho do protagonista.
func update_followers(dt: float) -> void:
	for i in followers.size():
		var f: Actor = followers[i]
		if not is_instance_valid(f) or f.state == "scripted":
			continue
		var idx := trail.size() - 1 - (i + 1) * 5
		if idx < 0:
			f.mv = maxf(0.0, f.mv - dt * 6.0)
			continue
		var tgt: Vector2 = trail[idx]
		var to := tgt - Vector2(f.position.x, f.position.z)
		if to.length() > 9.0:
			f.position = Vector3(tgt.x, player.feet, tgt.y)
			f.feet = player.feet
		elif to.length() > 0.4:
			move_actor(f, to.normalized(), minf(6.5, 2.0 + to.length() * 2.2), dt, false)
			f.mv = 1.0
		else:
			f.mv = maxf(0.0, f.mv - dt * 6.0)


## Move os figurantes dentro das suas áreas.
func update_wanderers(dt: float) -> void:
	for a in wanderers:
		if not is_instance_valid(a) or a.state == "scripted":
			continue
		a.st_t -= dt
		if a.st_t <= 0.0:
			if randf() < 0.45:
				a.goal = a.position
				a.st_t = randf_range(1.5, 4.0)
			else:
				a.goal = Vector3(randf_range(a.area.position.x, a.area.end.x), 0, randf_range(a.area.position.y, a.area.end.y))
				a.st_t = randf_range(3.0, 7.0)
		var to := Vector2(a.goal.x - a.position.x, a.goal.z - a.position.z)
		if to.length() > 0.3:
			var moved := move_actor(a, to.normalized(), 1.6, dt)
			a.mv = 1.0 if moved > 0.0 else 0.0
			if moved <= 0.0:
				a.st_t = 0.0
		else:
			a.mv = 0.0


## Dispara os gatilhos alcançados pelo jogador.
func update_triggers() -> void:
	if busy > 0:
		return
	var p := Vector2(player.position.x, player.position.z)
	for t in triggers:
		if t["on"] and Rect2(t["rect"]).has_point(p):
			if t["once"]:
				t["on"] = false
			run_callback(t["cb"])
			return


## Exibe a ação disponível por proximidade.
func update_prompt() -> void:
	if busy > 0 or dialog_open or in_combat:
		ui.prompt_box.visible = false
		return
	var e = current_interact()
	if e == null:
		ui.prompt_box.visible = false
	else:
		ui.prompt_lbl.text = "[%s] %s" % [rpg.bindings.label_for("interact"), e["label"]]
		ui.prompt_box.visible = true


## Posiciona o indicador do objetivo atual.
func update_marker() -> void:
	if objective_target == null or busy > 0:
		marker.visible = false
		return
	var p := Vector3.ZERO
	if objective_target is Vector3:
		p = objective_target
	elif objective_target is Node3D and is_instance_valid(objective_target):
		p = objective_target.position
	else:
		marker.visible = false
		return
	marker.visible = true
	marker.position = p + Vector3(0, 2.9 + sin(clock * 3.0) * 0.15, 0)
	marker.rotation = Vector3(0.6, clock * 2.0, 0.6)


## Seleciona e compõe o quadro atual do ator.
func animate(a: Actor, dt: float) -> void:
	a.flash = maxf(0.0, a.flash - dt)
	a.swing = maxf(0.0, a.swing - dt * 3.0)
	a.act_t = maxf(0.0, a.act_t - dt)
	if a.spr == null or a.lib.is_empty():
		return
	var col := Color.WHITE
	if a.flash > 0.0:
		col = Color(1, .45, .45)
	elif a.warn > 0.0:
		col = Color(1, .75 + sin(clock * 30.0) * 0.2, .5)
	col.a = a.fade
	a.spr.modulate = col
	# direção do sprite em relação à câmera
	var view_yaw: float = rpg.clash_view_angle(yaw)
	var fwd_cam := Vector2(-sin(view_yaw), -cos(view_yaw))
	var right_cam := Vector2(cos(view_yaw), -sin(view_yaw))
	var sprite_face := a.face
	var turn_progress := 0.0
	if a.state == "tail_spin":
		turn_progress = clampf(1.0 - a.st_t / PRAGA_TAIL_SPIN_TIME, 0.0, 1.0)
		sprite_face += TAU * turn_progress
	var d := Vector2(sin(sprite_face), cos(sprite_face))
	var fd := d.dot(fwd_cam)
	var rd := d.dot(right_cam)
	var dir := "side"
	var directions: Array = a.lib.get("directions", [])
	if not directions.is_empty():
		var octant := posmod(roundi(atan2(rd, -fd) / (PI / 4.0)), 8)
		dir = directions[octant]
	elif a.kind != "rat":
		if fd > 0.55:
			dir = "up"
		elif fd < -0.55:
			dir = "down"
	var fr: Dictionary = a.lib["frames"]
	var dset: Dictionary = fr.get(dir, fr.get("down", fr.get("side", {})))
	var anim := "idle"
	var warrior_motion: Vector2 = RPG.Golpes.tempos(a.act) if a.act_t > 0.0 else Vector2.ZERO
	var golpe = RPG.Golpes.para(a.act) if warrior_motion != Vector2.ZERO else null
	if a.kind == "rat":
		if not a.dead and a.state.begins_with("oni_"):
			anim = a.state.trim_prefix("oni_")
		elif a.state == "tail_spin":
			anim = "tail"
		elif a.act_t > 0.0 and a.act != "":
			anim = a.act
		elif a.dead:
			anim = "death"
		elif a.state == "windup":
			anim = "windup"
		elif a.state == "lunge":
			anim = "atk"
		elif a.state == "eat":
			anim = "eat"
		elif a.mv > 0.3:
			anim = "walk"
	elif a.act_t > 0.0 and a.act != "":
		anim = "atk" if warrior_motion != Vector2.ZERO else a.act
	elif a.pose == "sit":
		anim = "sit"
	elif a.swing > 0.0:
		anim = "atk"
	elif a.mv > 0.3:
		anim = "walk"
	# O jogador mantém a direção mesmo quando a pose é composta a partir do quadro parado.
	var parado: Array = dset.get("idle", [])
	var direcao_nativa := not parado.is_empty() and _quadro_nativo(parado[0])
	if not direcao_nativa and a != player and not dset.has(anim) and fr.has("side") and fr["side"].has(anim):
		dir = "side"
		dset = fr["side"]
	var list: Array = dset.get(anim, [])
	var clash_active := is_instance_valid(rpg.counter_target)
	var golpe_de_livro := false
	var armed_stride := false
	var arma_unica_sacada: bool = false
	var porte_ombro: bool = false
	if clash_active and a == rpg.counter_target and a.sid == "rato_abissal":
		var profile: Dictionary = fr["left"]
		var bite: float = rpg.clash_bite()
		list = [profile["atk"][2 + roundi(bite * 4.0)]]
	elif a == player:
		var arma: Dictionary = rpg.rules.arma()
		var style: String = arma["estilo"]
		var draw: float = rpg.saque_progresso()
		var unica: bool = arma.has("sprite_arma")
		var side: Dictionary = fr.get("side", dset)
		var foco_esquerda: Dictionary = rpg.rules.equipamento.item("escudo")
		if anim == "cast" and (arma.get("canalizador", false) or foco_esquerda.get("foco") == "varinha"):
			list = dset.get("idle", [])
		if arma.get("perfil_animacao") == "grimorio":
			golpe_de_livro = anim == "atk"
			if golpe_de_livro:
				list = dset.get("idle", [])
		elif unica and not a.dead:
			if anim == "weapon_draw" and a.mv > 0.3:
				anim = "walk"
			arma_unica_sacada = rpg.weapon_drawn or rpg.block or anim == "parry" or clash_active
			if rpg.block and anim == "idle":
				anim = "guard"
			if draw >= 0.0 or arma_unica_sacada:
				if dir == "side":
					var postura_da_arma = AtaquesArmas.postura(rpg.rules.equipamento.equipado.get("duas_maos", rpg.rules.equipamento.equipado.get("uma_mao", "")))
					var transporta: bool = postura_da_arma.transporta_fora_de_combate(arma.get("slot", "")) if postura_da_arma != null else arma.get("slot", "") == "duas_maos"
					porte_ombro = transporta and not in_combat and not clash_active and draw < 0.0 and anim in ["idle", "walk"]
					if clash_active:
						list = side.get("atk", side.get("idle", []))
					elif not direcao_nativa and anim in ["atk", "cast"]:
						list = side.get("idle", [])
					else:
						list = side.get(anim, side.get("idle", []))
				else:
					list = dset.get(anim, dset.get("idle", []))
				armed_stride = anim == "walk"
		elif style == "desarmado" and anim == "atk":
			list = dset.get("idle", [])
		if direcao_nativa and not clash_active and dset.has(anim):
			list = dset[anim]
		elif dir == "down" and anim == "atk" and not clash_active and unica and not golpe_de_livro and rpg.attack.get("id", "") == "basico":
			list = dset.get("golpeespada", list)
	if anim == "walk" and dir == "side" and rd < 0.0 and not clash_active:
		list = dset.get("walk_left", list)
	var procedural := false
	if list.is_empty():
		procedural = anim == "walk" or anim == "atk"
		list = dset.get("idle", [])
	if list.is_empty():
		return
	var n := list.size()
	var idx := 0
	var fase_golpe: float = -1.0
	var windup := 0.0
	var followthrough := 0.0
	if warrior_motion != Vector2.ZERO:
		var elapsed := a.act_len - a.act_t
		windup = clampf(elapsed / warrior_motion.x, 0.0, 1.0)
		followthrough = clampf((elapsed - warrior_motion.x) / warrior_motion.y, 0.0, 1.0)
	match anim:
		"walk":
			idx = int(a.walk * (1.6 if a == player else 1.2)) % n
		"atk":
			var progress := 1.0 - a.swing
			if warrior_motion != Vector2.ZERO:
				progress = golpe.progresso(windup, followthrough)
			elif a == player and a.act == "atk" and a.act_t > 0.0:
				var recuperacao: float = rpg.attack.get("rec", a.act_len * 0.60)
				var preparo: float = maxf(0.01, a.act_len - recuperacao)
				var decorrido: float = a.act_len - a.act_t
				progress = 0.5 * clampf(decorrido / preparo, 0.0, 1.0)
				progress += 0.5 * clampf((decorrido - preparo) / recuperacao, 0.0, 1.0)
			elif a == player and a.act_t <= 0.0:
				progress = 1.0
			elif not directions.is_empty() and a.state == "lunge":
				progress = 1.0 - a.st_t / RAT_LUNGE_TIME
			fase_golpe = clampf(progress, 0.0, 1.0)
			idx = clampi(int(fase_golpe * n), 0, n - 1)
		"eat":
			idx = int(clock * 6.0) % n
		"tail":
			idx = mini(n - 1, int(turn_progress * n))
		"hit", "dodge", "cast", "parry", "death", "victory":
			idx = mini(n - 1, int((1.0 - a.act_t / maxf(0.01, a.act_len)) * n))
		_:
			idx = int(clock * 1.6 + a.home.x) % n
	var fdat: Dictionary = list[idx]
	if a == player or a.equipamento_npc != null:
		update_paper_doll(a)
		if a.doll != null:
			a.doll.golpe_ativo = golpe
			a.doll.vista_combate = ("left" if rd < 0.0 else "right") if dir == "side" else dir
			a.doll.golpe_norte = anim == "atk" and dir == "up" and absf(rd) <= sin(PI / 8.0)
			a.doll.estilo_golpe = (rpg.estilo_golpe_atual() if a == player else "") if golpe == null else golpe.estilo_lateral()
			a.doll.fase_golpe = fase_golpe
			a.doll.fase_conjuracao = clampf(1.0 - a.act_t / maxf(0.01, a.act_len), 0.0, 1.0) if anim == "cast" else -1.0
			if a.doll.visual_escudo != null:
				var bloqueando: bool = (rpg.block or anim == "parry") if a == player else anim in ["guard", "parry"]
				a.doll.visual_escudo.atualizar(bloqueando and not a.dead, dt, rpg.recuo_escudo() if a == player else 0.0)
	var anim_visual: String = ("porte_walk" if anim == "walk" else "porte") if porte_ombro else anim
	var sacada: bool = (rpg.weapon_drawn or arma_unica_sacada) if a == player else (a.arma_npc_sacada or anim in ["atk", "parry", "guard"])
	a.spr.texture = frame_texture(a, fdat, dir, anim_visual, idx, sacada)
	a.spr.flip_h = dir == "side" and rd < 0.0 and (a.doll == null or not a.doll.usa_vista_combate)
	var ps: float = a.char_h / float(fdat.get("ph", a.lib["ph"]))
	a.spr.pixel_size = ps
	var sy := 1.0 / cos(PITCH)
	var bob := RPG.ComboOni.altura_salto(a.st_t) if a.state == "oni_salto" else 0.0
	var sq := 0.0
	var lunge_off := 0.0
	if armed_stride or (procedural and anim == "walk"):
		# Passada pesada com arma grande, leve e saltitante com arma pequena.
		var peso_passo: float = 1.0
		if a == player and a.doll != null:
			if a.doll.postura != null:
				peso_passo = a.doll.postura.peso_passo()
		bob = absf(sin(a.walk)) * 0.09 * peso_passo
		sq = absf(sin(a.walk)) * 0.04 * peso_passo
	elif (procedural or golpe_de_livro) and anim == "atk":
		lunge_off = sin(fase_golpe * PI) * 0.4
	elif anim == "death" and not directions.is_empty():
		sq = 0.45 * (1.0 - a.act_t / maxf(0.01, a.act_len))
	elif anim == "idle" and n == 1:
		sq = sin(clock * 2.2 + a.home.x) * 0.012
	var roll := 0.0
	var screen_side := -1.0 if rd < 0.0 else 1.0
	if golpe != null:
		# O golpe da habilidade decide avanço, giro do tronco, salto e agachamento.
		var corpo_golpe: Dictionary = golpe.movimento_corpo(windup, followthrough)
		lunge_off = corpo_golpe["avanco"]
		roll = -screen_side * corpo_golpe["giro"] * (1.0 if dir == "side" else 0.35)
		bob = corpo_golpe["salto"]
		sq = corpo_golpe["agachamento"]
	elif a == player and fase_golpe >= 0.0 and a.doll != null and AtaquesArmas.GOLPES.has(a.doll.id_arma):
		# O estilo de golpe da arma decide quanto o corpo avança, gira e agacha.
		var movimento: Dictionary = AtaquesArmas.animacao(a.doll.id_arma).movimento_corpo(fase_golpe, a.doll.estilo_golpe)
		lunge_off += movimento["avanco"]
		roll -= screen_side * movimento["giro"]
		sq += movimento["agachamento"]
	if a == player and fase_golpe >= 0.0 and a.doll != null and a.doll.arma_unica != null:
		var preparacao := smoothstep(0.0, 0.33, fase_golpe) * (1.0 - smoothstep(0.34, 0.50, fase_golpe))
		var impulso := smoothstep(0.34, 0.51, fase_golpe) * (1.0 - smoothstep(0.57, 1.0, fase_golpe))
		var peso := 1.0 if a.doll.empunhadura_dupla else 0.58
		lunge_off += (impulso * 0.23 - preparacao * 0.14) * peso
		sq += (impulso * 0.062 + preparacao * 0.018) * peso
		roll -= rd * (impulso * 0.13 - preparacao * 0.095) * peso
	# Conjuração: o corpo sobe e respira com a magia, em qualquer vista.
	if a == player and anim == "cast" and a.act_t > 0.0:
		var fase_magia: float = 1.0 - a.act_t / maxf(0.01, a.act_len)
		bob += 0.16 * sin(fase_magia * PI)
		sq -= 0.03 * sin(fase_magia * PI)
	# Postura do tamanho da arma: tronco curvado (haste/Artorias) e agachamento.
	if a == player and a.doll != null and a.doll.postura != null and not a.dead and a.doll.arma_unica != null and (rpg.weapon_drawn or rpg.block) and a.pose != "sit" and a.pose != "lie":
		roll -= screen_side * a.doll.postura.inclinacao_corpo(anim)
		sq += a.doll.postura.agachamento(anim)
	var sit_off := 0.0
	if a.pose == "sit":
		sit_off = -0.5 if not dset.get("sit", []).is_empty() else -0.2
	if a.pose == "lie":
		var down_list: Array = fr.get("down", fr.get("side", {})).get("idle", [])
		if not down_list.is_empty():
			a.spr.texture = frame_texture(a, down_list[0], "down", "idle", 0, false)
		a.spr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		a.spr.flip_h = false
		a.spr.rotation = Vector3(-PI / 2, 0, 0)
		a.spr.scale = Vector3.ONE
		a.spr.position = Vector3(0, 0.08, -a.char_h * 0.5)
		a.shadow.visible = false
		a.rotation.y = a.face
	else:
		a.spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		a.spr.rotation = Vector3(0, 0, roll)
		a.spr.scale = Vector3(1.0 + sq, sy * (1.0 - sq), 1.0)
		a.spr.position = Vector3(d.x * lunge_off, float(fdat["foot"]) * ps * sy * (1.0 - sq) + bob, d.y * lunge_off)
		a.shadow.visible = a.fade > 0.5 and a.visible
		var staging: Vector3 = rpg.clash_offset(a)
		a.spr.position += staging
		a.shadow.position = staging + Vector3(0, 0.03 - sit_off, 0)
		a.rotation.y = 0.0
	a.position.y = a.feet + a.lift + sit_off

## Posiciona a câmera em relação ao alvo e à orientação escolhida.
func update_camera(dt: float) -> void:
	if player and is_instance_valid(player) and not in_title:
		cam_t = cam_t.lerp(player.position + Vector3.UP, minf(1.0, dt * 6.0))
	var focus := cam_t.lerp(rpg.clash_focus, rpg.counter_zoom)
	var view_yaw: float = rpg.clash_view_angle(yaw)
	var pitch := lerpf(PITCH, 0.43, rpg.counter_zoom)
	var cp := cos(pitch)
	var dir := Vector3(sin(view_yaw) * cp, sin(pitch), cos(view_yaw) * cp)
	var f := -dir
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f)
	var view_size := lerpf(zoom, rpg.clash_width, rpg.counter_zoom)
	var texel := view_size / maxf(1.0, float(sv.size.y))
	var tg := r * snappedf(focus.dot(r), texel) + u * snappedf(focus.dot(u), texel) + f * focus.dot(f)
	if shake_t > 0.0:
		shake_t -= dt
		tg += (r * randf_range(-1, 1) + u * randf_range(-1, 1)) * shake_amp * maxf(shake_t, 0.0) * 4.0
	cam.size = view_size
	cam.near = lerpf(1.0, 3.9, rpg.counter_zoom)
	cam.position = tg + dir * lerpf(60.0, 6.0, rpg.counter_zoom)
	cam.look_at(tg, Vector3.UP)
	rpg.draw_clash_unsheathe()


# ================= teste automático (teste_cenas.bat) =================
## Registra uma etapa do percurso automático de cenas.
func tlog(t: String) -> void:
	test_tick = Time.get_ticks_msec()
	print(t)
	if test_file == null:
		test_file = FileAccess.open("res://log_auto.txt", FileAccess.WRITE)
	if test_file:
		test_file.store_line(t)
		test_file.flush()


## Percorre os níveis e executa suas interações registradas.
func run_tests() -> void:
	tlog("== INICIO")
	in_title = false
	ui.title_box.visible = false
	for id in ["sonho", "quarto", "recepcao", "reuniao", "rua", "esgoto"]:
		test_step = "cena " + id
		tlog("== CENA: " + id)
		await goto(id)
		if test_shots:
			await shot(id)
			if chapter.has_method("fotos_" + id):
				for v in Callable(chapter, "fotos_" + id).call():
					player.pose = ""
					player.position = v[1]
					player.feet = 0.0
					if v.size() > 2:
						player.face = v[2]
					cam_t = player.position + Vector3(0, 1.0, 0)
					await wait(0.4)
					await shot(id + "_" + str(v[0]))
		var gen := level_gen
		for _pass in 10:
			var todo := []
			for e in interacts:
				if e["on"] and not e.has("tested"):
					todo.append(e)
			if todo.is_empty():
				for e in triggers:
					if e["on"] and not e.has("tested"):
						todo.append(e)
						break
			if todo.is_empty() or gen != level_gen:
				break
			for e in todo:
				if gen != level_gen:
					break
				e["tested"] = true
				test_step = id + " / " + str(e.get("label", "gatilho"))
				tlog("-- " + test_step)
				if e.has("once") and e["once"]:
					e["on"] = false
				await run_callback(e["cb"])
				if e.has("label") and not e["once"] and gen == level_gen:
					await run_callback(e["cb"])
	tlog("== TESTE FIM")
	get_tree().quit()


## Salva uma captura do viewport para inspeção visual.
func shot(nome: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://fotos"))
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://fotos/" + nome + ".png")