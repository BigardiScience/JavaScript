class_name RpgVistasCombate extends RefCounted
## Vistas relativas à câmera, no canvas de 118 × 85. Os ombros são os do
## personagem. Em perfil, a mão mais próxima muda entre leste e oeste.

const DIRECOES := ["down", "right", "up", "left"]
# Células das quatro vistas na folha original de combate.
const CELULAS := {"down": Vector2(0, 0), "right": Vector2(2, 0), "up": Vector2(0, 1), "left": Vector2(2, 1)}
const OMBROS := {
	"down": [Vector2(50, 40), Vector2(67, 41)],
	"right": [Vector2(54, 41), Vector2(62, 39)],
	"up": [Vector2(66, 40), Vector2(50, 41)],
	"left": [Vector2(55, 39), Vector2(63, 41)],
}
const GUARDA := {
	"down": [Vector2(51, 53), -54.0],
	"right": [Vector2(61, 53), -3.0],
	"up": [Vector2(66, 51), -2.0],
	"left": [Vector2(55, 50), 255.0],
}
const FOLHAS := [
	preload("res://sprites/tatsuya_combate/oito_vistas.png"),
	preload("res://sprites/tatsuya_combate/oito_vistas_pesadas.png"),
]
const GRADE := Vector2(4, 2)
static var _quadros := {}


## Converte a vista do personagem em ângulo no plano.
static func angulo(vista: String) -> float:
	return float(maxi(0, DIRECOES.find(vista))) * PI / 2.0


## Obtém o quadro visual correspondente à pose solicitada.
static func quadro(vista: String, pesada := false) -> AtlasTexture:
	var indice := DIRECOES.find(vista)
	var chave := indice + int(pesada) * DIRECOES.size()
	if not _quadros.has(chave):
		var textura := AtlasTexture.new()
		textura.atlas = FOLHAS[int(pesada)]
		var celula := textura.atlas.get_size() / GRADE
		textura.region = Rect2(CELULAS[vista] * celula, celula)
		textura.filter_clip = true
		_quadros[chave] = textura
	return _quadros[chave]


static var _passadas := {}

## Combina o tronco de combate com a passada do personagem. O perfil oeste
## recebe a passada espelhada.
static func quadro_com_passada(vista: String, passo: Texture2D) -> Texture2D:
	var chave := "%s:%d" % [vista, passo.get_instance_id()]
	if not _passadas.has(chave):
		var img := quadro(vista).get_image()
		var pernas := passo.get_image()
		if vista == "left":
			pernas.flip_x()
		if img.get_size() != pernas.get_size():
			return quadro(vista)
		var inicio := Vector2i(0, 89 if img.get_height() == 128 else 61)
		var regiao := Rect2i(inicio, img.get_size() - inicio)
		img.blit_rect(pernas, regiao, inicio)
		_passadas[chave] = ImageTexture.create_from_image(img)
	return _passadas[chave]
