class_name RpgCorpoHumanoide extends RefCounted
## Corpo base de um personagem humanoide no Paper Doll (canvas 118 × 85, pés em y = 80).
## Guarda o que é do corpo, não da arma: braço que segura a arma no ombro, mão
## (luva) recortada do próprio sprite e paleta da manga. Personagens novos herdam desta
## classe e só sobrescrevem os números do seu sprite.


## Pasta dos sprites do personagem (res://sprites/<id>).
func id_sprite() -> String:
	return ""


## Ombro, cotovelo e punho do braço que segura a arma no ombro, por quadro de passada.
func braco_ombro() -> Array:
	return [[Vector2(53, 40), Vector2(59, 51), Vector2(64, 45)]]


## Braço erguido na guarda alta (Artorias): punho na altura da cabeça, por quadro.
func braco_guarda_alta() -> Array:
	return [[Vector2(54, 40), Vector2(59, 49), Vector2(63, 38)]]


## Remove do quadro original o que o personagem carrega pintado no corpo (bainha,
## arma nas costas) para o Paper Doll desenhar a arma equipada. Padrão: nada a remover.
func remover_bainha(_nome_quadro: String, original: Image) -> Image:
	return original


## Quadro do próprio personagem de onde sai a mão fechada, a região dela e o ponto
## que encaixa no cabo. Sem quadro = usa a mão genérica do Paper Doll.
func quadro_da_luva() -> String:
	return ""


## Informa o recorte da luva na folha do personagem.
func recorte_luva() -> Rect2i:
	return Rect2i(0, 0, 0, 0)


## Localiza a empunhadura em relação à luva.
func punho_da_luva() -> Vector2:
	return Vector2.ZERO


## Paleta da manga: contorno, sombra, luz e punho (barra da manga).
func paleta_manga() -> Array[Color]:
	return [Color("#121a29"), Color("#25344f"), Color("#57738f"), Color("#364861")]


## Localiza a mão na pose de transporte ao ombro.
func punho_no_ombro(quadro: int) -> Vector2:
	var poses: Array = braco_ombro()
	return poses[quadro % poses.size()][2]


## Localiza a mão na guarda alta.
func punho_guarda_alta(quadro: int) -> Vector2:
	var poses: Array = braco_guarda_alta()
	return poses[quadro % poses.size()][2]


## Desenha o braço erguido até o cabo apoiado no ombro.
func desenhar_braco_no_ombro(original: Image, quadro: int) -> Image:
	return desenhar_braco(original, braco_ombro()[quadro % braco_ombro().size()])


## Desenha o braço erguido da guarda alta.
func desenhar_braco_guarda_alta(original: Image, quadro: int) -> Image:
	return desenhar_braco(original, braco_guarda_alta()[quadro % braco_guarda_alta().size()])


## Desenha um braço (ombro, cotovelo, punho) com a manga do personagem.
func desenhar_braco(original: Image, pose: Array) -> Image:
	var img: Image = original.duplicate()
	var ombro: Vector2 = pose[0]
	var cotovelo: Vector2 = pose[1]
	var pulso: Vector2 = pose[2]
	var cores: Array[Color] = paleta_manga()
	var x0: int = int(minf(minf(ombro.x, cotovelo.x), pulso.x)) - 5
	var x1: int = int(maxf(maxf(ombro.x, cotovelo.x), pulso.x)) + 5
	var y0: int = int(minf(minf(ombro.y, cotovelo.y), pulso.y)) - 5
	var y1: int = int(maxf(maxf(ombro.y, cotovelo.y), pulso.y)) + 5
	for y in range(maxi(0, y0), mini(img.get_height(), y1)):
		for x in range(maxi(0, x0), mini(img.get_width(), x1)):
			var ponto := Vector2(x, y)
			if not (_perto(ponto, ombro, cotovelo, 3.4) or _perto(ponto, cotovelo, pulso, 2.9)):
				continue
			var tinta: Color = cores[0]
			if _perto(ponto, ombro, cotovelo, 2.4) or _perto(ponto, cotovelo, pulso, 1.9):
				tinta = cores[1]
			if _perto(ponto, ombro, cotovelo, 1.4) or _perto(ponto, cotovelo, pulso, 0.9):
				tinta = cores[2]
			if _perto(ponto, cotovelo, pulso, 1.9) and ponto.distance_squared_to(pulso) <= 7.0:
				tinta = cores[3]
			img.set_pixel(x, y, tinta)
	return img


## Recorta a mão fechada do próprio sprite do personagem (ou null se não houver).
func luva() -> Image:
	if quadro_da_luva().is_empty() or recorte_luva().size == Vector2i.ZERO:
		return null
	var caminho: String = "res://sprites/%s/%s.png" % [id_sprite(), quadro_da_luva()]
	if not ResourceLoader.exists(caminho):
		return null
	var tex: Texture2D = load(caminho)
	var img: Image = tex.get_image() if tex != null else null
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_region(recorte_luva())


static func _perto(p: Vector2, inicio: Vector2, fim: Vector2, raio: float) -> bool:
	return p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, inicio, fim)) <= raio * raio
