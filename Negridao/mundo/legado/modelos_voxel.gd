extends RefCounted
## Negridão - ferramentas de voxel: malhas e modelos de personagens.

# cada face do cubo: normal, eixo u, eixo v, deslocamento do canto
const FACES := [
	[Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0)],
	[Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(0, 0, 0)],
	[Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 1, 0)],
	[Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, 0)],
	[Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)],
	[Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 0)],
]
const AOV := [0.5, 0.68, 0.84, 1.0]


class MB:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func quad(p: Array, nor: Vector3, col: Color, ao: Array) -> void:
		var b := v.size()
		for k in 4:
			v.append(p[k])
			n.append(nor)
			var a: float = ao[k]
			c.append(Color(col.r * a, col.g * a, col.b * a, col.a))
		var order: Array
		if float(ao[0]) + float(ao[2]) >= float(ao[1]) + float(ao[3]):
			order = [0, 1, 2, 0, 2, 3]
		else:
			order = [1, 2, 3, 1, 3, 0]
		for o in order:
			i.append(b + o)

	func mesh() -> ArrayMesh:
		if v.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## Produz uma amostra determinística a partir de três inteiros.
static func hash3(x: int, y: int, z: int) -> float:
	var h := (x * 374761393 + y * 668265263 + z * 1440662683) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0


## Malha de um conjunto de voxels (Vector3i -> Color), com sombra suave nos cantos.
## occ: voxels que escondem faces e fazem sombra (por padrão, os próprios).
static func mesh(cells: Dictionary, vs: float, pivot := Vector3.ZERO, jitter := 0.0, occ: Variant = null) -> ArrayMesh:
	var solid: Dictionary = cells if occ == null else occ
	var mb := MB.new()
	for key in cells:
		var p: Vector3i = key
		var col: Color = cells[key]
		if jitter > 0.0 and col.a > 0.99:
			var j := 1.0 + jitter * (hash3(p.x, p.y, p.z) * 2.0 - 1.0)
			col = Color(col.r * j, col.g * j, col.b * j, col.a)
		for fi in 6:
			var f: Array = FACES[fi]
			var nn: Vector3i = f[0]
			var u: Vector3i = f[1]
			var w: Vector3i = f[2]
			var o: Vector3i = f[3]
			var a := p + nn
			if solid.has(a):
				continue
			var ao := [1.0, 1.0, 1.0, 1.0]
			for k in 4:
				var du := 1 if (k == 1 or k == 2) else -1
				var dw := 1 if k >= 2 else -1
				var s1 := 1 if solid.has(a + u * du) else 0
				var s2 := 1 if solid.has(a + w * dw) else 0
				var cr := 1 if solid.has(a + u * du + w * dw) else 0
				ao[k] = AOV[0 if (s1 == 1 and s2 == 1) else 3 - s1 - s2 - cr]
			var base := (Vector3(p + o) - pivot) * vs
			var uf := Vector3(u) * vs
			var wf := Vector3(w) * vs
			mb.quad([base, base + uf, base + uf + wf, base + wf], Vector3(nn), col, ao)
	return mb.mesh()


## Preenche células inteiras em uma caixa com limite superior exclusivo.
static func pb(d: Dictionary, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, c: Color) -> void:
	for y in range(y0, y1):
		for z in range(z0, z1):
			for x in range(x0, x1):
				d[Vector3i(x, y, z)] = c


