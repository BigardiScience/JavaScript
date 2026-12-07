class_name RpgTatsuyaSemBainha extends RefCounted
## Recorte nos quadros originais de 118 × 85. Os demais equipamentos continuam
## usando os quadros originais. No dorso, os pixels ocultos são reconstruídos
## com tecido da mesma linha para que a capa mantenha a silhueta.

const ATAQUE_X := [63, 68, 69, 65]


## Obtém o quadro visual correspondente à pose solicitada.
static func quadro(nome: String, original: Image) -> Image:
	var img: Image = original.duplicate()
	if nome.begins_with("costas"):
		var passo: int = int(nome.get_slice("_", 2))
		var deslocamento: Vector2 = Vector2(0, -2) if passo >= 2 else Vector2.ZERO
		var cabo: Vector2 = Vector2(75, 27) + deslocamento
		var ponta: Vector2 = Vector2(44, 67) + deslocamento
		var recorte: PackedVector2Array = PackedVector2Array([
			Vector2(62, 38), Vector2(70, 38), Vector2(73, 43),
			Vector2(51, 70), Vector2(40, 70), Vector2(40, 64),
			Vector2(47, 58), Vector2(53, 49),
		])
		for y in range(20, 71):
			for x in range(38, 81):
				var p: Vector2 = Vector2(x, y)
				var na_lamina: bool = perto_da_linha(p, cabo, ponta, 4.5) or Geometry2D.is_point_in_polygon(p - deslocamento, recorte)
				var na_guarda: bool = perto_da_linha(p, Vector2(60, 35) + deslocamento, Vector2(73, 44) + deslocamento, 2.2)
				if not (na_lamina or na_guarda) or original.get_pixel(x, y).a == 0.0:
					continue
				var dentro_do_corpo: bool = y >= 35 + int(deslocamento.y) and x >= (48 if y < 57 else 47) and x <= 68
				var tinta: Color = Color.TRANSPARENT
				if dentro_do_corpo:
					var fonte: int = clampi(x + (7 if y >= 47 else -7), 48, 67)
					tinta = original.get_pixel(fonte, y)
					if tinta.a < 0.5 or (perto_da_linha(Vector2(fonte, y), cabo, ponta, 5.0) or Geometry2D.is_point_in_polygon(Vector2(fonte, y) - deslocamento, recorte)):
						tinta = Color("#343d55") if y < 51 else Color("#687994")
				img.set_pixel(x, y, tinta)
		return img

	var inicio: Vector2
	var fim: Vector2
	var largura: float = 3.0
	if nome.begins_with("frente"):
		inicio = Vector2(40, 25)
		fim = Vector2(49, 39)
		if nome.begins_with("frente_aparar"):
			var numero: int = int(nome.get_slice("_", 2))
			inicio += Vector2(-1 if numero < 4 else 0, 2)
			fim += Vector2(-1 if numero < 4 else 0, 2)
	elif nome.begins_with("lado_ataque"):
		var numero: int = int(nome.get_slice("_", 2)) - 1
		inicio = [Vector2(29, 27), Vector2(26, 25), Vector2(33, 29), Vector2(31, 29)][numero]
		fim = inicio + Vector2(8, 11)
		var corte: int = ATAQUE_X[numero]
		img.fill_rect(Rect2i(corte, 0, img.get_width() - corte, img.get_height()), Color.TRANSPARENT)
	elif nome.begins_with("lado"):
		match nome:
			"lado_dano": inicio = Vector2(35, 31)
			"lado_esquiva": inicio = Vector2(44, 40)
			"lado_magia": inicio = Vector2(26, 22)
			"lado_morte": inicio = Vector2(53, 61)
			"lado_vitoria": inicio = Vector2(40, 34)
			_: inicio = Vector2(40, 20)
		fim = inicio + Vector2(8, 12)
	else:
		return img
	for y in range(maxi(0, int(inicio.y) - 5), mini(img.get_height(), int(fim.y) + 5)):
		for x in range(maxi(0, int(inicio.x) - 5), mini(img.get_width(), int(fim.x) + 6)):
			var p: Vector2 = Vector2(x, y)
			var guarda: bool = nome.begins_with("frente") and perto_da_linha(p, fim + Vector2(-5, 2), fim + Vector2(1, -4), 1.5)
			if perto_da_linha(p, inicio, fim, largura) or guarda:
				img.set_pixel(x, y, Color.TRANSPARENT)
	return img


## Verifica a proximidade do pixel à linha de recorte.
static func perto_da_linha(p: Vector2, inicio: Vector2, fim: Vector2, raio: float) -> bool:
	return p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, inicio, fim)) <= raio * raio
