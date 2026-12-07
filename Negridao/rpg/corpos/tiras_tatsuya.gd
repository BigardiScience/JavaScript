class_name RpgTirasTatsuya extends RefCounted
## Preserva os pixels originais de cada célula da tira.

const ARQUIVOS := {
	"frente_andar_sheet.png": ["down", "walk"],
	"lado_andar_direita_sheet.png": ["side", "walk"],
	"lado_andar_esquerda_sheet.png": ["side", "walk_left"],
	"frente_golpeespada_sheet.png": ["down", "golpeespada"],
}
const CELULA := 128

## Recorta tiras horizontais para qualquer personagem ou camada. As poses da
## lateral esquerda ficam no sentido canônico usado pelo Sprite3D.
static func recortar(tira: Image, espelhar := false, sola := -1) -> Array[Dictionary]:
	var quadros: Array[Dictionary] = []
	if tira == null or tira.get_height() != CELULA or tira.get_width() % CELULA != 0:
		return quadros
	for i in range(tira.get_width() / CELULA):
		var celula := tira.get_region(Rect2i(i * CELULA, 0, CELULA, CELULA))
		if espelhar:
			celula.flip_x()
		var textura := ImageTexture.create_from_image(celula)
		var base := sola if sola >= 0 else celula.get_used_rect().end.y
		quadros.append({"tex": textura, "foot": base - CELULA * 0.5})
	return quadros
