class_name Chapter01Build extends LevelBuilder
## Geometria dos seis cenários e colocação dos seus atores.
const W := preload("res://world.gd")
var cast: Chapter01Cast
var npcs: NPCDirector

## Monta o cenário selecionado.
func build(scene_id: String) -> void:
	match scene_id:
		"sonho": build_sonho()
		"quarto": build_quarto()
		"recepcao": build_recepcao()
		"reuniao": build_reuniao()
		"rua": build_rua()
		"esgoto": build_esgoto()
		_: push_error("Cenário desconhecido: " + scene_id)

## Monta sonho.
func build_sonho() -> void:
	Game.runtime.new_level({"bg": Color(0, 0, 0), "amb": Color(.3, .35, .7), "amb_e": 0.25, "sun_e": 0.0, "lamp": true, "lamp_col": Color(.45, .55, 1), "lamp_e": 0.7,
		"floors": {".": Game.runtime.tex("rocha_aether", Color(.3, .3, .36))}, "wall": Color(.03, .03, .05), "wall_far": 0, "wall_near": 0, "zooms": [8.0, 11.0]})
	Game.runtime.carve(0, 0, 11, 19)
	Game.runtime.fill_tiles()
	for k in 26:
		var x := float(k * 37 % 11)
		var z := float(k * 53 % 19)
		var y := 1.0 + float(k % 4)
		Game.runtime.decor(x, y, z, x + 0.5, y + 0.5, z + 0.5, Color(.12, .1, .2))
	Game.runtime.see_through(5, 0, 1, 6, 6, 2, Color(1, 1, 1, .5))
	Game.runtime.add_light(Game.tile(5, 1.5, 1.5), Color(1, 1, 1), 2.5, 9.0)
	Game.runtime.place_player(Chapter01Cast.p_tatsuya(0), Game.tile(5, 16), PI)


