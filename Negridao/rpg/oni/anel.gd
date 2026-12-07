extends MeshInstance3D
## O anel anda pelo piso com a direção escolhida na preparação do soco.
const BRILHO := preload("res://rpg/oni/anel.gdshader")
const ACIMA_DO_PISO := 0.13

var fonte: Actor
var direcao: Vector3
var raio: float
var velocidade: float
var alcance: float
var dano: int
var percurso := 0.0
var acertou := false

func configurar(oni: Actor, rumo: Vector3, dados: Dictionary, forca: int) -> void:
	fonte = oni
	direcao = rumo
	raio = dados["raio"]
	velocidade = dados["velocidade"]
	alcance = dados["alcance"]
	dano = forca
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * raio * 2.0
	mesh = disco
	var brilho := ShaderMaterial.new()
	brilho.shader = BRILHO
	material_override = brilho
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Retorna false quando o controlador deve remover o anel.
func avancar(jogo, dt: float) -> bool:
	if is_queued_for_deletion() or not is_instance_valid(fonte) or fonte.dead or jogo.downed or not jogo.in_combat:
		return false
	if jogo.busy > 0 or dt <= 0.0:
		return true
	var passo := minf(velocidade * dt, alcance - percurso)
	var anterior := position
	var seguinte := anterior + direcao * passo
	var piso := anterior.y - ACIMA_DO_PISO
	if jogo.blocked(seguinte.x, seguinte.z, piso, 0.1):
		return false
	var altura: float = jogo.ground_at(seguinte.x, seguinte.z, piso)
	if absf(altura - piso) > jogo.STEP + 0.001:
		return false
	position = Vector3(seguinte.x, altura + ACIMA_DO_PISO, seguinte.z)
	percurso += passo
	material_override.set_shader_parameter("percurso", percurso)

	if not acertou and absf(jogo.player.position.y - altura) <= jogo.STEP:
		# Varre a borda entre os quadros, respeitando o vazio no centro do anel.
		var a := Vector2(anterior.x, anterior.z)
		var b := Vector2(seguinte.x, seguinte.z)
		var alvo := Vector2(jogo.player.position.x, jogo.player.position.z)
		var perto := Geometry2D.get_closest_point_to_segment(alvo, a, b).distance_to(alvo)
		var longe := maxf(a.distance_to(alvo), b.distance_to(alvo))
		if perto <= raio + jogo.RAD and longe >= raio * 0.56 - jogo.RAD:
			acertou = true
			jogo.hurt_player(dano, fonte, "nigris")
	return percurso < alcance
