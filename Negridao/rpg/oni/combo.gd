extends RefCounted
## O Oni salta, cria uma onda ao aterrissar e golpeia o piso mais três vezes.
const ONDA := preload("res://rpg/oni/onda.gdshader")
const Anel := preload("res://rpg/oni/anel.gd")
const SALTO := 0.66
const ONDA_DUR := 0.36
const MIRA := 0.42
const SOCO := 0.22
const SOCOS_NO_PISO := 3
# Distância horizontal do pivô do sprite ao punho em contato com o piso.
const PUNHO_PX := 56.0

static func iniciar(ctrl, e: Actor, golpe: Dictionary) -> void:
	e.state = "oni_agachar"
	e.mv = 0.0
	e.warn = 0.0
	e.st_t = float(golpe["janela"]) - SALTO
	e.params["cd_esmagar"] = golpe["cd"]
	ctrl.alerta(e.position, golpe["raio"], Color("#bd65ff"), golpe["janela"])

static func avancar(ctrl, e: Actor, dados: Dictionary, nivel: int, dist: float, passo: float) -> void:
	var golpe: Dictionary = dados["esmagar"]
	match e.state:
		"oni_agachar":
			if e.st_t <= 0.0:
				e.state = "oni_salto"
				e.st_t = SALTO
		"oni_salto":
			if e.st_t <= 0.0:
				e.state = "oni_impacto"
				e.st_t = ONDA_DUR
				e.hit_done = false
				e.params["cd_esmagar"] = golpe["cd"]
				e.params["socos_oni"] = 0
				ctrl.m.shake(0.3, 0.25)
				onda(ctrl, e, golpe["raio"])
		"oni_impacto":
			var raio: float = golpe["raio"]
			var atual := raio * clampf(1.0 - e.st_t / ONDA_DUR, 0.0, 1.0)
			var anterior := raio * clampf(1.0 - (e.st_t + passo) / ONDA_DUR, 0.0, 1.0)
			if not e.hit_done and dist >= anterior - 0.30 and dist <= atual + 0.30:
				e.hit_done = true
				ctrl.m.hurt_player(ctrl.rules.rolar(golpe["dano"]) + int(dados["dano_bonus"]) + nivel, e, "fisico")
			if e.state == "oni_impacto" and e.st_t <= 0.0 and not ctrl.m.downed:
				mirar(ctrl, e)
		"oni_mira":
			if e.st_t <= 0.0:
				e.params["socos_oni"] += 1
				e.state = "oni_cruzado" if e.params["socos_oni"] == 2 else "oni_direto"
				e.st_t = SOCO
				bater_no_piso(ctrl, e, dados["aneis"], nivel)
		"oni_direto", "oni_cruzado":
			if e.st_t <= 0.0:
				if e.params["socos_oni"] < SOCOS_NO_PISO:
					mirar(ctrl, e)
				else:
					e.state = "recover"
					e.st_t = float(dados["rec"])

static func mirar(ctrl, e: Actor) -> void:
	var alvo: Vector3 = ctrl.m.player.position
	ctrl.m.face_to(e, alvo)
	e.params["alvo_oni"] = alvo
	e.state = "oni_mira"
	e.st_t = MIRA

static func bater_no_piso(ctrl, e: Actor, dados: Dictionary, nivel: int) -> void:
	var jogo = ctrl.m
	var frente := Vector3(sin(e.face), 0, cos(e.face))
	var direita: Vector3 = jogo.cam.global_basis.x
	var lado := -1.0 if direita.dot(frente) < 0.0 else 1.0
	var pixel := e.scale.y * e.char_h / float(e.lib["ph"])
	var origem := e.position + direita * (lado * PUNHO_PX * pixel)
	if jogo.blocked(origem.x, origem.z, e.feet, 0.1):
		origem = e.position
	origem.y = jogo.ground_at(origem.x, origem.z, e.feet) + Anel.ACIMA_DO_PISO
	var rumo: Vector3 = e.params["alvo_oni"] - origem
	rumo.y = 0.0
	var anel := Anel.new()
	anel.configurar(e, frente if rumo.is_zero_approx() else rumo.normalized(), dados, ctrl.rules.rolar(dados["dano"]) + nivel)
	jogo.level_root.add_child(anel)
	anel.position = origem
	ctrl.aneis_oni.append(anel)
	jogo.shake(0.09, 0.07)

static func altura_salto(restante: float) -> float:
	var t := clampf(1.0 - restante / SALTO, 0.0, 1.0)
	return 4.0 * t * (1.0 - t) * 1.10

static func onda(ctrl, e: Actor, raio: float) -> void:
	var malha := PlaneMesh.new()
	malha.size = Vector2.ONE * raio * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = ONDA
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ctrl.m.level_root.add_child(no)
	no.position = e.position + Vector3.UP * 0.14
	ctrl.fx.append({"no": no, "mat": mat, "t": 0.0, "dur": ONDA_DUR, "ator": e, "estado": e.state})