## Monta quarto.
func build_quarto() -> void:
	# FIX: quarto reiniciado no checkpoint também reinicia seus objetos de uso local.
	for key in ["radio", "maquina", "viu_janela", "uniforme", "luvas"]:
		Flags.set_flag(cast.ID, key, false)
	Game.runtime.new_level({"bg": Color(.03, .03, .05), "amb": Color(.95, .88, .8), "amb_e": 0.5, "sun_e": 0.55,
		"floors": {".": Game.runtime.tex("madeira", Color(0.76, 0.76, 0.76)), "r": Game.runtime.tex("carpete", Color(.62, .66, .78)), "b": Game.runtime.tex("marmore", Color(.95, .97, 1)), "c": Game.runtime.tex("carpete", Color(0.6, 0.6, 0.6)), "k": Game.runtime.tex("carpete", Color(0.48, 0.48, 0.48)), "e": Game.runtime.tex("metal", Color(0.68, 0.68, 0.68))},
		"wall": Game.runtime.tex("reboco"), "wall_top": Color(.6, .56, .5), "wall_base": Game.runtime.tex("lambri", Color(0.52, 0.52, 0.52)), "wall_far": 7, "wall_near": 1, "zooms": [8.0, 10.0, 13.0]})
	Game.runtime.carve(0, 0, 12, 9)            # quarto
	Game.runtime.carve(3, 5, 9, 8, "r")        # tapete
	Game.runtime.carve(14, 0, 19, 6, "b")      # banheiro
	Game.runtime.carve(12, 2, 14, 4, "b")      # passagem pro banheiro
	Game.runtime.carve(-5, -7, -2, 16, "c")    # corredor
	Game.runtime.carve(-4, -7, -3, 16, "k")    # passadeira do corredor
	Game.runtime.carve(-2, 6, 0, 7, "c")       # porta do quarto
	Game.runtime.carve(-5, -9, -2, -7, "e")    # cabine do elevador
	Game.runtime.fill_tiles()
	var wood: Color = Game.runtime.tex("madeira", Color(0.44, 0.44, 0.44))
	var wood2: Color = Game.runtime.tex("madeira", Color(0.6, 0.6, 0.6))

	# ---------- quarto ----------
	# cama box de casal, colchão King Star azul
	Game.runtime.mundo.gerar_cama(Vector3(2.25, 0, 2))
	# criado-mudo, abajur e despertador
	Game.runtime.solid(0, 0, 0, 1, 1.0, 1.0, wood2)
	Game.runtime.detail(0.25, 0.5, 1.0, 0.75, 0.75, 1.25, Color(.3, .2, .12))
	Game.runtime.detail(0.25, 1.0, 0.25, 0.5, 1.25, 0.5, Color(.2, .2, .22))
	Game.runtime.detail(0.5, 1.0, 0.25, 0.75, 1.75, 0.5, Color(.75, .7, .6))
	Game.runtime.detail(0.25, 1.75, 0.0, 0.75, 2.0, 0.75, Color(1, .85, .55))
	var abajur = Game.runtime.add_light(Vector3(0.6, 2.0, 0.8), Color(1, .75, .45), 1.1, 4.5)
	abajur.shadow_enabled = true
	Game.runtime.flicker(abajur, 0.3)
	# estante de livros (parede esquerda)
	Game.runtime.solid(0, 0, 7.25, 0.75, 2.5, 9.0, wood)
	var book_cols := [Color(.6, .2, .2), Color(.2, .35, .55), Color(.75, .65, .3), Color(.25, .45, .3), Color(.5, .3, .5), Color(.8, .78, .72)]
	for row in 3:
		var y := 0.25 + row * 0.75
		Game.runtime.detail(0.75, y - 0.25, 7.25, 1.0, y, 9.0, wood2)
		for bi in 7:
			if (bi + row) % 4 == 3:
				continue
			var z := 7.25 + bi * 0.25
			Game.runtime.detail(0.75, y, z, 1.0, y + 0.5 - 0.25 * ((bi + row) % 2), z + 0.25, book_cols[(bi * 2 + row) % book_cols.size()])
	# calendário na parede
	Game.runtime.detail(0, 1.75, 4.25, 0.25, 2.5, 5.0, Color(.92, .9, .86))
	Game.runtime.detail(0, 2.25, 4.25, 0.25, 2.5, 5.0, Color(.7, .2, .2))
	# planta morta
	Game.runtime.solid(4, 0, 0.25, 4.5, 0.5, 0.75, Color(.55, .35, .25))
	Game.runtime.detail(4.0, 0.5, 0.25, 4.5, 1.0, 0.75, Color(.42, .38, .2))
	Game.runtime.detail(4.25, 1.0, 0.25, 4.5, 1.5, 0.5, Color(.35, .3, .18))
	# janela com vista para a nova Tokyo
	Game.runtime.clear_box(5, 0.5, -1, 7.5, 3.0, 0)
	Game.runtime.see_through(5, 0.5, -1, 7.5, 3.0, -0.5, Color(.6, .8, 1, .35))
	Game.runtime.decor(4.5, 0, -2.5, 8, 4.0, -2, Color(.5, .66, .86))
	Game.runtime.decor(4.5, 3.0, -2.5, 8, 3.5, -2, Color(.4, .9, .95))
	Game.runtime.decor(5.0, 0, -2.0, 5.5, 2.0, -1.5, Color(.3, .34, .45))
	Game.runtime.decor(5.5, 0, -2.0, 6.0, 2.5, -1.5, Color(.36, .4, .52))
	Game.runtime.decor(6.0, 0, -2.0, 6.5, 1.5, -1.5, Color(.28, .3, .4))
	Game.runtime.decor(6.5, 0, -2.0, 7.0, 3.0, -1.5, Color(.34, .38, .5))
	Game.runtime.decor(7.0, 0, -2.0, 7.5, 1.0, -1.5, Color(.3, .32, .42))
	for wy in [0.75, 1.25, 1.75]:
		Game.runtime.detail(5.5, wy, -1.5, 5.75, wy + 0.25, -1.25, Color(1, .85, .5))
	Game.runtime.detail(6.5, 2.25, -1.5, 6.75, 2.5, -1.25, Color(1, .85, .5))
	Game.runtime.detail(4.75, 0.25, 0, 7.75, 0.5, 0.5, Color(.9, .88, .84))
	Game.runtime.detail(6.125, 0.5, -0.5, 6.375, 3.0, -0.25, Color(.9, .88, .84))
	Game.runtime.detail(4.25, 0.25, 0, 4.75, 3.25, 0.25, Color(.55, .28, .28))
	Game.runtime.detail(7.75, 0.25, 0, 8.25, 3.25, 0.25, Color(.55, .28, .28))
	Game.runtime.detail(4.0, 3.25, 0, 8.5, 3.5, 0.25, Color(.25, .2, .18))
	Game.runtime.add_light(Vector3(6.25, 1.8, 1.2), Color(.75, .88, 1), 1.0, 6.0)
	Game.runtime.light_beam(Vector3(5.0, 2.9, 0.1), Vector3(7.5, 2.9, 0.1), Vector3(1.0, -2.9, 3.6), Color(1, .93, .8), 0.2)
	Game.runtime.dust(Vector3(6.8, 1.5, 2.0), Vector3(3.2, 2.6, 3.2))
	# cômoda rústica branca, com as luvas em cima
	Game.runtime.solid(8.5, 0, 0, 11, 1.5, 1.0, Color(.92, .9, .84))
	for dy in [0.25, 0.75]:
		Game.runtime.detail(8.75, dy, 1.0, 10.75, dy + 0.25, 1.25, Color(.74, .7, .62))
		Game.runtime.detail(9.5, dy, 1.25, 10.0, dy + 0.25, 1.5, Color(.35, .3, .25))
	var gl := {}
	Game.runtime.fine_box(gl, 9.0, 1.5, 0.25, 9.5, 1.75, 0.75, Color(.07, .07, .09))
	Game.runtime.fine_box(gl, 9.75, 1.5, 0.25, 10.25, 1.75, 0.75, Color(.07, .07, .09))
	Game.runtime.fine_box(gl, 9.0, 1.5, 0.5, 9.25, 1.75, 0.75, Color(.6, .6, .65))
	Game.runtime.fine_box(gl, 9.75, 1.5, 0.5, 10.0, 1.75, 0.75, Color(.6, .6, .65))
	Game.runtime.detail(10.5, 1.5, 0.25, 10.75, 2.0, 0.5, Color(.4, .3, .2))
	Game.runtime.detail(10.25, 1.5, 0.25, 10.75, 2.0, 0.375, Color(.4, .3, .2))
	Game.runtime.detail(10.75, 0, 0.75, 11.0, 0.25, 1.0, Color(.2, .14, .08))
	# buraco do rato na parede
	Game.runtime.detail(11.25, 0, 0, 11.75, 0.25, 0.25, Color(.04, .03, .03))
	# cabideiro com cachecol
	Game.runtime.detail(11.5, 0, 0.5, 11.75, 2.5, 0.75, wood)
	Game.runtime.detail(11.25, 0, 0.25, 12.0, 0.25, 1.0, wood)
	Game.runtime.detail(11.25, 2.25, 0.5, 12.0, 2.5, 0.75, wood)
	Game.runtime.detail(11.25, 1.5, 0.75, 11.75, 2.25, 1.0, Color(.2, .55, .6))
	# escrivaninha com rádio e copos de lámen
	Game.runtime.mundo.gerar_mesa(Vector3(11.25, 0, 6.25))
	Game.runtime.detail(11.0, 1.0, 5.5, 11.75, 1.5, 6.25, Color(.2, .2, .22))
	Game.runtime.detail(11.0, 1.25, 6.25, 11.25, 1.5, 6.5, Color(1, .6, .2))
	Game.runtime.detail(11.5, 1.5, 5.5, 11.75, 2.25, 5.75, Color(.5, .5, .55))
	Game.runtime.detail(10.75, 1.0, 6.75, 11.0, 1.25, 7.0, Color(.95, .9, .8))
	Game.runtime.detail(11.25, 1.0, 7.0, 11.5, 1.25, 7.25, Color(.9, .3, .25))
	Game.runtime.solid(9.5, 0, 6, 10, 0.5, 6.5, wood)
	Game.runtime.detail(9.25, 0.5, 6.0, 9.5, 1.5, 6.5, wood)
	# lixeira
	Game.runtime.solid(9.5, 0, 8.0, 10.0, 0.5, 8.5, Color(.45, .47, .5))
	Game.runtime.detail(9.75, 0.5, 8.0, 10.0, 0.75, 8.25, Color(.85, .8, .7))
	# porta do quarto (abre pro corredor)
	Game.runtime.door("quarto", -1, 0, 6, -0.5, 3.0, 7, Color(.36, .24, .16), "some")
	Game.runtime.decor(-1, 3.0, 6, 0, 3.5, 7, Color(.6, .56, .5))
	Game.runtime.detail(-0.5, 1.25, 6.75, -0.25, 1.5, 7.0, Color(.85, .75, .4))

	# ---------- banheiro ----------
	Game.runtime.solid(14.5, 0, 0, 15.75, 1.0, 0.75, Color(.93, .94, .95))
	Game.runtime.detail(14.75, 1.0, 0.25, 15.5, 1.25, 0.75, Color(.75, .8, .85))
	Game.runtime.detail(15.0, 1.25, 0, 15.25, 1.5, 0.25, Color(.7, .72, .75))
	Game.runtime.detail(14.5, 1.5, 0, 15.75, 2.75, 0.25, Color(.45, .38, .3))
	Game.runtime.detail(14.75, 1.75, 0.0, 15.5, 2.5, 0.25, Color(.72, .84, .92))
	Game.runtime.solid(16.25, 0, 0, 17.0, 0.5, 1.0, Color(.93, .94, .95))
	Game.runtime.detail(16.25, 0.5, 0, 17.0, 1.25, 0.25, Color(.88, .9, .92))
	Game.runtime.see_through(17.5, 0, 1.5, 19.0, 2.5, 2.0, Color(.7, .85, .95, .3))
	Game.runtime.detail(18.25, 2.5, 0, 18.75, 2.75, 0.5, Color(.7, .72, .75))
	Game.runtime.detail(18.5, 1.0, 0, 18.75, 2.5, 0.25, Color(.6, .62, .65))
	Game.runtime.detail(17.5, 0, 0, 19.0, 0.25, 1.5, Color(.68, .74, .78))
	Game.runtime.detail(14.0, 1.5, 4.5, 14.25, 1.75, 5.75, Color(.6, .62, .65))
	Game.runtime.detail(14.0, 0.75, 4.75, 14.25, 1.5, 5.5, Color(.25, .55, .6))
	Game.runtime.detail(15.0, 0, 2.5, 16.5, 0.25, 3.5, Color(.3, .5, .55))
	var luz_bwc = Game.runtime.add_light(Vector3(16.5, 2.6, 2.5), Color(.85, .95, 1), 1.0, 5.5)
	Game.runtime.flicker(luz_bwc, 0.8)

	# ---------- corredor ----------
	Game.runtime.detail(-5, 1.0, -7, -4.75, 1.25, 16, Color(.3, .2, .14))
	var doors_c := [[-4.0, "301"], [1.0, "302"], [9.5, "304"], [13.0, "305"]]
	for dc in doors_c:
		var z: float = dc[0]
		Game.runtime.detail(-5, 0, z, -4.75, 2.75, z + 1.25, Color(.34, .22, .15))
		Game.runtime.detail(-4.75, 1.25, z + 1.0, -4.5, 1.5, z + 1.25, Color(.85, .75, .4))
		var lbl = Game.runtime.sign_text(Vector3(-4.7, 2.3, z + 0.62), str(dc[1]), Color(1, .85, .55), 28)
		lbl.rotation.y = PI / 2
	# máquina de bebidas
	Game.runtime.solid(-5, 0, 4, -4.25, 2.5, 5.25, Color(.62, .2, .2))
	Game.runtime.detail(-4.25, 1.25, 4.25, -4.0, 2.25, 5.0, Color(.55, .85, .95))
	Game.runtime.detail(-4.25, 0.25, 4.25, -4.0, 0.75, 5.0, Color(.1, .1, .12))
	var luz_maq = Game.runtime.add_light(Vector3(-3.6, 1.8, 4.6), Color(.5, .9, 1), 0.8, 3.0)
	Game.runtime.flicker(luz_maq, 0.9)
	# janela do corredor com vista da barreira
	Game.runtime.clear_box(-6, 0.5, 6.5, -5, 3.0, 8.5)
	Game.runtime.see_through(-6, 0.5, 6.5, -5.5, 3.0, 8.5, Color(.6, .8, 1, .35))
	Game.runtime.decor(-7.5, 0, 6, -7, 4.0, 9, Color(.45, .6, .82))
	Game.runtime.decor(-7.0, 0, 6.5, -6.5, 1.5, 7.5, Color(.3, .34, .45))
	Game.runtime.decor(-7.0, 0, 7.5, -6.5, 2.5, 8.5, Color(.34, .38, .5))
	Game.runtime.decor(-7.5, 3.0, 6, -7, 3.5, 9, Color(.4, .9, .95))
	Game.runtime.light_beam(Vector3(-5.0, 2.9, 6.5), Vector3(-5.0, 2.9, 8.5), Vector3(2.4, -2.9, 0.8), Color(.8, .92, 1), 0.16)
	Game.runtime.dust(Vector3(-3.6, 1.4, 7.6), Vector3(2.6, 2.4, 2.4), Color(.9, .95, 1, .6), 25)
	# arandelas
	for sz in [-4.5, 2.5, 8.75, 14.5]:
		Game.runtime.detail(-5, 2.25, sz, -4.75, 2.75, sz + 0.5, Color(1, .82, .55))
		var sl = Game.runtime.add_light(Vector3(-4.4, 2.5, sz + 0.25), Color(1, .78, .5), 0.9, 4.5)
		if sz == 2.5 or sz == 14.5:
			Game.runtime.flicker(sl, 0.7)
	# carrinho da camareira
	Game.runtime.solid(-5, 0, 10.75, -4.25, 1.25, 12.25, Color(.62, .64, .66))
	Game.runtime.detail(-4.75, 1.25, 11.0, -4.5, 1.5, 11.5, Color(.95, .95, .95))
	Game.runtime.detail(-4.75, 1.25, 11.5, -4.5, 1.75, 12.0, Color(.8, .9, .95))
	# vaso de planta no fim do corredor
	Game.runtime.solid(-5, 0, 15, -4.5, 0.5, 15.5, Color(.55, .35, .25))
	Game.runtime.detail(-5, 0.5, 15, -4.5, 1.5, 15.5, Color(.3, .5, .3))
	# elevador
	var steel: Color = Game.runtime.tex("metal", Color(.95, .95, 1))
	Game.runtime.solid(-5, 0, -7, -4.5, 3.0, -6.5, Color(.5, .52, .56))
	Game.runtime.solid(-2.5, 0, -7, -2, 3.0, -6.5, Color(.5, .52, .56))
	Game.runtime.decor(-5, 3.0, -7, -2, 3.5, -6.5, Color(.5, .52, .56))
	Game.runtime.door("elev_e", -4.5, 0, -7, -3.5, 3.0, -6.5, steel, "esq")
	Game.runtime.door("elev_d", -3.5, 0, -7, -2.5, 3.0, -6.5, steel, "dir")
	Game.runtime.detail(-2.5, 1.25, -6.5, -2.25, 1.5, -6.25, Color(1, .6, .2))
	var ind = Game.runtime.sign_text(Vector3(-3.5, 3.25, -6.4), "3", Color(1, .7, .3), 28)
	ind.outline_size = 4
	Game.runtime.add_light(Vector3(-3.5, 2.5, -8.0), Color(.9, .95, 1), 0.8, 3.5)

	# ---------- personagens e bichos ----------
	var tz = Game.runtime.place_player(Chapter01Cast.p_tatsuya(0), Vector3(2.25, 1.0, 2.7), 0.0)
	tz.pose = "lie"
	tz.feet = 1.0
	cast.hajimi = Game.runtime.spawn(Chapter01Cast.p_hajimi(), Game.tile(5, 3), -PI / 2)
	var camareira = npcs.spawn("fumiko", Game.tile(-4, 12.5), PI / 2)
	npcs.talkable(camareira, "fumiko", 1.3)
	var hospede = npcs.spawn("kenji", Game.tile(-3, 0), 0.0, Rect2(-4.6, -4.5, 1.4, 18))
	npcs.talkable(hospede, "kenji")
	Game.runtime.critter("barata", Rect2(8.4, 1.1, 2.8, 0.7), 3)
	Game.runtime.critter("barata", Rect2(17.0, 4.3, 1.6, 1.2), 2)
	Game.runtime.critter("rato", Rect2(10.9, 1.3, 0.9, 1.0), 1, Vector3(11.5, 0, 0.1))
	cast.gloves_mesh = gl


