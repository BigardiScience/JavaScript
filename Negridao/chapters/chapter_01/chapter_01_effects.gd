class_name Chapter01Effects extends RefCounted
## Efeitos cênicos da reunião e do esgoto.
const W := preload("res://world.gd")

## Constrói o mapa holográfico de Tokyo.
static func hologram() -> Dictionary:
	var d: Dictionary[Vector3i, Color] = {}
	var cyan := Color(.3, .9, 1, .55)
	var dim := Color(.2, .6, 1, .35)
	for x in 44:
		for z in 26:
			var ex := (x - 22.0) / 22.0
			var ez := (z - 13.0) / 13.0
			var r := ex * ex + ez * ez
			if r > 1.0:
				continue
			d[Vector3i(x, 0, z)] = dim
			var h := W.hash3(x, 1, z)
			if (x % 3 != 0 and z % 3 != 0) and h > 0.35:
				# FIX: mantém a altura do holograma no volume original de 44 × 6 × 26.
				var hh := clampi(1 + int(h * 4.0 * (1.2 - r)), 1, 5)
				for y in range(1, hh + 1):
					d[Vector3i(x, y, z)] = cyan
			if absf(r - 0.85) < 0.06:
				for y in range(1, 5):
					d[Vector3i(x, y, z)] = Color(1, .3, .4, .45)
	for x in 44:
		var zz := 13 + int(sin(x * 0.3) * 4.0)
		d[Vector3i(x, 1, zz)] = Color(.4, .7, 1, .6)
	for y in range(1, 4):
		d[Vector3i(22, y, 13)] = Color(1, .2, .2, .9)
	return d

## Alterna o machado de Hajimi.
static func show_axe(actor: Actor, on: bool) -> void:
	if not is_instance_valid(actor):
		return
	Game.runtime.restyle(actor, Chapter01Cast.p_hajimi_axe(on))
	Game.runtime.show_weapon(actor, on)

## Anima a morte roteirizada de uma praga.
static func kill_rat(r: Actor) -> void:
	# FIX: o tween é cancelado automaticamente quando o rato sai da árvore.
	if not is_instance_valid(r) or not r.is_inside_tree():
		return
	r.dead = true
	r.state = "dying"
	r.st_t = 1.2
	var tw = r.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(r, "fade", 0.0, 0.9)
	tw.tween_callback(r.hide)

## Posiciona as manchas da cena no chão.
static func blood(pos: Vector3) -> void:
	# FIX: não converte NaN/INF em células nem escreve em uma malha ausente.
	if not pos.is_finite() or not is_instance_valid(Game.runtime):
		return
	var d: Dictionary[Vector3i, Color] = {}
	for i in 14:
		var ox := int(round((W.hash3(i, 2, int(pos.x)) - 0.5) * 10.0))
		var oz := int(round((W.hash3(i, 9, int(pos.z)) - 0.5) * 10.0))
		d[Vector3i(ox, 0, oz)] = Color(.45, .03, .05)
	var n = Game.runtime.spawn_cells(d, 0.25)
	if is_instance_valid(n):
		n.position = Vector3(pos.x, 0.0, pos.z)
