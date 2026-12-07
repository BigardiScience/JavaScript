class_name RpgController extends Node
## Combate em tempo real + interface do sistema Tormenta20 adaptado.
## Usado por main.gd (m). Regras e dados em ficha.gd / classes.json.

const Rules = preload("res://rpg/ficha.gd")
const Bindings = preload("res://rpg/bindings.gd")
const PauseMenu = preload("res://rpg/pause_menu.gd")
const PARRY_WINDOW := 0.32
const PARRY_MISS_RECOVERY := 0.18
const COUNTER_MIN_PARRIES := 3
const COUNTER_CHANCE_STEP := 0.35
const COUNTER_WINDOW := 1.85
const SWORD_DRAW_TIME := 0.44
const COMBAT_DRAW_TIME := 0.24
const COUNTER_WINDUP := 0.27
## Golpes de habilidade (rpg/golpes): ritmo, arco da arma, corpo e efeitos de cada um.
const Golpes := preload("res://rpg/golpes/golpes.gd")
## Magias e caminhos arcanos de Tormenta20 (rpg/magia).
const Grimorio := preload("res://rpg/magia/grimorio.gd")
const AtaquesArmas := preload("res://rpg/ataques_armas.gd")
const ComboOni := preload("res://rpg/oni/combo.gd")
const FX_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 cor : source_color = vec3(1.0);
uniform float vida = 0.0;
uniform int forma = 0;
uniform float abertura = 0.1;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = 0.0;
	if (forma == 0) {
		float c = p.y / max(d, 0.001);
		a = smoothstep(abertura, abertura + 0.2, c) * smoothstep(0.35, 0.7, d) * (1.0 - smoothstep(0.88, 1.0, d)) * (1.0 - vida) * 1.6;
	} else if (forma == 1) {
		float r = mix(0.15, 1.0, vida);
		a = (1.0 - smoothstep(0.0, 0.1, abs(d - r))) * (1.0 - vida) * 1.4;
	} else if (forma == 2) {
		a = ((1.0 - smoothstep(0.85, 1.0, d)) * 0.5 + (1.0 - smoothstep(0.0, 0.08, abs(d - 0.92)))) * (1.0 - vida);
	} else if (forma == 4) {
		float y = p.y;
		float ponta = mix(0.64, 1.0, vida);
		float largura = mix(0.105, 0.015, clamp(y, 0.0, 1.0));
		a = step(0.05, y) * (1.0 - smoothstep(ponta - 0.12, ponta, y))
			* (1.0 - smoothstep(largura * 0.24, largura, abs(p.x))) * (1.0 - vida);
	} else if (forma == 5) {
		float crista = mix(0.25, 0.53, vida);
		a = (1.0 - smoothstep(0.01, 0.105, abs(d - crista)))
			* (1.0 - smoothstep(0.55, 1.0, abs(p.x))) * (1.0 - vida);
	} else {
		a = (1.0 - smoothstep(0.9, 1.0, d)) * 0.22 + (1.0 - smoothstep(0.0, 0.07, abs(d - vida))) * 0.9 + (1.0 - smoothstep(0.0, 0.05, abs(d - 0.97))) * 0.6;
	}
	ALBEDO = cor * a;
}
"""

var rules = Rules.new()
var m
var menu: PanelContainer
var bindings := Bindings.new()
var pause_menu := PauseMenu.new()
var menu_cols: Array = []
var sheet_columns: HBoxContainer
var gear_view: ScrollContainer
var gear_rows: VBoxContainer
var gear_switch: Button
var menu_close: Button
var menu_head: Label
var menu_notice: Label
var menu_xp: ProgressBar
var classe_sel := "guerreiro"
var pm_bar: ProgressBar
var hotbar_box: HBoxContainer
var hotbar_slots: Array = []
var aviso: Label
var aviso_t := 0.0
var attack: Dictionary = {}
## PM gastos na última ativação de cada habilidade (Ataque Especial soma +4 por PM).
var pm_gastos: Dictionary = {}
const BLOCK_IMPACT_TIME := 0.20
var block := false
var block_impact_at := -1.0
var ultimo_dano_bloqueado := false
var parry_until := -1.0
var parry_retry_at := -1.0
var counter_target: Node3D
var counter_window := 0.0
var sword_draw_time := 0.0
var weapon_drawn := false
var field_sheath_at := 0.0
var scene_draw_until := -1.0
var sword_draw_fx: Line2D
var counter_windup := 0.0
var counter_zoom := 0.0
var clash_frame: ColorRect
var clash_push := 0.0
var counter_panel: PanelContainer
var counter_prompt: Label
var counter_meter: ProgressBar
var counter_power: ProgressBar
var clash_power := 0.0
var clash_resistance := 0.0
var clash_gain := 0.0
var clash_drain := 0.0
var clash_axis := Vector3.RIGHT
var clash_focus := Vector3.ZERO
var clash_width := 6.0
var parry_streak := 0
var arena := false
var wave := 0
var test_mode := false
var fx: Array = []
var projeteis: Array = []
var aneis_oni: Array[ComboOni.Anel] = []
var fx_shader: Shader
var faisca_mesh: BoxMesh
var pm_acc := 0.0


# ================= montagem =================
## Liga o componente ao motor e prepara seus recursos.
func setup(host: GameRuntime) -> void:
	m = host
	fx_shader = Shader.new()
	fx_shader.code = FX_SHADER
	var col = m.ui.hp_bar.get_parent()
	pm_bar = barra(Color(.25, .55, 1.0), 12)
	col.add_child(pm_bar)
	hotbar_box = HBoxContainer.new()
	hotbar_box.add_theme_constant_override("separation", 6)
	m.ui.add_child(hotbar_box)
	for i in 4:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(0, 48)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", m.ui.window_style(.88))
		var l: Label = m.ui.make_label("", 13, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		p.add_child(l)
		hotbar_box.add_child(p)
		hotbar_slots.append(l)
	hotbar_box.visible = false
	aviso = m.ui.make_label("", 20, Color(1, .9, .45))
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.ui.add_child(aviso)
	bindings.load_settings()
	m.add_child(pause_menu)
	pause_menu.setup(m, self)
	montar_menu()
	montar_contra_ataque()


## Cria uma barra com as cores e dimensões indicadas.
func barra(cor: Color, alto: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(260, alto)
	b.show_percentage = false
	var f := StyleBoxFlat.new()
	f.bg_color = cor
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(.08, .08, .12)
	b.add_theme_stylebox_override("fill", f)
	b.add_theme_stylebox_override("background", bg)
	return b


## Exibe um aviso temporário na interface de RPG.
func mensagem(t: String, dur := 2.5) -> void:
	aviso.text = t
	aviso_t = dur


# ================= estado / salvamento =================
## Restaura os valores iniciais para uma nova partida.
func reset() -> void:
	rules.reset()
	arena = false
	wave = 0
	attack.clear()
	cancel_guard()
	guardar_arma()
	sync()


## Grava o estado de RPG no arquivo de checkpoint.
func save() -> void:
	if test_mode or m.in_title or m.player == null:
		return
	var c := ConfigFile.new()
	c.load("user://negridao.cfg")
	c.set_value("rpg", "state", rules.serialize())
	c.set_value("rpg", "npcs", m.salvar_inventarios_npc())
	c.save("user://negridao.cfg")


## Restaura a ficha e migra as flags do checkpoint.
func load_save(c: ConfigFile) -> void:
	rules.restore(c.get_value("rpg", "state", {}))
	if m.chapter:
		var stored: Variant = c.get_value("jogo", "flags", {})
		Flags.restore(m.chapter.chapter_id, stored if stored is Dictionary else {})
		# FIX: unifica a entrada narrativa das luvas de checkpoints antigos.
		if m.items.has("Luvas pretas") and rules.equipamento.possui("luvas_aderentes"):
			m.items.erase("Luvas pretas")
	sync()


## Concede a recompensa da cena concluída uma única vez.
func scene_reward(previous: String, next: String) -> void:
	var id := "cena:" + previous
	if arena or previous == "" or previous == next or id in rules.claimed:
		return
	rules.claimed.append(id)
	ganhar_xp(int(rules.db["xp_cena"]))


## Concede experiência e atualiza a interface.
func ganhar_xp(n: int) -> void:
	var novos: int = rules.add_xp(n)
	if novos > 0:
		mensagem("Novo nível. Abra a ficha com %s." % bindings.label_for("sheet"), 4.0)
		if m.player:
			anel(m.player.position, 2.2, Color(1, .85, .3), 0.8)
	sync()


## Sincroniza ficha, equipamento e representação do protagonista.
func sync() -> void:
	if m == null:
		return
	m.max_hp = rules.pv_max()
	m.hp = clampf(rules.hp, 0.0, m.max_hp)


# ================= quadro a quadro =================
## Avança temporizadores e efeitos do sistema de RPG.
func tick(dt: float) -> void:
	if m.player == null or m.in_title:
		hotbar_box.visible = false
		return
	aviso_t -= dt
	aviso.visible = aviso_t > 0.0
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var notice_width := minf(600, vs.x - 32)
	aviso.position = Vector2((vs.x - notice_width) / 2.0, maxf(m.ui.hud_box.size.y, m.ui.obj_box.size.y if m.ui.obj_box.visible else 0.0) + 24.0)
	aviso.size = Vector2(notice_width, 0)
	atualizar_fx(dt)
	atualizar_projeteis(dt)
	atualizar_aneis_oni(dt)
	if block and (not escudo_equipado() or Rules.controlled(rules.statuses) or m.busy > 0 or m.downed):
		cancel_guard()
	if m.busy > 0 or m.downed:
		atualizar_hud()
		return
	rules.hp = m.hp
	for k in rules.cooldowns.keys():
		rules.cooldowns[k] -= dt
		if rules.cooldowns[k] <= 0.0:
			rules.cooldowns.erase(k)
	for k in rules.buffs.keys():
		var b: Dictionary = rules.buffs[k]
		b["t"] -= dt
		if b.has("regen"):
			curar(rules.pv_max() * float(b["regen"]) * dt, false)
		if b["t"] <= 0.0:
			rules.buffs.erase(k)
	for k in rules.statuses.keys():
		rules.statuses[k] -= dt
		if rules.statuses[k] <= 0.0:
			rules.statuses.erase(k)
	var regen: float = float(rules.db["pm_regen_s"]) * (1.0 if m.in_combat else 4.0)
	rules.mana = minf(rules.pm_max(), rules.mana + regen * dt)
	if not m.in_combat and rules.hp < rules.pv_max():
		curar(rules.pv_max() * 0.02 * dt, false)
	if weapon_drawn and not block and not m.in_combat and attack.is_empty() and not is_instance_valid(counter_target):
		if m.player != null and m.player.mv > 0.3:
			field_sheath_at = maxf(field_sheath_at, m.clock + 0.65)
		if m.clock >= field_sheath_at:
			guardar_arma()
	if not attack.is_empty():
		attack["t"] -= dt
		if attack.has("pose") and attack["t"] <= float(attack["windup"]):
			weapon_drawn = true
			m.player.swing = 1.0
			m.set_act(m.player, attack["pose"], attack["pose_duration"])
			attack.erase("pose")
			field_sheath_at = m.clock + 0.9
		if attack["t"] <= 0.0 and not attack["feito"]:
			attack["feito"] = true
			if attack["id"] == "basico":
				golpe_basico()
			else:
				executar(attack["id"])
		if attack["t"] <= -float(attack["rec"]):
			attack.clear()
	atualizar_hud()


## Atualiza os valores e atalhos visíveis na interface.
func atualizar_hud() -> void:
	m.ui.hud_box.visible = counter_window <= 0.0 and counter_windup <= 0.0
	m.ui.hp_bar.max_value = rules.pv_max()
	m.ui.hp_bar.value = m.hp
	pm_bar.max_value = maxf(1.0, rules.pm_max())
	pm_bar.value = rules.mana
	var cond := []
	for k in rules.statuses:
		cond.append(k)
	for k in rules.buffs:
		cond.append(rules.habs[k]["nome"] if rules.habs.has(k) else k)
	var extra := "   Escudo %d" % roundi(rules.escudo) if rules.escudo > 0.5 else ""
	m.ui.hud_lbl.text = "PV %d/%d   PM %d/%d%s%s" % [roundi(m.hp), roundi(rules.pv_max()),
		floori(rules.mana), roundi(rules.pm_max()), extra, ("\n" + ", ".join(cond)) if not cond.is_empty() else ""]
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	hotbar_box.visible = counter_window <= 0.0 and counter_windup <= 0.0 and m.in_combat and not m.dialog_open and m.busy == 0 and not m.downed
	var width := minf(620.0, vs.x - 32.0)
	hotbar_box.size = Vector2(width, 0)
	hotbar_box.position = Vector2((vs.x - width) / 2.0, vs.y - hotbar_box.size.y - 20.0)
	for i in hotbar_slots.size():
		var id: String = rules.hotbar[i]
		var l: Label = hotbar_slots[i]
		var bind := bindings.label_for("skill_%d" % (i + 1))
		if id == "" or not rules.habs.has(id):
			l.text = "%s   —" % bind
			l.modulate = Color(.65, .65, .7)
			continue
		var h: Dictionary = rules.habs[id]
		var cd: float = rules.cooldowns.get(id, 0.0)
		var custo := int(h["custo"])
		l.text = "%s   %s\n%s" % [bind, h["nome"], ("%.1f s" % cd) if cd > 0.0 else ("%d PM" % custo)]
		l.modulate = Color(.65, .65, .7) if cd > 0.0 or rules.mana < custo else Color.WHITE


# ================= entrada =================
## Interpreta o evento de controle do RPG.
func handle_input(event: InputEvent) -> bool:
	if event.is_action_released(bindings.action_name("block")):
		if not bindings.held("block") and block:
			block = false
			field_sheath_at = maxf(field_sheath_at, m.clock + 0.5)
		return true
	if m.in_title and event is InputEventKey and event.pressed and not event.echo and bindings.event_code(event) == KEY_F6:
		start_arena()
		return true
	if m.dialog_open or m.choosing > 0 or m.busy > 0 or m.player == null or m.in_title or m.downed:
		return false
	if bindings.is_pressed(event, "sheet"):
		pause_menu.show_sheet()
		return true
	if bindings.is_pressed(event, "next_wave") and arena and not m.in_combat:
		next_wave()
		return true
	if arena and event is InputEventKey and event.pressed and not event.echo:
		match bindings.event_code(event):
			KEY_F7:
				alternar_visual("elmo", "elmo_kaiho", "")
				return true
			KEY_F8:
				var atual: String = rules.equipamento.equipado.get("duas_maos", rules.equipamento.equipado.get("uma_mao", ""))
				var ciclo: Array[String] = ["shirogane", "lamina_dragao_azul", "montante", "espada_longa"]
				var proxima: String = ciclo[(ciclo.find(atual) + 1) % ciclo.size()]
				var slot: String = Rules.Equipment.ITENS[proxima]["slot"]
				alternar_visual(slot, proxima, "")
				return true
	if bindings.is_pressed(event, "block"):
		if not attack.is_empty() or m.dodge_t > 0.0 or Rules.controlled(rules.statuses):
			return true
		if escudo_equipado():
			block = true
			sacar_em_cena()
		if pode_aparar() and m.clock >= parry_retry_at:
			var window := PARRY_WINDOW + float(rules.equipamento.item("luvas").get("parry", 0.0))
			parry_until = m.clock + window
			parry_retry_at = parry_until + PARRY_MISS_RECOVERY
			m.set_act(m.player, "parry", window)
		return true
	for i in hotbar_slots.size():
		if bindings.is_pressed(event, "skill_%d" % (i + 1)):
			usar(rules.hotbar[i])
			return true
	return false


# ================= ataques =================
func pode_aparar() -> bool:
	var arma: Dictionary = rules.equipamento.arma()
	return arma.get("perfil_animacao", "") != "grimorio" and (escudo_equipado() or not arma.is_empty())


## Consulta se o equipamento permite bloquear.
func escudo_equipado() -> bool:
	return Rules.Equipment.eh_escudo(rules.equipamento.item("escudo"))


## Calcula o recuo visual do escudo após o impacto.
func recuo_escudo() -> float:
	return 1.0 - clampf((m.clock - block_impact_at) / BLOCK_IMPACT_TIME, 0.0, 1.0)


## Encerra a postura defensiva.
func cancel_guard() -> void:
	block = false
	block_impact_at = -1.0
	parry_until = -1.0


## Encerra o saque e atualiza a postura equipada.
func guardar_arma() -> void:
	weapon_drawn = false
	field_sheath_at = 0.0
	scene_draw_until = -1.0


## Inicia a animação de saque durante o roteiro.
func sacar_em_cena() -> void:
	if weapon_drawn or rules.arma()["estilo"] == "desarmado":
		return
	weapon_drawn = true
	scene_draw_until = m.clock + SWORD_DRAW_TIME
	field_sheath_at = m.clock + 0.9


## Prepara a postura e o saque para um golpe.
func preparar_golpe(id: String, motion: Vector2, pose: String, pose_duration: float, uses_weapon: bool) -> void:
	var draw := COMBAT_DRAW_TIME if uses_weapon and not weapon_drawn else 0.0
	attack = {"id": id, "t": motion.x + draw, "rec": motion.y, "feito": false, "arma": uses_weapon}
	m.atk_cd = motion.x + motion.y + draw
	m.player.swing = 1.0
	if draw > 0.0:
		attack.merge({"pose": pose, "pose_duration": pose_duration, "windup": motion.x, "draw": draw})
		m.set_act(m.player, "weapon_draw", draw)
	else:
		if not uses_weapon:
			guardar_arma()
		else:
			field_sheath_at = m.clock + 0.9
		m.set_act(m.player, pose, pose_duration)


## Consulta a fase atual da animação de saque.
func saque_progresso() -> float:
	if sword_draw_time > 0.0:
		return 1.0 - sword_draw_time / SWORD_DRAW_TIME
	if m.clock < scene_draw_until:
		return 1.0 - (scene_draw_until - m.clock) / SWORD_DRAW_TIME
	if attack.has("pose"):
		return clampf(1.0 - (float(attack["t"]) - float(attack["windup"])) / float(attack["draw"]), 0.0, 1.0)
	return -1.0


## Calcula a direção para a qual o protagonista está voltado.
func frente() -> Vector2:
	return Vector2(sin(m.player.face), cos(m.player.face))


const TEMPOS_GOLPE_BASICO := {
	"corte": Vector2(0.12, 0.23),
	"machado": Vector2(0.21, 0.34),
	"esmagar": Vector2(0.24, 0.37),
	"estocada": Vector2(0.15, 0.24),
	"artorias": Vector2(0.17, 0.28),
	"punhalada": Vector2(0.084, 0.17),
	"ceifar": Vector2(0.18, 0.31),
	"giro": Vector2(0.16, 0.30),
}


## Obtém a animação da arma equipada na mão ativa.
func animacao_arma_atual() -> RpgAnimacaoArma:
	var id: String = rules.equipamento.equipado.get("duas_maos", rules.equipamento.equipado.get("uma_mao", ""))
	return AtaquesArmas.animacao(id)


## Inicia o ataque se a postura e os tempos de recuperação permitirem.
func start_attack(id := "basico") -> bool:
	if not attack.is_empty() or m.atk_cd > 0.0 or block or Rules.controlled(rules.statuses) or m.dodge_t > 0.0:
		return false
	cancel_guard()
	var alvo = m.nearest_enemy(m.player.position, 3.5)
	if alvo:
		m.face_to(m.player, alvo.position)
	var vel: float = (1.0 + rules.buff_soma("vel")) * rules.velocidade_arma()
	var arma: Dictionary = rules.arma()
	var animacao = animacao_arma_atual()
	var estilo: String = animacao.estilo.nome if animacao != null else ""
	var tempo: Vector2 = TEMPOS_GOLPE_BASICO.get(estilo, Vector2(0.12, 0.24))
	if arma.get("slot") == "duas_maos":
		tempo *= Vector2(1.19, 1.16)
	tempo /= vel
	preparar_golpe("basico", tempo, "atk", tempo.x + tempo.y, arma["estilo"] != "desarmado")
	return true


## Tenta ativar uma habilidade da ficha.
func usar(id: String) -> void:
	if id == "" or not rules.habs.has(id):
		return
	var h: Dictionary = rules.habs[id]
	if not rules.aprendida(id):
		mensagem("Ainda não aprendida.")
		return
	if h.get("arma", false) and rules.arma()["estilo"] == "desarmado":
		mensagem("Equipe uma arma para usar esta habilidade.")
		return
	if rules.cooldowns.has(id):
		mensagem("%s recarregando (%.1f s)" % [h["nome"], rules.cooldowns[id]], 1.2)
		return
	if rules.mana < int(h["custo"]):
		mensagem("PM insuficiente para %s (%d PM)" % [h["nome"], int(h["custo"])], 1.5)
		return
	if not attack.is_empty() or Rules.controlled(rules.statuses) or m.dodge_t > 0.0:
		return
	if h["tipo"] == "magia":
		lancar_magia(id, h)
		return
	var custo: int = custo_de(h)
	pm_gastos[id] = custo
	rules.mana -= custo
	rules.cooldowns[id] = float(h["recarga"])
	cancel_guard()
	var alvo = m.nearest_enemy(m.player.position, float(h.get("alcance", 6.0)))
	if alvo and h["tipo"] != "buff" and h["tipo"] != "cura":
		m.face_to(m.player, alvo.position)
	var fisico: bool = h.get("arma", false) or h["tipo"] in ["golpe", "investida", "giro", "passo"]
	var golpe = Golpes.para(id)
	var motion: Vector2 = golpe.tempos() if golpe != null else Vector2(0.14, 0.30)
	var pose := id if golpe != null else ("atk" if fisico else "cast")
	var pose_duration := motion.x + motion.y if golpe != null else 0.45
	preparar_golpe(id, motion, pose, pose_duration, fisico and rules.arma()["estilo"] != "desarmado")
	if golpe != null:
		golpe.efeitos_carga(self)
	if not fisico:
		anel(m.player.position, 1.2, cor_de(h), 0.35)


## Lança uma magia pelo caminho do arcanista (regras do livro: custo por círculo,
## verificação do caminho, CD = 10 + metade do nível + atributo-chave).
func lancar_magia(id: String, h: Dictionary) -> void:
	var magia = Grimorio.magia(str(h["magia"]))
	if magia == null:
		return
	var caminho = Grimorio.caminho(rules.caminho_arcano)
	var nivel: int = maxi(1, int(rules.niveis_classe.get(str(h.get("classe", "arcanista")), 1)))
	var custo: int = magia.custo(0)
	var verificacao: Dictionary = caminho.verificar(self, magia, custo)
	if verificacao["gasta_pm"]:
		rules.mana -= custo
	rules.cooldowns[id] = float(h["recarga"])
	if not verificacao["ok"]:
		mensagem(str(verificacao["motivo"]), 1.8)
		return
	cancel_guard()
	var alvo = m.nearest_enemy(m.player.position, 18.0)
	if alvo:
		m.face_to(m.player, alvo.position)
	var contexto := {"nivel": nivel, "cd": 10 + nivel / 2 + rules.mod(caminho.atributo_chave()), "aprimoramentos": 0}
	var tempo: Vector2 = magia.tempos()
	preparar_golpe(id, tempo, "cast", tempo.x + tempo.y, false)
	attack["magia"] = contexto
	magia.efeitos_carga(self)


## Teste de resistência simplificado do alvo contra a CD da magia.
func resiste(alvo: Actor, cd: int) -> bool:
	var defesa: float = float(alvo.params.get("rpg", {}).get("defesa", 10))
	return rules.rng.randi_range(1, 20) + int((defesa - 10.0) / 2.0) >= cd


## Dano de magia: não usa arma nem é reduzido pela Defesa (a magia usa resistência).
func ferir_magia(e: Actor, dano: float, elemento: String, cor: Color) -> void:
	if e == null or e.dead:
		return
	var dir := Vector2(e.position.x - m.player.position.x, e.position.z - m.player.position.z).normalized()
	m.hurt_enemy(e, maxf(1.0, round(dano)), dir * 0.5)
	faiscas(e.position + Vector3(0, 1.0, 0), cor, 10)


## Calcula um ponto à frente do protagonista.
func a_frente(dist: float, y := 1.0) -> Vector3:
	var f := frente()
	return m.player.position + Vector3(f.x * dist, y, f.y * dist)


## PM gastos numa habilidade. Com `bonus_por_pm` (Ataque Especial de Tormenta20) gasta
## 1 PM por +bonus, até o limite do nível da classe: 1 PM no 1º, 2 no 5º, 3 no 9º...
func custo_de(h: Dictionary) -> int:
	if not h.has("bonus_por_pm"):
		return int(h["custo"])
	var nivel: int = int(rules.niveis_classe.get(h.get("classe", ""), 1))
	var limite: int = mini(5, 1 + (maxi(1, nivel) - 1) / 4)
	return clampi(int(rules.mana), int(h["custo"]), limite)


## Resolve a cor do efeito de uma habilidade.
func cor_de(h: Dictionary) -> Color:
	return Color.html(str(h.get("cor", "ffffff")))


## Obtém o atributo usado pela habilidade.
func chave_de(h: Dictionary) -> String:
	if h.has("attr_cura"):
		return h["attr_cura"]
	return rules.classes_by_id[h["classe"]]["chave"]


## dano de uma habilidade (ou do golpe básico quando h vazio) contra um inimigo
func calcular_dano(h: Dictionary, e: Actor) -> Dictionary:
	var a: Dictionary = rules.arma()
	var dados := 0
	var bonus := 0
	var crit := false
	var usa_arma: bool = h.is_empty() or h.get("arma", false)
	if usa_arma:
		var r: int = rules.rng.randi_range(1, 20)
		crit = r >= int(a["critico"])
		var mult := int(a["mult_critico"]) if crit else 1
		dados += rules.rolar(a["dados"]) * mult + rules.rolar(a.get("gelo", "0d0"))
		bonus += rules.mod("for") + int(a.get("bonus", 0)) + rules.bonus_ataque() - rules.penalidade_no_dano()
	if not h.is_empty():
		var extra: int = rules.rolar(str(h.get("dados", "0d0")))
		if h.has("costas") and pelas_costas(e):
			extra = int(extra * float(h["costas"]))
		dados += extra
		if h.get("attr", false):
			bonus += rules.mod(chave_de(h))
		bonus += int(h.get("bonus_por_pm", 0)) * int(pm_gastos.get(str(h.get("id", "")), 0))
	bonus += int(rules.buff_soma("dano_bonus"))
	var st: Dictionary = e.params.get("st", {})
	if st.has("marcado"):
		dados += rules.rolar("1d8")
	if rules.buffs.has("aura_sagrada") and usa_arma:
		dados += rules.rolar("1d6")
	var total: float = float(dados + bonus) * (1.0 + rules.buff_soma("dano_pct"))
	if str(h.get("elem", "")) == "luz" and e.params.get("rpg", {}).get("nigris", false):
		total *= 2.0
	var defesa: float = float(e.params.get("rpg", {}).get("defesa", 10))
	total *= 1.0 - clampf((defesa - 10.0) * 0.02, 0.0, 0.5)
	if st.has("vulneravel"):
		total *= 1.25
	return {"dano": maxf(1.0, round(total)), "crit": crit}


## Determina se o alvo recebe o golpe pelas costas.
func pelas_costas(e: Actor) -> bool:
	var fe := Vector2(sin(e.face), cos(e.face))
	var para_jogador := Vector2(m.player.position.x - e.position.x, m.player.position.z - e.position.z).normalized()
	return fe.dot(para_jogador) < -0.3


## Resolve o golpe e aplica seu dano ao alvo.
func ferir(e: Actor, h: Dictionary, fator := 1.0) -> void:
	if e == null or e.dead:
		return
	var r := calcular_dano(h, e)
	var dano: float = maxf(1.0, round(r["dano"] * fator))
	var dir := Vector2(e.position.x - m.player.position.x, e.position.z - m.player.position.z).normalized()
	var basico := h.is_empty()
	var livro: bool = basico and rules.arma().get("foco") == "livro"
	var cor_basico := Color("#e5d5b9") if livro else Color(.8, .95, 1)
	m.hurt_enemy(e, dano, dir * (1.0 if basico else 0.6), str(h.get("elem", "")) == "gelo" or (basico and not livro))
	faiscas(e.position + Vector3(0, 1.0, 0), cor_basico if basico else cor_de(h), 16 if r["crit"] else 9)
	if r["crit"]:
		m.float_text(e.position + Vector3(0, 2.7, 0), "CRÍTICO!", Color(1, .85, .2))
		m.shake(0.15, 0.12)
	if h.has("status") and not e.dead:
		aplicar_status(e, str(h["status"]), float(h.get("st_dur", 2.0)))
	if rules.buffs.has("lamina_envenenada") and not e.dead:
		aplicar_status(e, "envenenado", 4.0)


## Registra uma condição temporária no alvo.
func aplicar_status(e: Actor, nome: String, dur: float) -> void:
	if not e.params.has("st"):
		e.params["st"] = {}
	var st: Dictionary = e.params["st"]
	if (nome == "atordoado" or nome == "congelado") and e.params.get("rpg", {}).get("category", "") == "chefe":
		dur *= 0.4
	st[nome] = maxf(float(st.get(nome, 0.0)), dur)
	if nome == "atordoado" or nome == "congelado":
		e.state = "recover"
		e.st_t = dur
		e.warn = 0.0
	m.float_text(e.position + Vector3(0, 2.4, 0), nome.capitalize(), Color(.75, .9, 1))


## Lista inimigos no raio indicado.
func inimigos_em(centro: Vector3, raio: float) -> Array:
	var r := []
	for e in m.enemies:
		if not e.dead and Vector2(e.position.x - centro.x, e.position.z - centro.z).length() <= raio + 0.5:
			r.append(e)
	return r


## Filtra os inimigos pela abertura e pelo alcance.
func inimigos_no_cone(raio: float, abertura: float) -> Array:
	var r := []
	var f := frente()
	for e in m.enemies:
		if e.dead:
			continue
		var d := Vector2(e.position.x - m.player.position.x, e.position.z - m.player.position.z)
		if d.length() <= raio + 0.6 and (d.length() < 0.8 or f.dot(d.normalized()) >= abertura):
			r.append(e)
	return r


## Seleciona o estilo do ataque em curso.
func estilo_golpe_atual() -> String:
	var id: String = attack.get("id", "")
	var golpe = Golpes.para(id)
	if golpe != null and not golpe.estilo_lateral().is_empty():
		return golpe.estilo_lateral()
	var habilidade: Dictionary = rules.habs.get(id, {})
	match habilidade.get("tipo", ""):
		"giro": return "giro"
		"investida": return "estocada"
		_: return ""


## Resolve o contato de um ataque básico.
func golpe_basico() -> void:
	var alcance: float = float(rules.arma()["alcance"])
	rastro_arma(alcance, Color(.75, .93, 1.0), estilo_golpe_atual())
	var acertou := false
	for e in inimigos_no_cone(alcance, 0.1):
		ferir(e, {})
		acertou = true
	if acertou:
		var animacao = animacao_arma_atual()
		if animacao != null and animacao.estilo.nome in ["machado", "esmagar"]:
			var massa := 1.0 if rules.arma().get("slot") == "duas_maos" else 0.73
			m.shake(0.17 * massa, 0.19 * massa)
		rules.mana = minf(rules.pm_max(), rules.mana + float(rules.db["pm_por_golpe"]))


## Executa a ação com o contexto de combate fornecido.
func executar(id: String) -> void:
	var h: Dictionary = rules.habs[id]
	if h["tipo"] == "magia":
		var magia = Grimorio.magia(str(h["magia"]))
		if magia != null:
			magia.executar(self, attack.get("magia", {"nivel": 1, "cd": 10, "aprimoramentos": 0}))
		return
	var golpe = Golpes.para(id)
	if golpe != null:
		golpe.efeitos_impacto(self)
	var cor := cor_de(h)
	var tipo: String = h["tipo"]
	var acertos := int(h.get("acertos", 1))
	match tipo:
		"golpe":
			var raio := float(h.get("raio", 2.2))
			var ab := float(h.get("angulo", 0.1))
			var estilo := estilo_golpe_atual()
			rastro_arma(raio, cor, estilo)
			var alvos := inimigos_no_cone(raio, ab)
			for i in acertos:
				for e in alvos:
					ferir(e, h)
			if acertos > 1:
				for i in range(1, acertos):
					get_tree().create_timer(0.1 * i, false).timeout.connect(rastro_arma.bind(raio, cor, estilo))
		"giro":
			var raio := float(h.get("raio", 3.0))
			rastro_arma(raio, cor, "giro")
			for i in acertos:
				for e in inimigos_em(m.player.position, raio):
					ferir(e, h)
		"investida":
			var dist := float(h.get("dist", 5.0))
			rastro_arma(dist, cor, "estocada")
			var f := frente()
			var ini := Vector2(m.player.position.x, m.player.position.z)
			for e in m.enemies:
				if e.dead:
					continue
				var p := Vector2(e.position.x, e.position.z)
				var t := clampf((p - ini).dot(f), 0.0, dist)
				if (ini + f * t).distance_to(p) < 1.5:
					ferir(e, h)
			m.dodge_dir = f
			m.dodge_t = dist / 13.0
			m.iframe = maxf(m.iframe, m.dodge_t + 0.1)
			for i in 4:
				get_tree().create_timer(0.05 * i, false).timeout.connect(rastro.bind(cor))
		"projetil":
			disparar(h, m.nearest_enemy(m.player.position, float(h.get("alcance", 10.0))))
		"area":
			var alvo = m.nearest_enemy(m.player.position, float(h.get("alcance", 9.0)))
			var ponto: Vector3 = alvo.position if alvo else m.player.position + Vector3(frente().x, 0, frente().y) * 4.0
			var raio := float(h.get("raio", 3.0))
			alerta(ponto, raio, cor, 0.35)
			get_tree().create_timer(0.35, false).timeout.connect(func():
				disco(ponto, raio, cor, 0.4)
				anel(ponto, raio, cor, 0.4)
				for e in inimigos_em(ponto, raio):
					ferir(e, h))
		"multi":
			var lista := []
			for e in m.enemies:
				if not e.dead and Vector2(e.position.x - m.player.position.x, e.position.z - m.player.position.z).length() <= float(h.get("alcance", 9.0)):
					lista.append(e)
			lista.sort_custom(func(a, b): return a.position.distance_to(m.player.position) < b.position.distance_to(m.player.position))
			lista = lista.slice(0, int(h.get("alvos", 3)))
			var fator: float = 1.0 / maxf(1.0, lista.size()) if h.get("divide", false) else 1.0
			for e in lista:
				disco(e.position, 1.4, cor, 0.5)
				anel(e.position, 1.8, cor, 0.5)
				ferir(e, h, fator)
			anel(m.player.position, 9.0, cor, 0.6)
		"buff":
			var b: Dictionary = h.duplicate()
			b["t"] = float(h.get("dur", 10.0)) * (1.0 + 0.03 * rules.mod("car"))
			rules.buffs[id] = b
			if h.has("escudo"):
				rules.escudo += float(h["escudo"]) + float(h.get("escudo_attr", 0)) * rules.mod(chave_de(h))
			if h.has("cura_pct"):
				curar(rules.pv_max() * float(h["cura_pct"]))
			anel(m.player.position, 2.0, cor, 0.6)
			faiscas(m.player.position + Vector3(0, 1.2, 0), cor, 18)
			m.float_text(m.player.position + Vector3(0, 2.7, 0), h["nome"], cor)
		"cura":
			curar(float(rules.rolar(str(h.get("dados", "1d8"))) + (rules.mod(chave_de(h)) if h.get("attr", false) else 0)))
			anel(m.player.position, 1.6, cor, 0.6)
			faiscas(m.player.position + Vector3(0, 1.2, 0), cor, 20)
		"marca":
			var alvo = m.nearest_enemy(m.player.position, float(h.get("alcance", 10.0)))
			if alvo:
				aplicar_status(alvo, "marcado", float(h.get("st_dur", 12.0)))
				anel(alvo.position, 1.3, cor, 0.6)
		"passo":
			var alvo = m.nearest_enemy(m.player.position, float(h.get("alcance", 8.0)))
			if alvo:
				faiscas(m.player.position + Vector3(0, 1.0, 0), cor, 16)
				var atras := Vector2(alvo.position.x, alvo.position.z) - Vector2(sin(alvo.face), cos(alvo.face)) * 1.3
				if not m.blocked(atras.x, atras.y, m.player.feet):
					m.player.position.x = atras.x
					m.player.position.z = atras.y
				m.face_to(m.player, alvo.position)
				faiscas(m.player.position + Vector3(0, 1.0, 0), cor, 16)
				arco(2.0, 0.2, cor)
				ferir(alvo, h)


## Desenha o rastro temporário do ataque.
func rastro(cor: Color) -> void:
	if m.player:
		faiscas(m.player.position + Vector3(0, 1.0, 0), cor, 6)


## Recupera pontos de vida de acordo com a habilidade.
func curar(v: float, mostrar := true) -> void:
	var antes: float = m.hp
	m.hp = minf(rules.pv_max(), m.hp + v)
	rules.hp = m.hp
	if mostrar and m.hp > antes:
		m.float_text(m.player.position + Vector3(0, 2.4, 0), "+%d" % roundi(m.hp - antes), Color(.5, 1, .6))


## Inicia o projétil da habilidade.
func disparar(h: Dictionary, alvo: Actor) -> void:
	var dir := frente()
	if alvo:
		dir = Vector2(alvo.position.x - m.player.position.x, alvo.position.z - m.player.position.z).normalized()
	var no := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.22
	esf.height = 0.44
	no.mesh = esf
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = cor_de(h)
	no.material_override = mat
	var luz := OmniLight3D.new()
	luz.light_color = cor_de(h)
	luz.light_energy = 1.6
	luz.omni_range = 3.0
	no.add_child(luz)
	m.level_root.add_child(no)
	no.position = m.player.position + Vector3(0, 1.2, 0) + Vector3(dir.x, 0, dir.y) * 0.6
	projeteis.append({"no": no, "dir": dir, "h": h, "resta": float(h.get("alcance", 10.0))})


## Avança os projéteis e resolve os impactos.
func atualizar_projeteis(dt: float) -> void:
	for p in projeteis.duplicate():
		var no = p["no"]
		if not is_instance_valid(no):
			projeteis.erase(p)
			continue
		var passo := 16.0 * dt
		no.position += Vector3(p["dir"].x, 0, p["dir"].y) * passo
		p["resta"] -= passo
		var acertou = null
		for e in m.enemies:
			if not e.dead and Vector2(e.position.x - no.position.x, e.position.z - no.position.z).length() < 0.9:
				acertou = e
				break
		if acertou or p["resta"] <= 0.0 or m.blocked(no.position.x, no.position.z, m.player.feet, 0.1):
			faiscas(no.position, cor_de(p["h"]), 14)
			if acertou:
				ferir(acertou, p["h"])
			no.queue_free()
			projeteis.erase(p)


## Cada anel completa seu percurso mesmo quando o Oni já prepara o próximo soco.
func atualizar_aneis_oni(dt: float) -> void:
	for i in range(aneis_oni.size() - 1, -1, -1):
		var anel = aneis_oni[i]
		if not is_instance_valid(anel):
			aneis_oni.remove_at(i)
		elif not anel.avancar(m, dt):
			anel.queue_free()
			aneis_oni.remove_at(i)


# ================= efeitos visuais =================
## Cria uma malha temporária para o efeito no chão.
func plano(centro: Vector3, raio: float, cor: Color, forma: int, dur: float, rot := 0.0, abertura := 0.1) -> void:
	if m.level_root == null:
		return
	var no := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(raio * 2.0, raio * 2.0)
	no.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = fx_shader
	mat.set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
	mat.set_shader_parameter("forma", forma)
	mat.set_shader_parameter("abertura", abertura)
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.level_root.add_child(no)
	no.position = Vector3(centro.x, centro.y + 0.12, centro.z)
	no.rotation.y = rot
	fx.append({"no": no, "mat": mat, "t": 0.0, "dur": dur})


## Desenha o arco do golpe à frente do jogador.
func arco(raio: float, abertura: float, cor: Color) -> void:
	if m.player:
		plano(m.player.position, raio, cor, 0, 0.22, m.player.face, abertura)


## O rastro descreve a ação da arma. O cone de acerto usa as regras da habilidade.
func rastro_arma(raio: float, cor: Color, forca_estilo := "") -> void:
	if not is_instance_valid(m.player):
		return
	var arma: Dictionary = rules.arma()
	var animacao = animacao_arma_atual()
	var estilo: String = forca_estilo if not forca_estilo.is_empty() else (animacao.estilo.nome if animacao != null else "")
	var pos: Vector3 = m.player.position
	var rot: float = m.player.face
	if arma.get("foco") == "livro" or estilo.is_empty():
		# Contato curto, sem a meia-lua das lâminas.
		faiscas(a_frente(raio * 0.72, 1.0), Color("#b4c8dd"), 7)
		return
	match estilo:
		"estocada", "punhalada", "artorias":
			plano(pos + Vector3.UP * 0.82, raio, cor, 4, 0.15, rot)
		"esmagar":
			var centro := a_frente(raio * 0.66, 0.04)
			plano(centro, raio * 0.72, cor, 5, 0.20)
			particulas(centro, cor, 12, {"vida": 0.22, "vel": Vector2(0.9, 2.4), "gravidade": -6.5, "espalhar": 0.18, "tamanho": 0.05})
		"machado":
			particulas(a_frente(raio * 0.64, 0.52), cor, 9, {"vida": 0.22, "vel": Vector2(0.8, 2.5), "gravidade": -4.0, "tamanho": 0.055})


## Cria um efeito circular no mundo.
func anel(c: Vector3, raio: float, cor: Color, dur := 0.4) -> void:
	plano(c, raio, cor, 1, dur)


## Cria o disco visual de uma área de efeito.
func disco(c: Vector3, raio: float, cor: Color, dur := 0.4) -> void:
	plano(c, raio, cor, 2, dur)


## Sinaliza a área do ataque antes do impacto.
func alerta(c: Vector3, raio: float, cor: Color, dur: float) -> void:
	plano(c, raio, cor, 3, dur)


## Partículas configuráveis para os efeitos dos golpes.
## opcoes: vida, vel (min, max), gravidade (y), espalhar (0..1 raio de emissão), tamanho.
func particulas(pos: Vector3, cor: Color, n: int, opcoes: Dictionary = {}) -> void:
	if m.level_root == null:
		return
	var tamanho: float = float(opcoes.get("tamanho", 0.08))
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * tamanho
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cubo.material = mat
	var p := CPUParticles3D.new()
	p.mesh = cubo
	p.amount = maxi(1, n)
	p.lifetime = float(opcoes.get("vida", 0.45))
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	var vel: Vector2 = opcoes.get("vel", Vector2(2.5, 5.0))
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = Vector3(0, float(opcoes.get("gravidade", -7.0)), 0)
	var espalhar: float = float(opcoes.get("espalhar", 0.0))
	if espalhar > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = espalhar
	var rampa := Gradient.new()
	rampa.set_color(0, cor)
	rampa.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	p.color_ramp = rampa
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	m.level_root.add_child(p)
	p.position = pos
	p.emitting = true
	fx.append({"no": p, "mat": null, "t": 0.0, "dur": p.lifetime + 0.6})


## Clarão de luz que apaga em `dur` segundos (explosões, raios).
func clarao(pos: Vector3, cor: Color, energia: float, dur: float) -> void:
	if m.level_root == null:
		return
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = 6.0 + energia
	m.level_root.add_child(luz)
	luz.position = pos
	var t := luz.create_tween()
	t.tween_property(luz, "light_energy", 0.0, dur)
	t.tween_callback(luz.queue_free)


func _material_brilho(cor: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = cor
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


func _sprite_magico(pai: Node3D, textura: Texture2D, pos: Vector3, largura: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = textura
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = largura / textura.get_width()
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(sprite)
	sprite.position = pos
	return sprite


## Alinha a arte desenhada para a direita com a direção projetada na câmera.
func _orientar_sprite_magico(sprite: Sprite3D, direcao: Vector3) -> float:
	var normal: Vector3 = m.cam.global_basis.z
	var eixo := direcao.slide(normal)
	if eixo.is_zero_approx():
		eixo = m.cam.global_basis.x * 0.1
	var x := eixo.normalized()
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.global_basis = Basis(x, normal.cross(x), normal)
	return eixo.length()


func _dissolver_sprite_magico(sprite: Sprite3D, dur: float) -> void:
	var t := sprite.create_tween()
	t.tween_property(sprite, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(sprite.queue_free)


## Efeito de curta duração em relação ao nó que o carrega.
func efeito_magico(pai: Node3D, pos: Vector3, textura: Texture2D, largura: float, dur: float, direcao := Vector3.ZERO) -> void:
	if pai == null:
		return
	var sprite := _sprite_magico(pai, textura, pos, largura)
	if not direcao.is_zero_approx():
		_orientar_sprite_magico(sprite, direcao)
	var t := sprite.create_tween()
	t.tween_property(sprite, "pixel_size", sprite.pixel_size * 1.2, dur)
	_dissolver_sprite_magico(sprite, dur)


## Feixe entre dois pontos que some em `dur` segundos.
func feixe(origem: Vector3, destino: Vector3, cor: Color, dur: float, textura: Texture2D) -> void:
	if m.level_root == null:
		return
	var sprite := _sprite_magico(m.level_root, textura, (origem + destino) * 0.5, 1.0)
	var comprimento := _orientar_sprite_magico(sprite, destino - origem)
	sprite.pixel_size = comprimento / textura.get_width()
	sprite.scale.y = 0.62
	_dissolver_sprite_magico(sprite, dur)
	particulas(destino, cor, 18, {"vida": 0.33, "vel": Vector2(1.5, 3.5), "gravidade": 0.0, "tamanho": 0.06})


## Projétil mágico que voa em curva até o alvo (ou até `destino`) e chama `ao_chegar(alvo)`.
## `curva` desvia o meio do caminho para o lado (setas que fazem arcos no ar).
func projetil_magico(origem: Vector3, alvo: Actor, cor: Color, dur: float, curva: float, ao_chegar: Callable, textura: Texture2D, destino := Vector3.INF) -> void:
	if m.level_root == null:
		return
	var no := Node3D.new()
	m.level_root.add_child(no)
	no.position = origem
	var sprite := _sprite_magico(no, textura, Vector3.ZERO, 1.15)
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 1.4
	luz.omni_range = 2.5
	no.add_child(luz)
	var rastro := CPUParticles3D.new()
	rastro.amount = 32
	rastro.lifetime = 0.25
	rastro.local_coords = false
	rastro.gravity = Vector3.ZERO
	rastro.initial_velocity_min = 0.0
	rastro.initial_velocity_max = 0.3
	var bolinha := SphereMesh.new()
	bolinha.radius = 0.06
	bolinha.height = 0.12
	bolinha.material = _material_brilho(cor)
	rastro.mesh = bolinha
	no.add_child(rastro)
	var lado := Vector3(-frente().y, 0, frente().x) * curva
	var t := no.create_tween()
	# FIX: o projétil pode chegar depois de o alvo ser liberado.
	var referencia: WeakRef = weakref(alvo) if is_instance_valid(alvo) else null
	t.tween_method(_mover_projetil.bind(no, origem, referencia, destino, lado, sprite), 0.0, 1.0, dur)
	t.tween_callback(_chegar_projetil.bind(no, referencia, ao_chegar))


func _mover_projetil(p: float, no: Node3D, origem: Vector3, referencia: WeakRef, destino: Vector3, lado: Vector3, sprite: Sprite3D) -> void:
	var alvo: Actor = referencia.get_ref() if referencia != null else null
	if not is_instance_valid(no):
		return
	var fim: Vector3 = destino
	if alvo != null and is_instance_valid(alvo) and not alvo.dead:
		fim = alvo.position + Vector3(0, 1.0, 0)
	elif fim == Vector3.INF:
		fim = origem + Vector3(frente().x, 0, frente().y) * 10.0
	var meio: Vector3 = origem.lerp(fim, 0.5) + lado + Vector3(0, 0.8 * lado.length(), 0)
	no.position = origem.lerp(meio, p).lerp(meio.lerp(fim, p), p)
	_orientar_sprite_magico(sprite, (meio - origem).lerp(fim - meio, p))


func _chegar_projetil(no: Node3D, referencia: WeakRef, ao_chegar: Callable) -> void:
	var alvo: Actor = referencia.get_ref() if referencia != null else null
	var acertado = alvo if alvo != null and is_instance_valid(alvo) and not alvo.dead else null
	ao_chegar.call(acertado)
	if is_instance_valid(no):
		no.queue_free()


## Emite partículas na posição do efeito.
func faiscas(pos: Vector3, cor: Color, n := 10) -> void:
	if m.level_root == null:
		return
	if faisca_mesh == null:
		# Uma malha só para todas as faíscas: a cor vem de p.color (cor de vértice).
		faisca_mesh = BoxMesh.new()
		faisca_mesh.size = Vector3(0.09, 0.09, 0.09)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		faisca_mesh.material = mat
	var p := CPUParticles3D.new()
	p.mesh = faisca_mesh
	p.amount = n
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -7, 0)
	p.color = cor
	m.level_root.add_child(p)
	p.position = pos
	p.emitting = true
	fx.append({"no": p, "mat": null, "t": 0.0, "dur": 1.0})


## Avança os efeitos e libera os que expiraram.
func atualizar_fx(dt: float) -> void:
	for f in fx.duplicate():
		if not is_instance_valid(f["no"]):
			fx.erase(f)
			continue
		if f.has("ator"):
			# A onda e a linha de mira seguem a IA, inclusive sob lentidão ou interrupção.
			var ator: Actor = f["ator"] if is_instance_valid(f["ator"]) else null
			if ator == null or ator.state != f["estado"] or ator.dead:
				f["no"].queue_free()
				fx.erase(f)
				continue
			f["t"] = clampf(float(f["dur"]) - ator.st_t, 0.0, float(f["dur"]))
		else:
			f["t"] += dt
		if f["mat"]:
			f["mat"].set_shader_parameter("vida", clampf(f["t"] / f["dur"], 0.0, 1.0))
		if f["t"] >= f["dur"]:
			f["no"].queue_free()
			fx.erase(f)


# ================= dano recebido =================
## Calcula o dano após defesa, bloqueio e resistências.
func receive(raw: float, source: Actor = null, _kind := "fisico") -> float:
	ultimo_dano_bloqueado = false
	if m.clock <= parry_until and pode_aparar() and not Rules.controlled(rules.statuses):
		# O toque abre uma janela própria. Soltar o botão só encerra a guarda.
		parry_until = -1.0
		parry_retry_at = -1.0
		m.set_act(m.player, "parry", PARRY_WINDOW)
		var label := "APAROU!"
		if source != null and m.in_combat and m.busy == 0 and rules.arma()["estilo"] != "desarmado":
			parry_streak += 1
			var chance := clampf((parry_streak - COUNTER_MIN_PARRIES + 1) * COUNTER_CHANCE_STEP, 0.0, 1.0)
			label = "APAROU!  %d" % parry_streak
			if chance > 0.0 and rules.rng.randf() < chance:
				abrir_contra_ataque(source)
				parry_streak = 0
		m.float_text(m.player.position + Vector3(0, 2.6, 0), label, Color(.6, .95, 1))
		faiscas(m.player.position + Vector3(0, 1.3, 0), Color(.7, .95, 1), 20)
		if source != null:
			aplicar_status(source, "atordoado", 1.2)
		return 0.0
	if source != null:
		parry_streak = 0
	if block and escudo_equipado() and not Rules.controlled(rules.statuses) and source != null:
		var para := Vector2(source.position.x - m.player.position.x, source.position.z - m.player.position.z).normalized()
		if frente().dot(para) > 0.0:
			raw *= 0.5
			ultimo_dano_bloqueado = true
			block_impact_at = m.clock
			var impacto: Vector3 = a_frente(0.55, 1.3)
			faiscas(impacto, Color("#ffe1a5"), 14)
			m.float_text(impacto + Vector3.UP, "BLOQUEOU", Color("#ffe1a5"))
			m.shake(0.12, 0.10)
	var d: float = raw * (1.0 - rules.reducao_defesa()) * (1.0 - clampf(rules.buff_soma("reducao"), 0.0, 0.6))
	if rules.escudo > 0.0:
		var abs_v := minf(rules.escudo, d)
		rules.escudo -= abs_v
		d -= abs_v
		if abs_v > 0.0:
			faiscas(m.player.position + Vector3(0, 1.3, 0), Color(.6, .9, 1), 8)
	return maxf(0.0, round(d))


## Calcula o dano do ataque de um aliado.
func dano_aliado(e: Actor) -> float:
	var defesa: float = float(e.params.get("rpg", {}).get("defesa", 10))
	return maxf(1.0, round((rules.rolar("2d6") + 3) * (1.0 - clampf((defesa - 10.0) * 0.02, 0.0, 0.5))))


# ================= inimigos =================
## Aplica ao inimigo os atributos do arquétipo e do nível.
func init_enemy(e: Actor, tipo := "praga", nivel := -1) -> void:
	var d: Dictionary = rules.db["inimigos"][tipo]
	var lv: int = nivel if nivel > 0 else maxi(1, rules.nivel)
	var pv := float(d["pv"]) * (1.0 + float(d["pv_nivel"]) * (lv - 1))
	var cat := "chefe" if tipo == "oni_infero" else ("elite" if d.has("esmagar") else "comum")
	e.params["rpg"] = {"tipo": tipo, "nivel": lv, "defesa": float(d["defesa"]) + floor(lv / 2.0), "nigris": d.get("nigris", false), "category": cat, "dados": d}
	e.params["st"] = {}
	e.params["dot"] = 0.0
	e.params["cd_esmagar"] = 3.0
	e.params["giro"] = 1.0 if (e.get_instance_id() % 2) == 0 else -1.0
	e.params["recompensado"] = false
	e.hp = pv
	e.max_hp = pv
	e.scale = Vector3.ONE * float(d.get("escala", 1.0))
	if e.kind == "rat":
		e.sid = "rato_abissal" if tipo in ["praga", "praga_robusta"] else "praga"
		e.lib = m.load_sprites(e.sid)


## Avança o comportamento de combate do inimigo.
func update_enemy(e: Actor, dt: float) -> void:
	if not e.params.has("rpg"):
		init_enemy(e)
	var d: Dictionary = e.params["rpg"]["dados"]
	var lv: int = e.params["rpg"]["nivel"]
	var st: Dictionary = e.params["st"]
	for k in st.keys():
		st[k] -= dt
		if k == "queimando" or k == "envenenado":
			e.params["dot"] += dt
		if st[k] <= 0.0:
			st.erase(k)
	if e.params["dot"] >= 1.0:
		e.params["dot"] -= 1.0
		m.hurt_enemy(e, float(rules.rolar("1d6")), Vector2.ZERO, false)
	if e.dead:
		return
	if st.has("atordoado") or st.has("congelado"):
		e.mv = 0.0
		e.warn = 0.0
		return
	var lento := 0.55 if st.has("lento") else 1.0
	var to := Vector2(m.player.position.x - e.position.x, m.player.position.z - e.position.z)
	var dist := to.length()
	e.st_t -= dt * lento
	e.params["cd_esmagar"] -= dt
	match e.state:
		"chase":
			var alcance_bote := float(d["alcance"])
			if d.has("esmagar") and e.params["cd_esmagar"] <= 0.0:
				var golpe: Dictionary = d["esmagar"]
				var raio := float(golpe["raio"])
				var alcance_preparo := raio + 0.4
				var giro_praga: bool = e.sid == "rato_abissal"
				var em_alcance := dist < alcance_preparo
				if giro_praga:
					# O bote e o giro são escolhidos na mesma faixa de aproximação.
					em_alcance = dist <= maxf(alcance_preparo, alcance_bote)
				if em_alcance:
					if e.params["rpg"]["tipo"] == "oni_infero":
						ComboOni.iniciar(self, e, golpe)
						return
					e.state = "esmagar"
					e.st_t = float(golpe["janela"])
					e.warn = 1.0
					e.mv = 0.0
					if giro_praga and dist > 0.001:
						e.face = atan2(to.x, to.y)
					alerta(e.position, raio, Color(1, .25, .15), e.st_t)
					return
			if dist > alcance_bote:
				var lado := Vector2(-to.y, to.x).normalized() * float(e.params["giro"]) * (0.45 if dist < 6.0 else 0.0)
				m.move_actor(e, (to.normalized() + lado).normalized(), float(d["vel"]) * lento, dt)
				e.mv = 1.0
			else:
				e.state = "windup"
				e.st_t = float(d["janela"])
				e.mv = 0.0
				e.face = atan2(to.x, to.y)
		"windup":
			e.mv = 0.0
			e.warn = 1.0
			e.face = lerp_angle(e.face, atan2(to.x, to.y), minf(1.0, dt * 8.0))
			if e.st_t <= 0.0:
				e.state = "lunge"
				e.st_t = m.RAT_LUNGE_TIME
				e.lunge = Vector2(sin(e.face), cos(e.face))
				e.hit_done = false
				e.warn = 0.0
		"lunge":
			m.move_actor(e, e.lunge, 12.0 * lento, dt)
			e.mv = 1.0
			var boca: Vector2 = Vector2(e.position.x, e.position.z) + e.lunge * 1.1 * e.scale.x
			if not e.hit_done and boca.distance_to(Vector2(m.player.position.x, m.player.position.z)) < 1.3 * e.scale.x:
				e.hit_done = true
				m.hurt_player(float(rules.rolar(d["dano"]) + int(d["dano_bonus"]) + lv), e, "fisico")
			if e.st_t <= 0.0:
				e.state = "recover"
				e.st_t = float(d["rec"])
		"esmagar":
			e.mv = 0.0
			var metade_giro: float = m.PRAGA_TAIL_SPIN_TIME / 2.0
			if e.sid == "rato_abissal" and e.st_t <= metade_giro:
				e.state = "tail_spin"
				e.st_t += metade_giro
				e.hit_done = false
			elif e.st_t <= 0.0:
				impacto_esmagar(e, d, lv, dist)
				e.state = "recover"
				e.st_t = 1.0
		"oni_agachar", "oni_salto", "oni_impacto", "oni_mira", "oni_direto", "oni_cruzado":
			ComboOni.avancar(self, e, d, lv, dist, dt * lento)
		"tail_spin":
			var metade_giro: float = m.PRAGA_TAIL_SPIN_TIME / 2.0
			if not e.hit_done and e.st_t <= metade_giro:
				e.hit_done = true
				impacto_esmagar(e, d, lv, dist)
			if e.st_t <= 0.0:
				e.state = "recover"
				e.st_t += 1.0 - metade_giro
		"recover":
			e.mv = 0.0
			e.warn = 0.0
			if e.st_t <= 0.0:
				e.state = "chase"
				e.params["giro"] = -float(e.params["giro"])


## Resolve o impacto de um ataque de esmagamento.
func impacto_esmagar(e: Actor, d: Dictionary, lv: int, dist: float) -> void:
	var golpe: Dictionary = d["esmagar"]
	var raio := float(golpe["raio"])
	e.warn = 0.0
	e.params["cd_esmagar"] = float(golpe["cd"])
	m.shake(0.3, 0.25)
	disco(e.position, raio, Color(1, .35, .2), 0.35)
	faiscas(e.position + Vector3(0, 0.4, 0), Color(.6, .5, .4), 20)
	if dist <= raio:
		m.hurt_player(float(rules.rolar(golpe["dano"]) + int(d["dano_bonus"]) + lv), e, "fisico")


## Distribui a recompensa pela derrota do inimigo.
func on_kill(e: Actor) -> void:
	if not e.params.has("rpg") or e.params.get("recompensado", false):
		return
	e.params["recompensado"] = true
	var d: Dictionary = e.params["rpg"]["dados"]
	var xp := int(float(d["xp"]) * (1.0 + 0.25 * (int(e.params["rpg"]["nivel"]) - 1)))
	m.float_text(e.position + Vector3(0, 2.9, 0), "+%d XP" % xp, Color(.6, 1, .5))
	faiscas(e.position + Vector3(0, 0.8, 0), Color(.35, .1, .3), 24)
	ganhar_xp(xp)
	soltar_espolio(str(e.params["rpg"]["tipo"]))


## Coleta um item no cenário (modo história). Devolve true se entrou na mochila.
func coletar(id: String) -> bool:
	var nome: String = Rules.Equipment.ITENS[id]["nome"]
	if rules.equipamento.possui(id):
		return false
	if not rules.obter_item(id):
		mensagem("Sem espaço ou carga para levar: %s." % nome, 3.0)
		return false
	mensagem("Item coletado: %s." % nome, 3.0)
	if not arena:
		save()
	return true


## Achados dos inimigos (equipamento do livro). Avisa quando não coube na mochila ou na carga.
func soltar_espolio(tipo: String) -> void:
	var id := ""
	if tipo == "praga_robusta" and not rules.equipamento.possui("brunea"):
		id = "brunea"
	elif Rules.Equipment.ESPOLIOS.has(tipo):
		var tabela: Array = Rules.Equipment.ESPOLIOS[tipo]
		if rules.rng.randf() < float(tabela[0]):
			var novos := []
			for item_id in tabela[1]:
				if not rules.equipamento.possui(item_id):
					novos.append(item_id)
			if not novos.is_empty():
				id = novos[rules.rng.randi_range(0, novos.size() - 1)]
	if id.is_empty():
		return
	var nome: String = Rules.Equipment.ITENS[id]["nome"]
	if rules.obter_item(id):
		mensagem("Equipamento obtido: %s." % nome, 3.0)
	else:
		mensagem("Sem espaço ou carga para levar: %s." % nome, 3.0)


## Atalho de depuração da arena (F7 elmo, F8 Shirogane/Dragão Azul/Montante/Espada Básica) para testar o Paper Doll.
func alternar_visual(slot: String, id: String, _rotulo: String) -> void:
	var inicial: String = str(rules.historico[0]) if not rules.historico.is_empty() else str(rules.db["classe_inicial"])
	var alvo := "" if rules.equipamento.equipado.get(slot, "") == id else id
	if alvo != "" and not rules.equipamento.possui(alvo):
		rules.obter_item(alvo)
	var erro: String = rules.equipamento.trocar(slot, alvo, inicial)
	if not erro.is_empty():
		mensagem(erro)
		return
	guardar_arma()
	mensagem("%s: %s" % [Rules.Equipment.SLOTS[slot], Rules.Equipment.ITENS[id]["nome"] if alvo != "" else "vazio"], 1.5)


# ================= arena (teste) =================
## Inicia o modo de arena com o equipamento da ficha.
func start_arena() -> void:
	reset()
	arena = true
	rules.equipamento.liberar_tudo()
	m.in_title = false
	m.ui.title_box.visible = false
	m.busy = 0
	m.dialog_open = false
	m.ui.dlg_box.visible = false
	m.level_id = "arena"
	m.new_level({"bg": Color(.04, .06, .1), "amb": Color(.65, .75, .9), "amb_e": .8, "sun_e": .9, "floors": {".": m.tex("pedra", Color(.55, .6, .7))}, "zooms": [9.0, 12.0, 15.0]})
	m.carve(-10, -10, 10, 10)
	m.fill_tiles()
	m.build_meshes()
	m.place_player(m.chapter.p_tatsuya(2), Vector3(0, 0, 4), PI)
	m.cam_t = m.player.position + Vector3.UP
	m.ui.fade_rect.color.a = 0
	rules.add_xp(Rules.xp_para(5))
	m.update_help()


## Prepara a próxima leva de inimigos.
func next_wave() -> void:
	if m.in_combat:
		return
	wave += 1
	attack.clear()
	m.atk_cd = 0.0
	m.downed = false
	m.hp = rules.pv_max()
	rules.hp = m.hp
	rules.mana = rules.pm_max()
	rules.cooldowns.clear()
	# Os corpos da onda anterior saem da cena para a arena não acumular atores.
	for velho in m.enemies:
		if is_instance_valid(velho) and velho.dead:
			m.actors.erase(velho)
			velho.queue_free()
	m.enemies = []
	var lista := []
	var tipos := ["praga", "praga", "praga"] if wave % 3 == 1 else (["praga_robusta", "praga", "praga"] if wave % 3 == 2 else ["oni_infero"])
	for i in tipos.size():
		var e = m.spawn_rat(Vector3(-3 + i * 3, 0, -4), 0)
		init_enemy(e, tipos[i])
		lista.append(e)
	m.start_combat(lista, [])


# ================= ficha do personagem =================
## Constrói os controles do menu da ficha.
func montar_menu() -> void:
	menu = PanelContainer.new()
	menu.visible = false
	menu.add_theme_stylebox_override("panel", pause_menu.surface(PauseMenu.BG, PauseMenu.LINE, 16))
	pause_menu.root.add_child(menu)
	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	menu.add_child(raiz)
	menu_head = pause_menu.label("", 22)
	menu_head.autowrap_mode = TextServer.AUTOWRAP_OFF
	menu_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	raiz.add_child(menu_head)
	menu_xp = barra(PauseMenu.ACCENT, 5)
	menu_xp.custom_minimum_size.x = 0
	raiz.add_child(menu_xp)
	menu_notice = pause_menu.label("", 14, PauseMenu.MUTED)
	menu_notice.max_lines_visible = 2
	raiz.add_child(menu_notice)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(linha)
	sheet_columns = linha
	menu_cols = []
	for i in 3:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = [118.0, 134.0, 216.0][i]
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_stretch_ratio = [0.22, 0.26, 0.52][i]
		column.add_theme_constant_override("separation", 8)
		linha.add_child(column)
		rotulo(column, ["Atributos", "Classes", "Detalhes da classe"][i], 16, PauseMenu.ACCENT)
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.follow_focus = true
		column.add_child(sc)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 6)
		sc.add_child(v)
		menu_cols.append(v)
	gear_view = ScrollContainer.new()
	gear_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gear_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gear_view.follow_focus = true
	gear_view.hide()
	raiz.add_child(gear_view)
	gear_rows = VBoxContainer.new()
	gear_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_rows.add_theme_constant_override("separation", 9)
	gear_view.add_child(gear_rows)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	raiz.add_child(footer)
	gear_switch = pause_menu.button(footer, "Equipamento", toggle_equipment)
	gear_switch.custom_minimum_size.x = 140
	menu_close = pause_menu.button(footer, "Voltar", pause_menu.close_sheet)
	menu_close.custom_minimum_size.x = 126


## Ajusta o menu às dimensões do viewport.
func layout_menu() -> void:
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var target := Vector2(minf(1120, vs.x - 28), minf(670, vs.y - 28))
	menu.size = target
	menu.position = (vs - menu.size) * 0.5
	await get_tree().process_frame
	if menu.visible:
		menu.size = target
		menu.position = (vs - menu.size) * 0.5


## Remove os controles da seção antes de reconstruí-la.
func limpar(c: Node) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()


## Cria um botão de interface e associa a ação.
func botao(parent: Node, texto: String, fn: Callable) -> Button:
	var b := pause_menu.button(parent, texto, fn)
	b.custom_minimum_size.y = 32
	b.tooltip_text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


## Cria um rótulo para o menu da ficha.
func rotulo(parent: Node, t: String, tam := 15, cor := Color.WHITE) -> Label:
	var l := pause_menu.label(t, tam, cor)
	parent.add_child(l)
	return l


## Atualiza o conteúdo apresentado na ficha.
func atualizar_menu() -> void:
	layout_menu()
	menu_head.text = "TATSUYA  •  Nível %d  •  %s" % [rules.nivel, rules.classe_texto()]
	var base := Rules.xp_para(rules.nivel)
	var prox := Rules.xp_para(rules.nivel + 1)
	menu_xp.max_value = maxf(1, prox - base)
	menu_xp.value = clampf(rules.xp - base, 0, prox - base)
	var avisos := ["XP %d / %d" % [rules.xp, prox]]
	if rules.niveis_pendentes > 0:
		avisos = ["%d XP" % rules.xp, "Níveis disponíveis: %d" % rules.niveis_pendentes]
	if rules.pontos_attr > 0:
		avisos.append("Pontos de atributo: %d" % rules.pontos_attr)
	menu_notice.text = "   •   ".join(avisos)
	refresh_attributes()
	refresh_class_list()
	refresh_class_details()
	if gear_view.visible:
		refresh_equipment()


## Alterna a visualização do equipamento.
func toggle_equipment() -> void:
	gear_view.visible = not gear_view.visible
	sheet_columns.visible = not gear_view.visible
	gear_switch.text = "Ficha de classes" if gear_view.visible else "Equipamento"
	if gear_view.visible:
		refresh_equipment()


## Reconstrói as opções de equipamento disponíveis.
func refresh_equipment() -> void:
	limpar(gear_rows)
	rotulo(gear_rows, "Equipamento", 22, PauseMenu.ACCENT)
	var weapon: Dictionary = rules.arma()
	var equipped_line := "%s  ·  Defesa %d  ·  PM %d" % [weapon["nome"], rules.defesa(), int(rules.pm_max())]
	rotulo(gear_rows, equipped_line, 16)
	if rules.equipamento.livre:
		rotulo(gear_rows, "Modo arena: todos os itens liberados, sem limite de mochila nem de proficiência.", 14, PauseMenu.ACCENT)
	var mochila := "Mochila livre" if rules.equipamento.livre else "Mochila %d/%d" % [rules.equipamento.inventario.size(), rules.equipamento.CAPACIDADE]
	var carga := "%s  ·  Carga %.1f/%d kg" % [mochila, rules.equipamento.peso_total(), int(rules.carga_livre())]
	if rules.sobrecarregado():
		carga += "  ·  sobrecarregado (–3m, penalidade –2)"
	if rules.penalidade_armadura() > 0:
		carga += "  ·  penalidade de armadura –%d" % rules.penalidade_armadura()
	if rules.penalidade_no_dano() > 0:
		carga += "  ·  sem proficiência: –%d no dano" % rules.penalidade_no_dano()
	rotulo(gear_rows, carga, 14, PauseMenu.MUTED)
	if m.in_combat:
		rotulo(gear_rows, "Troque o equipamento fora do combate.", 14, PauseMenu.MUTED)
	var bag = rules.equipamento
	var initial_class: String = str(rules.historico[0]) if not rules.historico.is_empty() else str(rules.db["classe_inicial"])
	for slot in bag.SLOTS:
		if slot == "uma_mao":
			rotulo(gear_rows, "Armas", 17, PauseMenu.ACCENT)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", pause_menu.surface(PauseMenu.CARD, PauseMenu.LINE, 10))
		gear_rows.add_child(card)
		var column := VBoxContainer.new()
		card.add_child(column)
		var row := HBoxContainer.new()
		column.add_child(row)
		var icone_slot := TextureRect.new()
		icone_slot.name = "Icone"
		icone_slot.custom_minimum_size = Vector2(36, 36)
		icone_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone_slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icone_slot.texture = icone_equipamento(bag.equipado.get(slot, ""), slot)
		row.add_child(icone_slot)
		var title := rotulo(row, bag.SLOTS[slot], 15)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var options := OptionButton.new()
		options.fit_to_longest_item = false
		options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		options.custom_minimum_size = Vector2(140, 34)
		options.disabled = m.in_combat
		row.add_child(options)
		options.add_item("Vazio")
		options.set_item_metadata(0, "")
		options.add_theme_constant_override("icon_max_width", 24)
		var equipped: Dictionary = bag.item(slot)
		var detail := ""
		if not equipped.is_empty():
			detail = equipped["desc"]
			if slot in ["uma_mao", "duas_maos"]:
				detail += "  ·  %s  ·  Crítico %d (×%d)" % [weapon["dados"], weapon["critico"], weapon["mult_critico"]]
		elif slot == "escudo":
			detail = "Escudo exige uma arma de uma mão na direita."
		elif slot == "uma_mao" and bag.equipado.has("duas_maos"):
			detail = "As duas mãos estão ocupadas pela arma equipada."
		var disponiveis: Array = bag.opcoes(slot)
		var tem_exclusiva: bool = disponiveis.has("shirogane")
		if tem_exclusiva:
			disponiveis.erase("shirogane")
			disponiveis.append("shirogane")
		for id in disponiveis:
			if id == "shirogane":
				options.add_separator("Arma especial de Tatsuya")
			var item: Dictionary = bag.ITENS[id]
			var index := options.item_count
			var icone := icone_equipamento(id, slot)
			if icone != null and not id.is_empty():
				options.add_icon_item(icone, item["nome"])
				options.get_popup().set_item_icon_max_width(index, 24)
			else:
				options.add_item(item["nome"])
			options.set_item_metadata(index, id)
			options.set_item_disabled(index, bag.bloqueia(item, initial_class) or not bag.requisito_maos(item).is_empty())
			if bag.equipado.get(slot, "") == id:
				options.select(index)
		options.item_selected.connect(select_equipment.bind(options, slot, initial_class))
		if not detail.is_empty():
			rotulo(column, detail, 13, PauseMenu.MUTED)


## Ícone do item (sprites/icones/<id>.png) ou, sem item, o do espaço vazio.
func icone_equipamento(id: String, slot: String) -> Texture2D:
	var caminho := "res://sprites/icones/%s.png" % (id if not id.is_empty() else "vazio_" + slot)
	if ResourceLoader.exists(caminho, "Texture2D"):
		return load(caminho) as Texture2D
	return null


## Aplica a seleção de equipamento do jogador.
func select_equipment(index: int, options: OptionButton, slot: String, initial_class: String) -> void:
	if m.in_combat:
		return
	var error: String = rules.equipamento.trocar(slot, options.get_item_metadata(index), initial_class)
	if not error.is_empty():
		var equipado: String = rules.equipamento.equipado.get(slot, "")
		for i in options.item_count:
			if options.get_item_metadata(i) == equipado:
				options.select(i)
				break
		mensagem(error)
		return
	cancel_guard()
	guardar_arma()
	rules.mana = minf(rules.mana, rules.pm_max())
	if not arena:
		save()
	atualizar_menu()


## Atualiza os valores dos atributos na interface.
func refresh_attributes() -> void:
	var c1: VBoxContainer = menu_cols[0]
	limpar(c1)
	for a in Rules.ATTRS:
		var h := HBoxContainer.new()
		var l := rotulo(h, "%s  %s" % [Rules.NOMES_ATTR[a], ("+%d" if rules.mod(a) >= 0 else "%d") % rules.mod(a)], 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if rules.pontos_attr > 0:
			var plus := botao(h, "+", increase_attribute.bind(a))
			plus.custom_minimum_size.x = 32
			plus.alignment = HORIZONTAL_ALIGNMENT_CENTER
		c1.add_child(h)
	rotulo(c1, "Combate", 15, PauseMenu.ACCENT)
	var arma: Dictionary = rules.arma()
	rotulo(c1, "PV %d   PM %d" % [roundi(rules.pv_max()), roundi(rules.pm_max())], 15)
	rotulo(c1, "Defesa %d (−%d%% de dano)" % [rules.defesa(), roundi(rules.reducao_defesa() * 100)], 15)
	var gelo := " + %s gelo" % arma["gelo"] if arma.has("gelo") else ""
	rotulo(c1, "%s: %s%s + FOR\nCrítico %d (×%d)" % [
		arma["nome"], arma["dados"], gelo, arma["critico"], arma["mult_critico"]], 14, Color(.75, .9, 1))


## Gasta um ponto para aumentar o atributo escolhido.
func increase_attribute(id: String) -> void:
	rules.aumentar_attr(id)
	sync()
	atualizar_menu()


## Atualiza a lista de classes na ficha.
func refresh_class_list() -> void:
	var c2: VBoxContainer = menu_cols[1]
	limpar(c2)
	for c in rules.db["classes"]:
		var nv := int(rules.niveis_classe.get(c["id"], 0))
		var title := "%s%s" % [str(c["nome"]).split(" (")[0], ("  ·  Nv %d" % nv) if nv > 0 else ""]
		var b := botao(c2, title, select_class.bind(c["id"]))
		b.toggle_mode = true
		b.set_pressed_no_signal(c["id"] == classe_sel)
		if nv > 0:
			b.add_theme_color_override("font_color", Color(.66, .94, .77))


## Seleciona a classe cujos detalhes serão exibidos.
func select_class(id: String) -> void:
	classe_sel = id
	var list: VBoxContainer = menu_cols[1]
	for i in list.get_child_count():
		list.get_child(i).set_pressed_no_signal(rules.db["classes"][i]["id"] == id)
	refresh_class_details()
	menu_cols[2].get_parent().scroll_vertical = 0


## Mostra os detalhes da classe selecionada.
func refresh_class_details() -> void:
	var c3: VBoxContainer = menu_cols[2]
	limpar(c3)
	var cl: Dictionary = rules.classes_by_id[classe_sel]
	var nvc := int(rules.niveis_classe.get(classe_sel, 0))
	rotulo(c3, "%s  (nível %d)" % [cl["nome"], nvc], 19, Color(1, .9, .6))
	rotulo(c3, cl["papel"], 14, Color(.85, .85, .9))
	rotulo(c3, "Por nível: +%d PV (+%d no 1º) e +%d PM  •  atributo-chave %s" % [int(cl["pv_nivel"]), int(cl["pv_ini"]), int(cl["pm_nivel"]), str(cl["chave"]).to_upper()], 14, Color(.75, .85, 1))
	if rules.niveis_pendentes > 0:
		var sb := botao(c3, "Subir nível em %s" % str(cl["nome"]).split(" (")[0], level_selected)
		sb.custom_minimum_size = Vector2(0, 40)
		sb.alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo(c3, "Habilidades", 16, PauseMenu.ACCENT)
	for hd in cl["habs"]:
		var h: Dictionary = rules.habs[hd["id"]]
		var ok: bool = rules.aprendida(hd["id"])
		var caixa := PanelContainer.new()
		caixa.add_theme_stylebox_override("panel", pause_menu.surface(PauseMenu.CARD, PauseMenu.LINE, 10))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		caixa.add_child(v)
		rotulo(v, h["nome"], 16, PauseMenu.TEXT if ok else PauseMenu.MUTED)
		var info := "%d PM  ·  %.1f s de recarga" % [int(h["custo"]), float(h["recarga"])]
		if not ok:
			info += "  ·  Requer nível %d" % int(h["nivel"])
		rotulo(v, info, 13, PauseMenu.ACCENT if ok else PauseMenu.MUTED)
		rotulo(v, h["desc"], 14, PauseMenu.MUTED)
		if ok:
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 4)
			var caption := rotulo(hb, "Atalho", 13, Color(.7, .8, .9))
			caption.autowrap_mode = TextServer.AUTOWRAP_OFF
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			for i in hotbar_slots.size():
				var bind := bindings.label_for("skill_%d" % (i + 1))
				var b := botao(hb, bind, assign_skill.bind(i, hd["id"]))
				b.alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.add_theme_font_size_override("font_size", 13)
				b.custom_minimum_size = Vector2(28, 30)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.toggle_mode = true
				b.set_pressed_no_signal(rules.hotbar[i] == hd["id"])
			v.add_child(hb)
		c3.add_child(caixa)


## Aumenta o nível da classe selecionada quando permitido.
func level_selected() -> void:
	if rules.subir_nivel(classe_sel):
		sync()
		atualizar_menu()


## Associa a habilidade a um atalho.
func assign_skill(index: int, id: String) -> void:
	var old: int = rules.hotbar.find(id)
	if old >= 0:
		rules.hotbar[old] = ""
	if old != index:
		rules.hotbar[index] = id
	refresh_class_details()


# ================= contra-ataque de aparada =================
## Prepara a interface do contra-ataque.
func montar_contra_ataque() -> void:
	clash_frame = ColorRect.new()
	clash_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.ui.add_child(clash_frame)
	clash_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.50);
	float radius = length(p * vec2(1.2, 1.8));
	float edge = smoothstep(0.28, 0.80, radius);
	float rays = pow(max(0.0, sin(atan(p.y, p.x) * 57.0 + 2.0)), 12.0);
	float streak = rays * smoothstep(0.49, 0.81, radius) * 0.38;
	float matte = smoothstep(0.42, 0.48, abs(p.y));
	COLOR = vec4(mix(vec3(0.025, 0.018, 0.045), vec3(0.82, 0.41, 0.12), streak),
		max(edge * 0.72, matte * 0.80) * COLOR.a);
}
"""
	var effect := ShaderMaterial.new()
	effect.shader = shader
	clash_frame.material = effect
	clash_frame.hide()
	sword_draw_fx = Line2D.new()
	sword_draw_fx.antialiased = true
	sword_draw_fx.default_color = Color("#c2e5ff")
	sword_draw_fx.hide()
	m.ui.add_child(sword_draw_fx)
	counter_panel = PanelContainer.new()
	counter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter_panel.add_theme_stylebox_override("panel", pause_menu.surface(Color("#171529"), Color("#ffd898"), 16))
	m.ui.add_child(counter_panel)
	var content := VBoxContainer.new()
	counter_panel.add_child(content)
	var heading := pause_menu.label("CHOQUE DE FORÇAS", 30, Color("#ffe0a9"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	counter_prompt = pause_menu.label("", 19)
	counter_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(counter_prompt)
	counter_power = barra(Color("#ffa940"), 17)
	counter_power.max_value = 1.0
	content.add_child(counter_power)
	counter_meter = barra(Color("#b6caff"), 5)
	counter_meter.max_value = COUNTER_WINDOW
	content.add_child(counter_meter)
	counter_panel.hide()


## Inicia a janela de resposta após a aparada.
func abrir_contra_ataque(source: Actor) -> void:
	if counter_window > 0.0 or counter_windup > 0.0:
		return
	counter_target = source
	sword_draw_time = 0.0 if weapon_drawn else SWORD_DRAW_TIME
	counter_window = COUNTER_WINDOW
	clash_power = 0.0
	clash_push = 0.0
	var rival_vigor := clampf(float(source.hp) / maxf(1.0, float(source.max_hp)), 0.0, 1.0)
	var player_vigor := clampf(float(m.hp) / maxf(1.0, float(rules.pv_max())), 0.0, 1.0)
	# PV proporcionais iguais mantêm o esforço neutro, inclusive entre inimigos de portes diferentes.
	clash_resistance = clampf(0.64 + (rival_vigor - player_vigor) * 0.40, 0.0, 1.0)
	var wounded := minf(clash_resistance * 2.0, 1.0)
	var healthy := maxf(clash_resistance * 2.0 - 1.0, 0.0)
	clash_gain = lerpf(0.42, 0.21, wounded) - 0.055 * healthy
	clash_drain = lerpf(0.08, 0.34, wounded) + 0.16 * healthy
	counter_power.value = 0.0
	attack.clear()
	var axis: Vector3 = source.position - m.player.position
	axis.y = 0.0
	clash_axis = axis.normalized() if axis.length_squared() > 0.0001 else Vector3.RIGHT
	m.player.face = atan2(clash_axis.x, clash_axis.z)
	source.face = atan2(-clash_axis.x, -clash_axis.z)
	clash_focus = (m.player.position + source.position) * 0.5 + Vector3.UP * 1.3
	clash_width = maxf(5.4, axis.length() * 0.85 + 3.4)
	m.iframe = maxf(m.iframe, (SWORD_DRAW_TIME + COUNTER_WINDOW) * 0.16 + 0.05)
	counter_prompt.text = "%s  ·  Pressione repetidamente\nTatsuya %d%% PV  ·  Criatura %d%% PV" % [
		bindings.label_for("attack"), roundi(player_vigor * 100.0), roundi(rival_vigor * 100.0)]
	counter_panel.visible = sword_draw_time <= 0.0
	anel(m.player.position, 2.8, Color(.6, .85, 1.0), 0.32)
	m.flash_light(m.player.position + Vector3.UP, Color(.7, .83, 1.0), 6.0, 0.3)


## Limpa o estado de confronto e a janela de resposta.
func cancelar_contra_ataque() -> void:
	parry_streak = 0
	counter_target = null
	counter_window = 0.0
	sword_draw_time = 0.0
	counter_windup = 0.0
	counter_zoom = 0.0
	if clash_frame:
		clash_frame.hide()
		sword_draw_fx.hide()
	if counter_panel:
		counter_panel.hide()


## Interpreta o comando durante a janela de contra-ataque.
func handle_counter_input(event: InputEvent) -> bool:
	if counter_window <= 0.0 and counter_windup <= 0.0:
		return false
	if counter_window > 0.0 and sword_draw_time <= 0.0 and bindings.is_pressed(event, "attack"):
		if not is_instance_valid(counter_target) or counter_target.dead:
			cancelar_contra_ataque()
			return true
		clash_push = 1.0
		clash_power = minf(1.0, clash_power + clash_gain)
		counter_power.value = clash_power
		if clash_power < 1.0:
			var fighter: Vector3 = m.player.position + clash_offset(m.player)
			var rival: Vector3 = counter_target.position + clash_offset(counter_target)
			faiscas(fighter.lerp(rival, 0.54) + Vector3.UP * 0.65, Color(1.0, 0.8, 0.48), 10)
			m.shake(0.12, 0.07)
			return true
		counter_window = 0.0
		counter_panel.hide()
		counter_windup = COUNTER_WINDUP
		cancel_guard()
		m.iframe = maxf(m.iframe, COUNTER_WINDUP + 0.12)
		m.atk_cd = maxf(m.atk_cd, 0.65)
		m.set_act(m.player, "clash_thrust", COUNTER_WINDUP + 0.22)
	return true


## Atualiza os tempos do confronto.
func tick_counter(delta: float) -> void:
	if counter_window > 0.0 or counter_windup > 0.0:
		if not is_instance_valid(counter_target) or counter_target.dead or m.player == null or m.downed or m.busy > 0:
			cancelar_contra_ataque()
			return
	clash_push = move_toward(clash_push, 0.0, delta * 5.5)
	counter_zoom = move_toward(counter_zoom, 1.0 if counter_window > 0.0 or counter_windup > 0.0 else 0.0, delta * 7.0)
	clash_frame.visible = counter_zoom > 0.0
	clash_frame.modulate.a = counter_zoom
	if sword_draw_time > 0.0:
		sword_draw_time = maxf(0.0, sword_draw_time - delta)
		if sword_draw_time > 0.0:
			return
		weapon_drawn = true
		field_sheath_at = m.clock + 0.9
		counter_panel.show()
		return
	if counter_window > 0.0:
		counter_window = maxf(0.0, counter_window - delta)
		counter_meter.value = counter_window
		clash_power = maxf(0.0, clash_power - delta * clash_drain)
		counter_power.value = clash_power
		var viewport: Vector2 = m.get_viewport().get_visible_rect().size
		counter_panel.size = Vector2(minf(430.0, viewport.x - 24.0), 0)
		counter_panel.position = Vector2((viewport.x - counter_panel.size.x) / 2.0, viewport.y * 0.03)
		if counter_window <= 0.0:
			counter_panel.hide()
			counter_target = null
	elif counter_windup > 0.0:
		counter_windup = maxf(0.0, counter_windup - minf(delta, 0.05))
		if counter_windup <= 0.0:
			var target := counter_target
			counter_target = null
			var gold := Color(1.0, 0.73, 0.35)
			m.face_to(m.player, target.position)
			arco(4.0, 0.72, gold)
			anel(target.position, 2.8, gold, 0.38)
			faiscas(target.position + Vector3.UP, gold, 30)
			m.flash_light(target.position + Vector3.UP, gold, 10.0, 0.32)
			m.shake(0.36, 0.30)
			ferir(target, {}, 1.6)


## Resolve a orientação da câmera durante o confronto.
func clash_view_angle(normal_yaw: float) -> float:
	return lerp_angle(normal_yaw, atan2(-clash_axis.z, clash_axis.x), counter_zoom)


## Calcula o deslocamento visual do confronto.
func clash_offset(actor: Node3D) -> Vector3:
	if counter_zoom <= 0.0 or not is_instance_valid(counter_target):
		return Vector3.ZERO
	if actor != m.player and actor != counter_target:
		return Vector3.ZERO
	var gap: Vector3 = counter_target.position - m.player.position
	var spread := maxf(0.0, 2.5 - gap.dot(clash_axis)) * 0.5 * counter_zoom
	var bite := clash_bite()
	var drive := clash_push * 0.32
	if counter_windup > 0.0:
		drive = 0.62 * smoothstep(0.0, COUNTER_WINDUP, COUNTER_WINDUP - counter_windup)
	var motion := (spread - 0.31 * bite + drive * 0.52) if actor == counter_target else (-spread - 0.11 * bite + drive)
	return clash_axis * motion


## Calcula a fase da mordida na animação do confronto.
func clash_bite() -> float:
	if counter_window <= 0.0 or sword_draw_time > 0.0:
		return 0.0
	var cycle := fposmod((COUNTER_WINDOW - counter_window) * 2.7, 1.0)
	return pow(sin(cycle * PI), 3.0) * (1.0 - clash_push * 0.75)



## Desenha o saque durante a sequência de contra-ataque.
func draw_clash_unsheathe() -> void:
	var progress := saque_progresso()
	sword_draw_fx.visible = progress > 0.27 and m.player != null and not rules.arma().has("sprite_arma")
	if not sword_draw_fx.visible:
		return
	var release := smoothstep(0.27, 1.0, progress)
	var base: Vector3 = m.player.position + clash_offset(m.player)
	var axis := clash_axis if sword_draw_time > 0.0 else Vector3(sin(m.player.face), 0, cos(m.player.face))
	var hilt := base + axis * lerpf(-0.29, 0.42, release) + Vector3.UP * (1.05 + sin(release * PI) * 0.54)
	var angle := lerpf(-2.20, -0.23, release)
	var blade_length := 1.18 if rules.arma()["estilo"] == "montante" else 0.83
	var tip := hilt + (axis * cos(angle) + Vector3.UP * sin(angle)) * blade_length
	var scale: float = m.svc.stretch_shrink
	sword_draw_fx.default_color = Color("#c2e5ff") if rules.arma()["estilo"] == "shirogane" else Color("#e5d5b9")
	sword_draw_fx.width = 2.0 * scale
	sword_draw_fx.points = PackedVector2Array([m.cam.unproject_position(hilt) * scale, m.cam.unproject_position(tip) * scale])