## Posições de câmera para o teste visual do quarto.
func fotos_quarto() -> Array:
	return [["janela", Game.tile(6, 3), PI], ["banheiro", Game.tile(16, 3), PI], ["corredor", Game.tile(-4, 5), PI], ["elevador", Game.tile(-4, -4), PI]]


## Monta recepcao.
func build_recepcao() -> void:
	Game.runtime.new_level({"bg": Color(.04, .03, .04), "amb": Color(.95, .86, .8), "amb_e": 0.55, "sun_e": 0.7, "floors": {".": Game.runtime.tex("marmore")},
		"wall": Game.runtime.tex("papel", Color(0.64, 0.64, 0.64)), "wall_top": Color(.4, .23, .2), "wall_base": Game.runtime.tex("lambri", Color(0.45, 0.45, 0.45)), "wall_far": 8, "wall_near": 1, "zooms": [9.0, 12.0, 16.0]})
	Game.runtime.carve(0, 0, 18, 13)
	Game.runtime.carve(-1, 1, 0, 3)
	Game.runtime.carve(13, -1, 14, 0)
	Game.runtime.fill_tiles()
	# elevador
	Game.runtime.decor(-1, 0, 1, -0.5, 3.0, 3, Color(.62, .64, .68))
	Game.runtime.detail(-0.5, 2.5, 1.75, -0.25, 2.75, 2.25, Color(1, .6, .2))
	# balcão
	Game.runtime.solid(6, 0, 1, 12, 1.0, 2.5, Game.runtime.tex("lambri", Color(0.5, 0.5, 0.5)))
	Game.runtime.decor(6, 1.0, 1, 12, 1.5, 2.5, Color(.6, .4, .25))
	Game.runtime.detail(7, 1.5, 1.5, 7.5, 1.75, 2.0, Color(.85, .85, .8))
	# porta da sala de reunião
	Game.runtime.decor(13, 0, -1, 14, 3.0, -0.5, Color(.32, .2, .14))
	Game.runtime.detail(13.75, 1.25, -0.5, 14.0, 1.5, -0.25, Color(.85, .75, .4))
	# placa
	Game.runtime.sign_text(Vector3(9, 3.3, 0.05), "HOTEL CHINZANSO", Color(1, .75, .6), 56)
	# lustres
	for lx in [4.0, 9.0, 14.0]:
		Game.runtime.add_light(Vector3(lx, 3.2, 6.5), Color(1, .85, .7), 0.9, 7.0)
	# macas com feridos
	var pid := 0
	for row in [[2.0, 4.5], [5.0, 4.5], [12.0, 4.5], [15.0, 4.5], [2.0, 8.5], [5.0, 8.5], [12.0, 8.5], [15.0, 8.5]]:
		var x: float = row[0]
		var z: float = row[1]
		Game.runtime.solid(x, 0, z, x + 1.0, 0.5, z + 2.5, Color(.7, .72, .76))
		Game.runtime.solid(x, 0.5, z, x + 1.0, 1.0, z + 2.5, Color(.93, .94, .95))
		Game.runtime.detail(x + 1.0, 0, z + 0.25, x + 1.25, 2.0, z + 0.5, Color(.6, .62, .66))
		Game.runtime.detail(x + 1.0, 1.75, z + 0.25, x + 1.25, 2.25, z + 0.5, Color(.6, .85, 1))
		if pid != 2 and pid != 5:
			var pid_npc: String = ["tanaka", "yumi", "", "goro", "haru", "", "shin", "daichi"][pid]
			var pa = npcs.spawn(pid_npc, Vector3(x + 0.5, 1.0, z + 2.4), 0.0)
			pa.pose = "lie"
			pa.feet = 1.0
			npcs.talkable(pa, pid_npc, 1.2, Vector3(x + 1.6, 0, z + 1.4))
		pid += 1
	# enfermeiros andando entre as macas
	for i in 3:
		var nid: String = ["aiko", "ryo", "sora"][i]
		var n = npcs.spawn(nid, Game.tile(8 + i, 4 + i * 2.5), 0.0, Rect2(7.5, 4, 3, 7))
		npcs.talkable(n, nid)
	Game.runtime.solid(16, 0, 11, 17, 1.0, 12, Color(.75, .78, .8))
	Game.runtime.detail(16.25, 1.0, 11.25, 16.75, 1.25, 11.75, Color(.9, .3, .3))
	var chefe = npcs.spawn("nanami", Game.tile(15, 12), PI / 2)
	npcs.talkable(chefe, "nanami", 1.4, Game.tile(15.5, 10.6))
	cast.liz = Game.runtime.spawn(Chapter01Cast.p_liz(), Game.tile(9, 3.2), -PI / 2)
	Game.runtime.place_player(Chapter01Cast.p_tatsuya(2), Game.tile(0, 2), PI / 2)


