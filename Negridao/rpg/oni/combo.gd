extends RefCounted
## Salto, onda e três disparos do Oni. O relógio é o mesmo da IA de combate.
const ONDA := preload("res://rpg/oni/onda.gdshader")
const RAIO := preload("res://rpg/oni/raio.gdshader")
const SALTO := 0.66
const ONDA_DUR := 0.36
const MIRA := 0.42
const SOCO := 0.22
const DISPAROS := 3
# Âncora dos nós dos dedos no quadro de soco, medida a partir do pivô no chão.
const PUNHO_PX := Vector2(69, 83)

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
				mirar(ctrl, e, dados["rajada"])
		"oni_mira":
			if e.st_t <= 0.0:
				var origem: Vector3 = e.params["punho_oni"]
				var fim: Vector3 = e.params["alvo_oni"]
				e.params["socos_oni"] += 1
				e.state = "oni_cruzado" if e.params["socos_oni"] == 2 else "oni_direto"
				e.st_t = SOCO
				feixe(ctrl, e, origem, fim, false)
				var peito: Vector3 = ctrl.m.player.position + Vector3.UP * 1.1
				var ponto := Geometry3D.get_closest_point_to_segment(peito, origem, fim)
				if ponto.distance_to(peito) <= 0.48:
					ctrl.m.hurt_player(ctrl.rules.rolar(dados["rajada"]["dano"]) + nivel, e, "nigris")
		"oni_direto", "oni_cruzado":
			if e.st_t <= 0.0:
				if e.params["socos_oni"] < DISPAROS:
					mirar(ctrl, e, dados["rajada"])
				else:
					e.state = "recover"
					e.st_t = float(dados["rec"])

static func mirar(ctrl, e: Actor, rajada: Dictionary) -> void:
	var jogo = ctrl.m
	var alvo: Vector3 = jogo.player.position
	jogo.face_to(e, alvo)
	e.state = "oni_mira"
	e.st_t = MIRA
	# Projeta a ponta do punho do quadro lateral no mundo, seguindo o espelhamento do sprite.
	var direita: Vector3 = jogo.cam.global_basis.x
	var frente := Vector3(sin(e.face), 0, cos(e.face))
	var lado := -1.0 if direita.dot(frente) < 0.0 else 1.0
	var pixel := e.scale.y * e.char_h / float(e.lib["ph"])
	var origem := e.position + direita * (lado * PUNHO_PX.x * pixel) + Vector3.UP * (PUNHO_PX.y * pixel / cos(jogo.PITCH))
	var direcao := origem.direction_to(alvo + Vector3.UP * 1.1)
	var alcance: float = rajada["alcance"]
	# Limita a ponta do feixe ao piso quando o disparo aponta para baixo.
	if direcao.y < -0.001:
		alcance = minf(alcance, (alvo.y + 0.08 - origem.y) / direcao.y)
	var fim := origem + direcao * alcance
	e.params["punho_oni"] = origem
	e.params["alvo_oni"] = fim
	feixe(ctrl, e, origem, fim, true)

static func altura_salto(restante: float) -> float:
	var t := clampf(1.0 - restante / SALTO, 0.0, 1.0)
	return 4.0 * t * (1.0 - t) * 1.10

static func onda(ctrl, e: Actor, raio: float) -> void:
	var malha := PlaneMesh.new()
	malha.size = Vector2.ONE * raio * 2.0
	efeito(ctrl, e, malha, ONDA, e.position + Vector3.UP * 0.14, ONDA_DUR)

static func feixe(ctrl, e: Actor, origem: Vector3, fim: Vector3, aviso: bool) -> void:
	var eixo := origem.direction_to(fim)
	var lateral: Vector3 = ctrl.m.cam.global_basis.z.cross(eixo)
	if lateral.is_zero_approx():
		lateral = ctrl.m.cam.global_basis.y
	lateral = lateral.normalized()
	var malha := QuadMesh.new()
	malha.size = Vector2(origem.distance_to(fim), 0.11 if aviso else 0.66)
	var no := efeito(ctrl, e, malha, RAIO, (origem + fim) * 0.5, MIRA if aviso else SOCO)
	no.basis = Basis(eixo, lateral, eixo.cross(lateral))
	no.material_override.set_shader_parameter("aviso", aviso)

static func efeito(ctrl, e: Actor, malha: Mesh, shader: Shader, pos: Vector3, dur: float) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ctrl.m.level_root.add_child(no)
	no.position = pos
	ctrl.fx.append({"no": no, "mat": mat, "t": 0.0, "dur": dur, "ator": e, "estado": e.state})
	return no
