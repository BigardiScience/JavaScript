class_name RpgCorpoTatsuya extends "res://rpg/corpos/corpo_humanoide.gd"
## Tatsuya: manga branca do casaco e a luva fechada do quadro de dano dele.

const BRACO_OMBRO := [
	[Vector2(53, 40), Vector2(59, 51), Vector2(64, 45)],
	[Vector2(54, 39), Vector2(60, 50), Vector2(65, 45)],
	[Vector2(54, 41), Vector2(60, 52), Vector2(65, 46)],
	[Vector2(53, 41), Vector2(59, 52), Vector2(64, 46)],
]


const BRACO_GUARDA_ALTA := [
	[Vector2(54, 40), Vector2(59, 49), Vector2(63, 38)],
	[Vector2(55, 41), Vector2(60, 50), Vector2(64, 39)],
	[Vector2(55, 40), Vector2(60, 49), Vector2(64, 38)],
	[Vector2(54, 41), Vector2(59, 50), Vector2(63, 39)],
]
const SemBainha := preload("res://rpg/tatsuya_sem_bainha.gd")


## Identifica a biblioteca de sprites do corpo.
func id_sprite() -> String:
	return "tatsuya"


## Obtém a arte do braço na pose de ombro.
func braco_ombro() -> Array:
	return BRACO_OMBRO


## Obtém a arte do braço na guarda alta.
func braco_guarda_alta() -> Array:
	return BRACO_GUARDA_ALTA


## A Shirogane vem pintada nas costas dos quadros originais do Tatsuya.
func remover_bainha(nome_quadro: String, original: Image) -> Image:
	return SemBainha.quadro(nome_quadro, original)


## Seleciona a imagem da luva para a pose.
func quadro_da_luva() -> String:
	return "lado_dano"


## Informa o recorte da luva na folha do personagem.
func recorte_luva() -> Rect2i:
	return Rect2i(63, 32, 13, 12)


## Localiza a empunhadura em relação à luva.
func punho_da_luva() -> Vector2:
	return Vector2(6, 6)


## Define as cores da manga na composição.
func paleta_manga() -> Array[Color]:
	return [Color("#0d101d"), Color("#bacfe1"), Color("#e1ebf3"), Color("#2e74a4")]


## Retira as mangas e luvas pintadas no quadro de repouso antes de compor os braços
## articulados. Mantém ombreiras, tronco, capa e a parte de baixo do casaco.
func limpar_bracos(origem: Texture2D, dir: String, direita: bool, esquerda: bool, base: Texture2D = null) -> Texture2D:
	var img := origem.get_image()
	if base != null and base != origem:
		var sem_aderecos := base.get_image()
		img.blit_rect(sem_aderecos, Rect2i(35, 35, 50, 27), Vector2i(35, 35))
	var linhas: Array
	match dir:
		"up":
			linhas = [[50, 68], [50, 67], [50, 66], [50, 66], [50, 66], [50, 67], [50, 67], [49, 67], [49, 67], [49, 67], [49, 68], [49, 67], [48, 67], [48, 68], [48, 69], [47, 69]]
		"down":
			linhas = [[50, 68], [51, 68], [51, 67], [51, 67], [51, 67], [52, 67], [52, 67], [51, 67], [51, 67], [51, 67], [51, 67], [50, 67], [49, 68], [49, 68], [48, 69], [47, 70]]
		_:
			linhas = [[53, 68], [54, 68], [54, 67], [54, 67], [55, 68], [55, 68], [56, 68], [55, 68], [54, 68], [53, 69], [52, 69], [51, 69], [50, 69], [49, 70], [48, 70], [47, 70]]
	var tira_esquerda := direita if dir != "up" else esquerda
	var tira_direita := esquerda if dir != "up" else direita
	for i in linhas.size():
		var y := 42 + i
		var bordas: Array = linhas[i]
		if tira_esquerda or (dir == "side" and direita):
			img.fill_rect(Rect2i(35, y, int(bordas[0]) - 35, 1), Color.TRANSPARENT)
		if tira_direita or (dir == "side" and direita):
			img.fill_rect(Rect2i(int(bordas[1]) + 1, y, 82 - int(bordas[1]), 1), Color.TRANSPARENT)
	return ImageTexture.create_from_image(img)