## Monta reuniao.
func build_reuniao() -> void:
	Game.runtime.new_level({"bg": Color(.03, .02, .02), "amb": Color(.95, .8, .62), "amb_e": 0.42, "sun_e": 0.3, "floors": {".": Game.runtime.tex("madeira", Color(0.52, 0.52, 0.52))},
		"wall": Game.runtime.tex("papel", Color(0.58, 0.58, 0.58)), "wall_top": Color(.36, .22, .18), "wall_base": Game.runtime.tex("lambri", Color(0.42, 0.42, 0.42)), "wall_far": 7, "wall_near": 1, "zooms": [7.0, 9.0, 12.0]})
	Game.runtime.carve(0, 0, 10, 8)
	Game.runtime.carve(-1, 6, 0, 7)
	Game.runtime.fill_tiles()
	Game.runtime.decor(-1, 0, 6, -0.5, 3.0, 7, Color(.32, .2, .14))
	# mesa oval de madeira
	var cx := 5.0
	var cz := 4.0
	var x := 2.0
	while x < 8.0:
		var z := 2.5
		while z < 5.5:
			var dx := (x + 0.25 - cx) / 2.6
			var dz := (z + 0.25 - cz) / 1.45
			if dx * dx + dz * dz <= 1.0:
				Game.runtime.solid(x, 0, z, x + 0.5, 0.5, z + 0.5, Color(.36, .23, .14))
				Game.runtime.solid(x, 0.5, z, x + 0.5, 1.0, z + 0.5, Color(.55, .36, .22))
			z += 0.5
		x += 0.5
	# cadeiras
	for ch in [[1.0, 3.5], [4.5, 1.0], [4.5, 6.0], [8.5, 3.5]]:
		Game.runtime.detail(ch[0], 0, ch[1], ch[0] + 0.75, 0.5, ch[1] + 0.75, Color(.3, .2, .12))
	# canecas de café (três)
	for mug in [[2.75, 3.75], [4.75, 2.75], [7.0, 3.75]]:
		Game.runtime.detail(mug[0], 1.0, mug[1], mug[0] + 0.25, 1.25, mug[1] + 0.25, Color(.92, .9, .86))
	# armário e abajures
	Game.runtime.solid(0, 0, 0, 1.5, 2.5, 1.0, Color(.4, .26, .16))
	Game.runtime.detail(0.25, 2.5, 0.25, 0.5, 2.75, 0.5, Color(1, .85, .5))
	Game.runtime.solid(8.5, 0, 0, 9.5, 1.0, 1.0, Color(.4, .26, .16))
	Game.runtime.detail(8.75, 1.0, 0.25, 9.25, 1.5, 0.75, Color(1, .85, .5))
	Game.runtime.add_light(Vector3(0.5, 3.0, 0.9), Color(1, .75, .45), 1.0, 5.0)
	Game.runtime.add_light(Vector3(9.0, 1.8, 1.0), Color(1, .75, .45), 1.0, 5.0)
	# a parede que se abre e revela o projetor
	Game.runtime.decor(3, 0.5, -1.5, 7, 2.5, -1.0, Color(.2, .85, 1))
	Game.runtime.door("parede", 3, 0, -1, 7, 3.5, 0, Color(.52, .32, .27))

	cast.hajimi = Game.runtime.spawn(Chapter01Cast.p_hajimi(), Vector3(1.5, 0.5, 3.9), PI / 2)
	cast.klein = Game.runtime.spawn(Chapter01Cast.p_klein(), Vector3(4.9, 0.5, 1.6), 0.0)
	cast.hiroshi = Game.runtime.spawn(Chapter01Cast.p_hiroshi(), Vector3(8.6, 0.5, 3.9), -PI / 2)
	for a in [cast.hajimi, cast.klein, cast.hiroshi]:
		a.pose = "sit"
		a.feet = 0.5
	Game.runtime.place_player(Chapter01Cast.p_tatsuya(2), Game.tile(-0.6, 6), PI / 2)