## Humanoide em voxels. Frente = +z. Devolve [[nome, voxels, pivô], ...].
static func human(o: Dictionary) -> Array:
	var skin: Color = o.get("skin", Color(.97, .77, .6))
	var hair: Color = o.get("hair", Color(.22, .16, .12))
	var hair2: Color = o.get("hair2", hair)
	var style: String = o.get("style", "curto")
	var top: Color = o.get("top", Color(.85, .85, .85))
	var trim: Color = o.get("trim", top)
	var sleeve: Color = o.get("sleeve", top)
	var pants: Color = o.get("pants", Color(.25, .27, .33))
	var boots: Color = o.get("boots", Color(.2, .14, .1))
	var hands: Color = o.get("gloves", skin)
	var eyes: Color = o.get("eyes", Color(.1, .1, .16))
	var extras: Array = o.get("extras", [])

	var leg_l := {}
	pb(leg_l, -2, 0, -1, 0, 4, 1, pants)
	pb(leg_l, -2, 0, -1, 0, 1, 1, boots)
	pb(leg_l, -2, 0, 1, 0, 1, 2, boots)
	var leg_r := {}
	pb(leg_r, 0, 0, -1, 2, 4, 1, pants)
	pb(leg_r, 0, 0, -1, 2, 1, 1, boots)
	pb(leg_r, 0, 0, 1, 2, 1, 2, boots)

	var torso := {}
	pb(torso, -3, 4, -2, 3, 9, 2, top)
	pb(torso, -3, 8, -2, 3, 9, 2, trim)
	pb(torso, -1, 7, 1, 1, 9, 2, trim)
	if o.has("coat"):
		var coat: Color = o["coat"]
		pb(torso, -3, 4, -2, 3, 9, 2, coat)
		pb(torso, -1, 4, 1, 1, 9, 2, top)
		pb(torso, -3, 2, -2, 3, 4, -1, coat)
	if o.has("belt"):
		pb(torso, -3, 4, -2, 3, 5, 2, o["belt"])

	var arm_l := {}
	pb(arm_l, -5, 4, -1, -3, 9, 1, sleeve)
	pb(arm_l, -5, 4, -1, -3, 6, 1, hands)
	var arm_r := {}
	pb(arm_r, 3, 4, -1, 5, 9, 1, sleeve)
	pb(arm_r, 3, 4, -1, 5, 6, 1, hands)
	if extras.has("luvas_prata"):
		arm_l[Vector3i(-5, 5, 0)] = Color(.8, .82, .86)
		arm_r[Vector3i(4, 5, 0)] = Color(.8, .82, .86)

	var head := {}
	pb(head, -4, 9, -3, 4, 16, 3, skin)
	if style != "careca":
		pb(head, -4, 14, -3, 4, 16, 3, hair)
		pb(head, -4, 10, -3, 4, 16, -2, hair)
		pb(head, -4, 12, -3, -3, 16, 3, hair)
		pb(head, 3, 12, -3, 4, 16, 3, hair)
		pb(head, -4, 10, -3, -3, 12, 0, hair)
		pb(head, 3, 10, -3, 4, 12, 0, hair)
		for fx in [-4, -3, 0, 2, 3]:
			head[Vector3i(fx, 13, 2)] = hair
	match style:
		"longo":
			pb(head, -4, 5, -4, 4, 16, -3, hair)
			pb(head, -4, 9, -3, -3, 12, 2, hair)
			pb(head, 3, 9, -3, 4, 12, 2, hair)
		"espetado":
			for sp in [[-4, -2], [-2, 0], [0, -2], [2, 0], [-3, 1], [1, 1]]:
				head[Vector3i(sp[0], 16, sp[1])] = hair
			head[Vector3i(-2, 17, -1)] = hair
			head[Vector3i(1, 17, 0)] = hair
			head[Vector3i(-1, 13, 2)] = hair
			head[Vector3i(1, 13, 2)] = hair2
			for y in range(13, 17):
				if head.has(Vector3i(-2, y, 2)) or y >= 14:
					head[Vector3i(-2, y, 1)] = hair2
			pb(head, 1, 14, -3, 2, 16, 3, hair2)
		"rabo":
			pb(head, -1, 8, -5, 1, 13, -4, hair)
		"coque":
			pb(head, -2, 15, -4, 2, 17, -2, hair)
	# olhos
	pb(head, -2, 11, 2, -1, 13, 3, Color(.1, .1, .16))
	pb(head, 1, 11, 2, 2, 13, 3, Color(.1, .1, .16))
	head[Vector3i(-2, 11, 2)] = eyes
	head[Vector3i(1, 11, 2)] = eyes
	head[Vector3i(-3, 10, 2)] = skin.darkened(0.06)
	head[Vector3i(2, 10, 2)] = skin.darkened(0.06)

	if extras.has("cicatriz"):
		var sc := Color(.68, .38, .34)
		for p in [Vector3i(2, 13, 2), Vector3i(2, 12, 2), Vector3i(2, 11, 2), Vector3i(1, 10, 2), Vector3i(0, 9, 2)]:
			head[p] = sc
	if o.has("barba"):
		var bc: Color = o["barba"]
		pb(head, -3, 9, 2, 3, 10, 3, bc)
		head[Vector3i(-3, 10, 2)] = bc
		head[Vector3i(2, 10, 2)] = bc
		pb(head, -4, 9, -1, -3, 11, 2, bc)
		pb(head, 3, 9, -1, 4, 11, 2, bc)
	if extras.has("oculos"):
		var gc := Color(.15, .15, .18)
		pb(head, -3, 13, 3, 3, 14, 4, gc)
		for x in [-3, -1, 0, 2]:
			pb(head, x, 11, 3, x + 1, 13, 4, gc)
	if extras.has("fone"):
		head[Vector3i(4, 11, 0)] = Color(.12, .12, .14)
		head[Vector3i(4, 11, -1)] = Color(.12, .12, .14)
		head[Vector3i(4, 12, 0)] = Color(.3, .8, .4)
	if extras.has("touca"):
		pb(head, -4, 14, -3, 4, 16, 3, Color(.95, .97, 1))
	if extras.has("bandagem"):
		pb(head, -4, 13, -3, 4, 14, 3, Color(.95, .95, .92))
		head[Vector3i(-1, 13, 2)] = Color(.75, .15, .15)
	if extras.has("espada_costas"):
		pb(torso, 2, 2, -3, 3, 12, -2, Color(.75, .78, .82))
		pb(torso, 2, 12, -3, 3, 15, -2, Color(.18, .2, .3))
		pb(torso, 1, 11, -3, 4, 12, -2, Color(.25, .75, .8))
	if extras.has("machado_costas"):
		pb(torso, -2, 2, -3, -1, 14, -2, Color(.4, .26, .15))
		pb(torso, -4, 10, -3, -1, 14, -2, Color(.6, .62, .66))

	var parts := [
		["leg_l", leg_l, Vector3(0, 4, 0)],
		["leg_r", leg_r, Vector3(0, 4, 0)],
		["torso", torso, Vector3(0, 4, 0)],
		["arm_l", arm_l, Vector3(0, 8.5, 0)],
		["arm_r", arm_r, Vector3(0, 8.5, 0)],
		["head", head, Vector3(0, 9, 0)],
	]
	var weapon: String = o.get("weapon", "")
	if weapon == "espada":
		var wd := {}
		pb(wd, 4, 4, -1, 5, 5, 1, Color(.18, .2, .3))
		pb(wd, 3, 4, 1, 6, 5, 2, Color(.25, .75, .8))
		pb(wd, 4, 4, 2, 5, 5, 12, Color(.78, .82, .88))
		pb(wd, 4, 5, 2, 5, 6, 11, Color(.95, .97, 1))
		parts.append(["weapon", wd, Vector3(0, 8.5, 0)])
	elif weapon == "machado":
		var wa := {}
		pb(wa, 4, 4, -1, 5, 5, 10, Color(.4, .26, .15))
		pb(wa, 4, 2, 7, 5, 8, 10, Color(.62, .64, .68))
		pb(wa, 4, 1, 8, 5, 9, 10, Color(.85, .87, .9))
		parts.append(["weapon", wa, Vector3(0, 8.5, 0)])
	return parts


