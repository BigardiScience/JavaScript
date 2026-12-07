class_name RpgVisualEscudo extends RefCounted
## Todos os escudos compartilham as âncoras e o movimento. O catálogo pode
## substituir a textura e a escala sem gravar novos quadros do personagem.

const SPRITE_PADRAO := "res://sprites/icones/escudo_leve.png"
const ESCALA_PADRAO := 0.68
const TEMPO_GUARDA := 0.25
const BALANCO_PASSO := [0.0, 1.0, 0.0, -1.0]

const QUADROS_PADRAO := {
	"up": [preload("res://sprites/escudos/costas_up.png"), preload("res://sprites/escudos/guarda_up.png")],
	"down": [preload("res://sprites/escudos/costas_down.png"), preload("res://sprites/escudos/guarda_down.png")],
	"side": [preload("res://sprites/escudos/costas_side.png"), preload("res://sprites/escudos/guarda_side.png")],
}

# Centro em pixels no canvas do Tatsuya, largura aparente e inclinação.
const COSTAS := {
	"up": [Vector2(54, 49), 1.0, -8.0],
	"down": [Vector2(68, 50), 0.62, 12.0],
	"side": [Vector2(45, 49), 0.65, 16.0],
}
const MAO_ESQUERDA := {
	"up": [Vector2(44, 50), 0.72, -8.0],
	"down": [Vector2(67, 49), 1.0, 6.0],
	"side": [Vector2(69, 47), 0.92, -6.0],
}

var usar_quadros_padrao := false
var escala := ESCALA_PADRAO
var guarda := 0.0
var recuo := 0.0


## Avança a animação do escudo durante a guarda.
func atualizar(em_guarda: bool, dt: float, impacto := 0.0) -> void:
	recuo = impacto
	guarda = move_toward(guarda, 1.0 if em_guarda else 0.0, dt / TEMPO_GUARDA)


## Posiciona o escudo e devolve o ponto de apoio do braço.
func aplicar(sprite: Sprite2D, dir: String, anim: String, idx: int, guarda_da_pose := -1.0) -> Vector2:
	var costas: Array = COSTAS.get(dir, COSTAS["side"])
	var mao: Array = MAO_ESQUERDA.get(dir, MAO_ESQUERDA["side"])
	var fase := guarda if guarda_da_pose < 0.0 else guarda_da_pose
	var t := smoothstep(0.24, 1.0, fase)
	var pos: Vector2 = costas[0].lerp(mao[0], t)
	pos.y -= sin(t * PI) * 8.0
	pos += Vector2(-2.0 if dir == "side" else 0.0, 3.0) * recuo * t
	if anim == "walk":
		pos.y += BALANCO_PASSO[idx % BALANCO_PASSO.size()]
	sprite.position = pos.round()
	var em_mao := t >= 0.5
	var largura := lerpf(costas[1], mao[1], t)
	if usar_quadros_padrao:
		var quadros: Array = QUADROS_PADRAO.get(dir, QUADROS_PADRAO["side"])
		sprite.texture = quadros[int(em_mao)]
		# Os quadros já incorporam a perspectiva nos extremos do movimento.
		largura /= mao[1] if em_mao else costas[1]
	sprite.scale = Vector2(largura, 1.0) * escala
	sprite.rotation_degrees = lerpf(costas[2], mao[2], t) + 12.0 * recuo * t
	sprite.z_index = 8 if (dir == "up") != em_mao else -2
	sprite.visible = anim != "death"
	var repouso: Vector2 = mao[0] + Vector2(0.0, 9.0)
	return repouso.lerp(pos, smoothstep(0.0, 0.24, fase)).round()