## Monta rua.
func build_rua() -> void:
	Game.runtime.new_level({"bg": Color(.45, .68, .95), "amb": Color(.82, .86, 1), "amb_e": 0.6, "sun_e": 1.1, "rotate": false, "zooms": [9.0, 12.0, 16.0],
		"floors": {".": Game.runtime.tex("asfalto", Color(0.55, 0.55, 0.55)), "s": Game.runtime.tex("concreto", Color(0.95, 0.95, 0.95)), "f": Game.runtime.tex("pedra", Color(0.76, 0.76, 0.76))}, "wall": Game.runtime.tex("tijolo", Color(0.66, 0.66, 0.66)), "wall_top": Color(.3, .3, .32), "wall_far": 10, "wall_near": 1})
	Game.runtime.carve(0, 0, 28, 20, ".")
	Game.runtime.carve(0, 0, 28, 4, "s")
	Game.runtime.carve(0, 16, 28, 20, "f")
	Game.runtime.fill_tiles()
	# fachada do Hotel Chinzanso: paredes e pilares vermelhos
	Game.runtime.solid(5, 0, 0, 21, 5, 0.5, Color(.62, .32, .28))
	for px in [5.0, 7.5, 10.0, 15.5, 18.0, 20.5]:
		Game.runtime.solid(px, 0, 0.5, px + 0.5, 5, 1.0, Color(.55, .17, .15))
	Game.runtime.solid(5, 5, 0, 21, 5.5, 1.0, Color(.4, .14, .12))
	Game.runtime.clear_box(12, 0, 0, 14, 3, 0.5)
	Game.runtime.see_through(12, 0, 0, 14, 3, 0.5, Color(.6, .9, 1, .4))
	Game.runtime.sign_text(Vector3(13, 4.2, 1.05), "HOTEL CHINZANSO", Color(1, .85, .6), 72)
	# cerca de acácia
	var fx := 4.0
	while fx < 22.0:
		if fx < 11.5 or fx > 14.0:
			Game.runtime.solid(fx, 0, 4, fx + 0.5, 1.0, 4.5, Color(.75, .57, .38))
			Game.runtime.detail(fx + 0.5, 0.5, 4.125, fx + 1.5, 0.75, 4.375, Color(.82, .64, .44))
		fx += 1.5
	# barracas da feira
	var stall_cols := [Color(.8, .25, .2), Color(.2, .5, .75), Color(.85, .7, .2), Color(.3, .6, .35)]
	for i in 4:
		var sx := 2.0 + i * 6.5
		Game.runtime.solid(sx, 0, 16, sx + 3, 1.0, 17, Color(.45, .32, .2))
		Game.runtime.detail(sx, 2.5, 15.5, sx + 3, 2.75, 17.5, stall_cols[i])
		Game.runtime.detail(sx, 0, 15.5, sx + 0.25, 2.5, 15.75, Color(.4, .4, .42))
		Game.runtime.detail(sx + 2.75, 0, 15.5, sx + 3, 2.5, 15.75, Color(.4, .4, .42))
		for g in 4:
			Game.runtime.detail(sx + 0.25 + g * 0.75, 1.0, 16.25, sx + 0.75 + g * 0.75, 1.25, 16.75, [Color(.9, .5, .2), Color(.6, .65, .7), Color(.3, .7, .4), Color(.8, .8, .3)][(g + i) % 4])
	# postes
	for lx in [2.0, 26.0]:
		Game.runtime.solid(lx, 0, 14, lx + 0.5, 4.0, 14.5, Color(.25, .25, .28))
	# bueiro
	Game.runtime.detail(19.5, 0, 9.5, 20.5, 0.25, 10.5, Color(.16, .16, .18))
	Game.runtime.detail(19.75, 0.25, 9.75, 20.25, 0.3, 10.25, Color(.22, .22, .25))
	# vendedores e multidão
	var sellers := ["bunta", "kaito", "chie", "isamu"]
	for i in 4:
		var sx := 3.5 + i * 6.5
		var sv = npcs.spawn(sellers[i], Game.tile(sx, 17.4), PI)
		npcs.talkable(sv, sellers[i], 1.5, Game.tile(sx, 15.2))
	# quem anda pela rua
	var walkers := ["wanuki", "saito", "sho", "mori", "hana", "taro"]
	for i in walkers.size():
		var c = npcs.spawn(walkers[i], Game.tile(2 + (i * 4.2), 7 + (i % 3) * 2.5), randf() * TAU, Rect2(1, 5.5, 26, 9))
		npcs.talkable(c, walkers[i])
	# quem fica parado
	var still := [["ragnar", 8.0, 12.5, 0.0], ["ito", 21.0, 9.0, -PI / 2], ["kuro", 2.5, 13.5, PI / 4], ["gen", 25.5, 5.0, PI]]
	for st in still:
		var c2 = npcs.spawn(st[0], Game.tile(st[1], st[2]), st[3])
		npcs.talkable(c2, st[0])
	Game.runtime.place_player(Chapter01Cast.p_tatsuya(2), Game.tile(13, 2), 0.0)
	cast.joseph = Game.runtime.spawn(Chapter01Cast.p_joseph(), Game.tile(26, 12), -PI / 2)
	cast.joseph.char_h = 2.35
	cast.joseph.visible = false
	cast.hajimi = Game.runtime.spawn(Chapter01Cast.p_hajimi(), Game.tile(13, 0.6), 0.0)
	cast.klein = Game.runtime.spawn(Chapter01Cast.p_klein(), Game.tile(12.5, 0.6), 0.0)
	cast.hiroshi = Game.runtime.spawn(Chapter01Cast.p_hiroshi(), Game.tile(13.5, 0.6), 0.0)
	for a in [cast.hajimi, cast.klein, cast.hiroshi]:
		a.visible = false