## Praga: rato mutante gigante. Frente = +z.
static func rat() -> Array:
	var fur := Color(.42, .42, .44)
	var dark := Color(.3, .3, .32)
	var pink := Color(.85, .6, .62)
	var body := {}
	pb(body, -4, 2, -7, 4, 8, 5, fur)
	pb(body, -4, 2, -7, 4, 3, 5, Color(.55, .55, .55))
	pb(body, -3, 8, -6, 3, 9, 4, dark)
	for z in [-5, -2, 1]:
		pb(body, -1, 9, z, 1, 10, z + 1, dark)
	var head := {}
	pb(head, -3, 3, 5, 3, 8, 11, fur)
	pb(head, -2, 3, 11, 2, 6, 13, fur)
	pb(head, -1, 5, 12, 1, 6, 13, pink)
	pb(head, -1, 2, 12, 1, 3, 13, Color(.95, .93, .85))
	pb(head, -3, 6, 9, -2, 7, 10, Color(1, .1, .08))
	pb(head, 2, 6, 9, 3, 7, 10, Color(1, .1, .08))
	pb(head, -3, 8, 6, -1, 10, 8, pink)
	pb(head, 1, 8, 6, 3, 10, 8, pink)
	var tail := {}
	pb(tail, -1, 4, -17, 1, 5, -7, pink)
	var parts := [["body", body, Vector3(0, 3, 0)], ["head", head, Vector3(0, 5, 5)], ["tail", tail, Vector3(0, 4.5, -7)]]
	for leg in [["fl", -4, 2], ["fr", 2, 2], ["bl", -4, -6], ["br", 2, -6]]:
		var ld := {}
		pb(ld, leg[1], 0, leg[2], leg[1] + 2, 3, leg[2] + 2, dark)
		pb(ld, leg[1], 0, leg[2] + 2, leg[1] + 2, 1, leg[2] + 3, pink)
		parts.append([leg[0], ld, Vector3(0, 3, leg[2] + 1)])
	return parts


## Bloco irregular, usado para os meteoritos da tela de título.
static func rock(c1: Color, c2: Color, seed_v: int) -> Dictionary:
	var d := {}
	for y in range(-5, 6):
		for z in range(-5, 6):
			for x in range(-5, 6):
				var r := Vector3(x, y * 1.15, z).length() + hash3(x + seed_v, y, z) * 1.8
				if r < 5.2:
					d[Vector3i(x, y, z)] = c1 if hash3(x, y + seed_v, z) > 0.3 else c2
	return d
