extends RefCounted

const TONS := {
	&"madeira": ["6d4736", "9b674b", "ac7956"],
	&"pedra":   ["63636a", "808087", "9999a0"],
	&"tecido":  ["425978", "526d91", "637fa2"],
	&"tijolo":  ["76635d", "ad6654", "bf7761"],
}
var texturas := {}
var materiais := {}
var atlas: Image

func textura(tipo: StringName) -> Texture2D:
	if texturas.has(tipo):
		return texturas[tipo]
	var cores: Array = TONS[tipo]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for y in 16:
		for x in 16:
			var i := 1
			match tipo:
				&"madeira":
					if y % 8 == 0 or (x + y * 3) % 13 == 0:
						i = 0
					elif y % 4 == 1 and x % 7 < 4:
						i = 2
				&"pedra":
					i = rng.randi_range(0, 2) if x % 3 == 0 or y % 4 == 0 else 1
				&"tecido":
					i = (x % 2) + (y % 2)
				&"tijolo":
					var junta := (x + 4 * floori(y / 4.0)) % 8 == 0
					if y % 4 == 0 or junta:
						i = 0
					elif y % 4 == 1:
						i = 2
			img.set_pixel(x, y, Color(cores[i]))
	texturas[tipo] = ImageTexture.create_from_image(img)
	return texturas[tipo]

# O PNG ou a textura procedural é a chave. A cor inclui o alfa real do vidro.
func material(tex: Texture2D, tom := Color.WHITE) -> StandardMaterial3D:
	if not materiais.has(tex):
		materiais[tex] = {}
	var variantes: Dictionary = materiais[tex]
	if not variantes.has(tom):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.albedo_color = tom
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.texture_repeat = true
		m.uv1_triplanar = true
		m.roughness = 1.0
		if tom.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		variantes[tom] = m
	return variantes[tom]

# main.tex() codifica o índice no alfa. Só see_through() usa alfa de opacidade.
func legado(c: Color, vidro: bool) -> StandardMaterial3D:
	if vidro or c.a >= 0.99:
		return material(null, c)
	var id := roundi(c.a * 32.0) - 1
	if not texturas.has(id):
		if atlas == null and ResourceLoader.exists("res://texturas/atlas.png"):
			var folha := load("res://texturas/atlas.png") as Texture2D
			atlas = folha.get_image() if folha else null
			if atlas != null and atlas.is_compressed() and atlas.decompress() != OK:
				atlas = null
		var uv := Vector2i(id % 4, floori(id / 4.0)) * 64
		var regiao := Rect2i(uv, Vector2i(64, 64))
		if atlas != null and Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(regiao):
			texturas[id] = ImageTexture.create_from_image(atlas.get_region(regiao))
		else:
			texturas[id] = null
	var m := material(texturas[id], Color(c.r, c.g, c.b, 1.0))
	if texturas[id] != null:
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.5
	return m