## Monta esgoto.
func build_esgoto() -> void:
	Game.runtime.new_level({"bg": Color(0, 0, 0), "amb": Color(.4, .55, .5), "amb_e": 0.018, "sun_e": 0.0, "lamp": true, "lamp_col": Color(1, .87, .65), "lamp_e": 0.12,
		"escuro": true, "vignette": 0.62, "bloom": 0.9,
		"floors": {".": Game.runtime.tex("pedra", Color(.75, .8, .75)), "=": Game.runtime.tex("cerca", Color(.75, .75, .75)), "~": Game.runtime.tex("pedra", Color(.4, .45, .4))}, "wall": Game.runtime.tex("pedra", Color(.66, .7, .66)), "wall_top": Color(.22, .25, .22),
		"wall_far": 8, "wall_near": 2, "water": Game.runtime.tex("agua", Color(.9, .95, .9)), "zooms": [9.0, 12.0, 15.0]})
	# A: acampamento dos Kaihōs, ao pé da escada
	Game.runtime.carve(29, 26, 38, 33)
	# B: corredor até o portão
	Game.runtime.carve(31, 19, 35, 26)
	# C: túneis (cada vez mais estreitos) com canal de água
	Game.runtime.carve(31, 12, 35, 19)
	Game.runtime.carve(33, 12, 35, 19, "~")
	Game.runtime.carve(18, 12, 33, 15)
	Game.runtime.carve(18, 12, 33, 13, "~")
	Game.runtime.carve(24, 15, 26, 21)
	# D: zona de tratamento de água
	Game.runtime.carve(4, 4, 18, 16, "=")
	Game.runtime.carve(6, 7, 11, 15, "~")
	Game.runtime.carve(6, 10, 11, 11, "=")
	Game.runtime.carve(4, 7, 6, 15, ".")
	# E e F: a esquina e o salão das pragas
	Game.runtime.carve(12, -3, 15, 4, "=")
	Game.runtime.carve(0, -11, 15, -3, "=")
	Game.runtime.carve(0, -11, 15, -10, "~")
	Game.runtime.fill_tiles()

	# escada
	Game.runtime.decor(36, 0, 25.5, 36.25, 4, 26, Color(.45, .45, .48))
	Game.runtime.decor(37, 0, 25.5, 37.25, 4, 26, Color(.45, .45, .48))
	for ry in [0.5, 1.5, 2.5, 3.5]:
		Game.runtime.detail(36, ry, 25.75, 37.25, ry + 0.25, 26.0, Color(.5, .5, .54))
	# acampamento: sacos de dormir, barril com fogo
	Game.runtime.detail(29.5, 0, 30.5, 31.0, 0.25, 32.5, Color(.35, .45, .3))
	Game.runtime.detail(31.5, 0, 31.5, 33.0, 0.25, 32.75, Color(.5, .3, .25))
	Game.runtime.solid(33.5, 0, 29.5, 34.5, 1.0, 30.5, Color(.45, .25, .15))
	Game.runtime.detail(33.75, 1.0, 29.75, 34.25, 1.25, 30.25, Color(1, .55, .15))
	Game.runtime.add_light(Vector3(34, 1.8, 30), Color(1, .55, .2), 1.4, 5.0)
	Game.runtime.solid(29, 0, 26, 30, 1.0, 27, Color(.42, .32, .22))
	var g1 = npcs.spawn("rin", Game.tile(32.5, 29), PI / 2)
	npcs.talkable(g1, "rin", 1.3, Game.tile(32.5, 29.6))
	var g2 = npcs.spawn("daigo", Game.tile(30.5, 28), PI / 2)
	npcs.talkable(g2, "daigo", 1.3, Game.tile(31.3, 28.2))
	# caixa de suprimentos dos Kaihōs e armário de manutenção (itens para coletar)
	Game.runtime.solid(36.2, 0, 31.4, 37.2, 0.8, 32.4, Color(.32, .36, .3))
	Game.runtime.detail(36.3, 0.8, 31.5, 37.1, 0.85, 32.3, Color(.12, .55, .55))
	Game.runtime.solid(35.2, 0, 31.6, 36.0, 0.5, 32.4, Color(.33, .28, .38))
	Game.runtime.solid(14.2, 0, 4.3, 15.2, 2.0, 4.9, Color(.4, .3, .22))
	# portão enferrujado e a cadeira do Hidetaka
	Game.runtime.door("portao", 31, 0, 19, 35, 3.0, 19.5, Color(.5, .3, .18))
	Game.runtime.detail(34.25, 0, 20.75, 34.75, 0.5, 21.25, Color(.45, .3, .18))
	Game.runtime.add_light(Vector3(33, 2.5, 21), Color(1, .9, .6), 0.5, 4.0)
	# canos nas paredes
	for i in 12:
		var px := 18.0 + i * 1.25
		Game.runtime.detail(px, 1.75, 12.0, px + 1.0, 2.0, 12.25, Color(.45, .3, .2))
	for i in 9:
		var pz := 4.0 + i * 1.0
		Game.runtime.detail(4.0, 2.0, pz, 4.25, 2.25, pz + 0.75, Color(.35, .45, .35))
	for i in 10:
		var px2 := 4.0 + i * 1.4
		Game.runtime.detail(px2, 2.5, 4.0, px2 + 1.25, 2.75, 4.25, Color(.4, .32, .25))
		Game.runtime.detail(px2 + 1.0, 0, 4.0, px2 + 1.25, 2.5, 4.25, Color(.4, .32, .25))
	# máquinas enferrujadas na plataforma
	Game.runtime.solid(4, 0, 8, 5.5, 2.0, 9.5, Color(.5, .3, .18))
	Game.runtime.solid(4, 0, 11.5, 5.5, 1.5, 13.0, Color(.45, .28, .16))
	Game.runtime.detail(4.25, 2.0, 8.25, 5.0, 2.5, 9.0, Color(.6, .45, .25))
	Game.runtime.detail(5.5, 0.75, 8.5, 5.75, 1.25, 9.0, Color(.7, .6, .3))
	Game.runtime.add_light(Vector3(12, 2.8, 9), Color(.8, 1, .6), 0.4, 5.0)
	Game.runtime.add_light(Vector3(13.5, 2.5, -1), Color(1, .5, .4), 0.35, 4.0)
	# insetos nas paredes do salão
	for i in 40:
		var ix := 0.5 + W.hash3(i, 3, 7) * 14.0
		var iy := 0.5 + W.hash3(i, 5, 1) * 2.5
		Game.runtime.detail(ix, iy, -11.0, ix + 0.25, iy + 0.25, -10.75, Color(.08, .06, .05))
	# sucatas para o Joseph
	Game.runtime.detail(37, 0, 32, 37.5, 0.25, 32.5, Color(.2, .55, .3))
	Game.runtime.detail(25, 0, 20, 25.5, 0.5, 20.5, Color(.55, .55, .6))
	Game.runtime.detail(4.5, 0, 14, 5.0, 0.25, 14.5, Color(.8, .5, .25))
	# personagens
	Game.runtime.place_player(Chapter01Cast.p_tatsuya(2), Game.tile(36.5, 27), PI)
	cast.hajimi = Game.runtime.spawn(Chapter01Cast.p_hajimi(), Game.tile(35.5, 28), PI)
	cast.klein = Game.runtime.spawn(Chapter01Cast.p_klein(), Game.tile(37, 28.5), PI)
	cast.hiroshi = Game.runtime.spawn(Chapter01Cast.p_hiroshi(), Game.tile(36, 29.5), PI)
	cast.hidetaka = Game.runtime.spawn(Chapter01Cast.p_hidetaka(), Vector3(34.5, 0.5, 21.0), 0.0)
	cast.hidetaka.pose = "sit"
	cast.hidetaka.feet = 0.5
	cast.rats = [
		Game.runtime.spawn_rat(Game.tile(7, -6), PI / 2),
		Game.runtime.spawn_rat(Game.tile(4, -8.5), PI / 3),
		Game.runtime.spawn_rat(Game.tile(2, -9), PI),
		Game.runtime.spawn_rat(Game.tile(9.5, -9), PI),
	]
	cast.rats[2].state = "eat"
	cast.rats[3].state = "eat"
