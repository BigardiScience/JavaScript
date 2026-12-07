class_name RpgPaperDoll extends RefCounted
## Paper Doll: compõe corpo, cabelo e equipamentos num SubViewport 2D e entrega uma
## textura só para o Sprite3D do personagem. Assim todas as camadas ficam num plano
## (sem z-fighting), recebem a mesma luz e a ordem de desenho é controlada por z_index.
##
## Cada camada é uma pasta de sprites com a mesma regra de nomes e o mesmo canvas do
## corpo (`sprites/<visual>/<dir>_<anim>_<n>.png`). Quadro que faltar usa o parado da
## mesma direção; camada sem arte nenhuma simplesmente não aparece.

## Ordem padrão de desenho (maior fica por cima). A arma muda conforme a direção.
const Slots := preload("res://rpg/slots_equipamento.gd")
const ORDEM := Slots.ORDEM_CAMADAS
const Z_ARMA_COSTAS := 8   # de costas, a bainha fica por cima do corpo e da armadura
const Z_ARMA_ATRAS := -1   # de frente ou de lado com a arma guardada
const Z_ARMA_NA_MAO := 9
# Em guarda, o rosto e o cabelo passam à frente da arma e das luvas (z = 10).
const Z_ROSTO_GUARDA := Z_ARMA_NA_MAO + 2
const Z_CABELO_GUARDA := Z_ROSTO_GUARDA + 1
const Z_ELMO_GUARDA := Z_CABELO_GUARDA + 1
var rosto_guarda: Sprite2D
var luva_aparar: Sprite2D
var luva_equipada: Sprite2D
var luva_secundaria: Sprite2D
var usa_maos_do_quadro := false

# Poses de equipamento já publicadas usam o centro x=59 e sola y=80.
# A transformação inversa da calibração anterior atua apenas nessas poses.
const ESCALA_POSES := 128.0 / 92.0
const POSES_NO_NATIVO := Transform2D(Vector2(ESCALA_POSES, 0), Vector2(0, ESCALA_POSES),
	Vector2(64.0 - 59.0 * ESCALA_POSES, 116.0 - 80.0 * ESCALA_POSES))
var equipamento_poses := Node2D.new()
var vp: SubViewport
var camadas := {}        # nome → Sprite2D
var libs := {}           # nome → biblioteca de sprites ({frames, ph})
var esconde := {}        # nome → true se a camada cobre o cabelo
var ultima_chave := ""
## Arma desenhada num sprite só (ex.: 32×32): posição, rotação e camada por direção.
var arma_unica: Texture2D = null
var visual_escudo: VisualEscudo
var varinha: Sprite2D
var braco_direito: Sprite2D
var braco_esquerdo: Sprite2D
var fase_conjuracao := -1.0
var pose_pixellab := ""
const PosesTatsuya := preload("res://rpg/corpos/poses_tatsuya.gd")
const MANGA_PIXELLAB := "res://sprites/tatsuya_combate/manga.png"
const ANTEBRACO_PIXELLAB := "res://sprites/tatsuya_combate/antebraco.png"
const LUVA_PIXELLAB := "res://sprites/tatsuya_combate/luva.png"
## Âncoras do punho no canvas 118 × 85 e rotação a partir da diagonal do PNG.
const AtaquesArmas := preload("res://rpg/ataques_armas.gd")
const VisualEscudo := preload("res://rpg/escudos/visual_escudo.gd")

# Margem simétrica para girar as lâminas sem cortar a arte nem mudar a origem do Sprite3D.
const CANVAS_NATIVO := Vector2i(128, 128)
const MARGEM_ARMA := Vector2i(32, 32)
const PIVO_ARMA := Vector2(4, 27)
const POSE_ARMA := {
	"up": [Vector2(68, 42), 174.0],
	"down": [Vector2(45, 34), 101.0],
	"side": [Vector2(48, 41), 144.0],
}
# Punhos em guarda da mão direita. De frente, a direita do personagem está à esquerda da tela.
const GUARDA_VERTICAL := {
	"up": [Vector2(69, 52), -2.0],
	"down": [Vector2(48, 54), -60.0],
}
const OMBROS_DIREITA := {"up": Vector2(66, 40), "down": Vector2(50, 40), "side": Vector2(55, 41)}
const OMBROS_ESQUERDA := {"up": Vector2(50, 41), "down": Vector2(67, 41), "side": Vector2(61, 42)}
const OSCILACAO_PASSO := [0.0, 2.0, 0.0, -1.0]
const BALANCO_GUARDA_AXIAL := [0.0, 1.0, 0.0, -1.0]
const PUNHO_VARINHA := Vector2(12, 36)
const VARINHA_CINTO := {"up": Vector2(49, 58), "down": Vector2(69, 57), "side": Vector2(56, 57)}
const VARINHA_CONJURA := {"up": Vector2(46, 43), "down": Vector2(74, 48), "side": Vector2(76, 46)}
const GolpeHabilidade := preload("res://rpg/golpes/golpe_habilidade.gd")
var golpe_padrao := GolpeHabilidade.new()
var estilo_golpe := ""
var vista_combate := ""
var golpe_norte := false
var usa_vista_combate := false
var base_pesada := false
const Vistas := preload("res://rpg/corpos/vistas_combate.gd")
var corpos_sem_bracos := {}
const POSES_SACADA := {
	"idle": [[Vector2(60, 54), -6.0]],
	"hit": [[Vector2(52, 49), 68.0]],
	"dodge": [[Vector2(68, 58), 100.0]],
	"cast": [[Vector2(45, 48), 69.0]],
	"parry": [[Vector2(61, 53), 34.0]],
	"victory": [[Vector2(52, 43), 10.0]],
	# Passada em guarda: lâmina erguida à frente, nunca apontando para o chão.
	"walk": [[Vector2(62, 52), -8.0], [Vector2(63, 54), -4.0],
		[Vector2(63, 53), -7.0], [Vector2(62, 53), -10.0]],
	"atk": [[Vector2(62, 54), 55.0], [Vector2(66, 43), 19.0],
		[Vector2(62, 55), 73.0], [Vector2(63, 55), 58.0]],
}

## Transporte estilo Dark Souls: a mão segura o cabo na frente do peito e a lâmina
## descansa sobre o ombro apontando para trás.
## O punho vem do corpo de quem veste (CorpoHumanoide.punho_no_ombro); aqui só o ângulo.
const ROTACAO_PORTE := [258.0, 259.0, 258.0, 257.0]
const Corpos := preload("res://rpg/corpos/corpos.gd")

## A Shirogane usa guarda alta, passada protegida e arco de golpe próprio.
const POSES_SHIROGANE := {
	"idle": [[Vector2(62, 54), 15.0]],
	"walk": [[Vector2(63, 53), 18.0], [Vector2(64, 55), 25.0],
		[Vector2(63, 54), 23.0], [Vector2(63, 54), 17.0]],
	"atk": [[Vector2(62, 54), 22.0], [Vector2(65, 43), -5.0],
		[Vector2(61, 55), 99.0], [Vector2(63, 55), 74.0]],
	"hit": [[Vector2(53, 45), 32.0]],
	"dodge": [[Vector2(69, 57), 85.0]],
	"cast": [[Vector2(47, 48), 43.0]],
	"parry": [[Vector2(57, 51), 9.0]],
	"victory": [[Vector2(52, 41), 6.0]],
}

const POSES_MONTANTE := {
	"idle": [[Vector2(61, 54), -14.0]],
	# Em combate a arma pesada sobe em guarda alta com as duas mãos.
	"walk": [[Vector2(61, 53), -16.0], [Vector2(62, 55), -12.0],
		[Vector2(62, 54), -15.0], [Vector2(61, 54), -19.0]],
	"atk": [[Vector2(62, 54), 95.0], [Vector2(65, 44), 33.0],
		[Vector2(61, 54), 67.0], [Vector2(63, 55), 105.0]],
	"hit": [[Vector2(53, 46), 61.0]],
	"dodge": [[Vector2(68, 57), 118.0]],
	"cast": [[Vector2(47, 48), 82.0]],
	"parry": [[Vector2(60, 53), 42.0]],
	"victory": [[Vector2(52, 42), 18.0]],
}
## Postura do tamanho da arma (rpg/posturas): sobrepõe o perfil na guarda, passada e transporte.
var postura: RefCounted = null
var tamanho_arma: String = ""
## Corpo de quem veste o Paper Doll (rpg/corpos): braço no ombro e luva própria.
var corpo_ator: RefCounted = Corpos.para("tatsuya")
const PERFIS := {"shirogane": POSES_SHIROGANE, "montante": POSES_MONTANTE, "uma_mao": POSES_SACADA}
const LIVRO_POSES := {
	"up": Vector2(52, 56),
	"down": Vector2(57, 53),
	"side": Vector2(62, 51),
}
const LIVRO_GOLPE := [Vector2(60, 53), Vector2(54, 49), Vector2(78, 47), Vector2(65, 51)]
const LIVRO_ANGULOS := [-12.0, -24.0, 14.0, 0.0]

var perfil_arma: String = "uma_mao"
var id_arma: String = ""
var mao_principal: Sprite2D
var mao_apoio: Sprite2D
## Mão própria do personagem (recortada do sprite dele) que segura o cabo quando o
## braço é desenhado: transporte no ombro e guarda alta.
var mao_porte: Sprite2D
static var _luvas := {}
static var _luva_no_punho: Texture2D
var empunhadura_dupla: bool = false
## Golpe de habilidade em andamento (rpg/golpes) e sua fase 0..1; null fora de habilidade.
var golpe_ativo: RefCounted = null
var fase_golpe: float = -1.0
const AnimacaoArma := preload("res://rpg/armas/animacao_arma.gd")
const INICIO_RASTRO := 0.32
const FIM_RASTRO := 0.82
const AMOSTRAS_RASTRO := 10
var ponta_lamina := Vector2.ZERO
var rastro_lamina: Polygon2D


func _init(dono: Node) -> void:
	vp = SubViewport.new()
	vp.name = "PaperDoll"
	vp.transparent_bg = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.disable_3d = true
	vp.size = CANVAS_NATIVO
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	dono.add_child(vp)
	equipamento_poses.name = "PosesDeEquipamento"
	vp.add_child(equipamento_poses)
	_criar_camada("corpo")
	rosto_guarda = _criar_recorte("RostoEmGuarda")
	luva_aparar = _criar_recorte("LuvaDoQuadroDeParry")
	luva_equipada = _criar_recorte("LuvaEquipadaNoCabo")
	luva_secundaria = _criar_recorte("LuvaDeApoioDoQuadro")


# Estes recortes usam os pixels do próprio quadro, inclusive o alfa da silhueta.
func _criar_recorte(nome: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = nome
	sprite.centered = false
	sprite.region_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = Z_ROSTO_GUARDA
	sprite.hide()
	vp.add_child(sprite)
	return sprite


func _exibir_recorte(sprite: Sprite2D, tex: Texture2D, rect: Rect2) -> void:
	sprite.texture = tex
	sprite.region_rect = rect
	sprite.position = rect.position
	sprite.show()


## Verifica se a composição visual está disponível.
func valido() -> bool:
	return is_instance_valid(vp)


## Obtém a textura composta do personagem.
func textura() -> Texture2D:
	return vp.get_texture()


## Libera os nós utilizados na composição.
func liberar() -> void:
	if is_instance_valid(vp):
		vp.queue_free()
	camadas.clear()
	libs.clear()
	esconde.clear()


## Coloca (ou troca) a arte de uma camada. `cobre_cabelo` vale para elmos fechados.
func equipar_visual(camada: String, lib: Dictionary, cobre_cabelo := false) -> void:
	if lib.is_empty():
		desequipar_visual(camada)
		return
	if (camada == "arma" and arma_unica != null) or (camada == "escudo" and visual_escudo != null):
		desequipar_visual(camada)
	if not camadas.has(camada):
		_criar_camada(camada)
	libs[camada] = lib
	esconde[camada] = cobre_cabelo
	ultima_chave = ""


## Arma de sprite único (não precisa de um quadro por animação).
func equipar_arma_unica(tex: Texture2D, punho: Vector2 = PIVO_ARMA, escala: float = 1.0, duas_maos: bool = false, perfil: String = "", item_id: String = "") -> void:
	desequipar_visual("arma")
	if tex == null:
		return
	_criar_camada("arma")
	camadas["arma"].reparent(equipamento_poses, false)
	camadas["arma"].centered = true
	arma_unica = tex
	ponta_lamina = _ponta_da_arma(tex, punho)
	camadas["arma"].texture = tex
	camadas["arma"].offset = tex.get_size() * 0.5 - punho
	camadas["arma"].scale = Vector2.ONE * escala
	empunhadura_dupla = duas_maos
	perfil_arma = perfil if PERFIS.has(perfil) or perfil == "grimorio" else ("montante" if duas_maos and not item_id.is_empty() else "shirogane" if duas_maos else "uma_mao")
	id_arma = item_id
	postura = AtaquesArmas.postura(item_id)
	tamanho_arma = postura.nome() if postura != null else ""
	mao_principal = Sprite2D.new()
	mao_principal.name = "MaoNoPunho"
	mao_principal.texture = textura_mao_de_apoio()
	mao_principal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mao_principal.z_as_relative = false
	mao_principal.z_index = Z_ARMA_NA_MAO + 1
	mao_principal.hide()
	camadas["arma"].add_child(mao_principal)
	if corpo_ator != null and perfil_arma != "grimorio":
		mao_porte = Sprite2D.new()
		mao_porte.name = "LuvaNoOmbro"
		mao_porte.texture = textura_luva()
		mao_porte.centered = false
		mao_porte.offset = -corpo_ator.punho_da_luva()
		mao_porte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mao_porte.z_as_relative = false
		mao_porte.z_index = Z_ARMA_NA_MAO + 1
		mao_porte.hide()
		camadas["arma"].add_child(mao_porte)
	if empunhadura_dupla:
		mao_apoio = Sprite2D.new()
		mao_apoio.name = "MaoDeApoio"
		mao_apoio.texture = textura_mao_de_apoio()
		mao_apoio.position = Vector2(-5, 5) if perfil_arma == "shirogane" or id_arma in ["montante", "alfange"] else Vector2(7, -7)
		mao_apoio.z_as_relative = false
		mao_apoio.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mao_apoio.hide()
		camadas["arma"].add_child(mao_apoio)
	ultima_chave = ""


## Instala a camada de escudo no personagem.
func equipar_escudo(tex: Texture2D, escala: float, usar_quadros_padrao: bool) -> void:
	if not camadas.has("escudo"):
		_criar_camada("escudo")
	visual_escudo = VisualEscudo.new()
	visual_escudo.escala = escala
	visual_escudo.usar_quadros_padrao = usar_quadros_padrao
	var sprite: Sprite2D = camadas["escudo"]
	if sprite.get_parent() != equipamento_poses:
		sprite.reparent(equipamento_poses, false)
	sprite.texture = tex
	sprite.centered = true
	ultima_chave = ""


## Instala a camada de varinha na mão secundária.
func equipar_varinha(tex: Texture2D) -> void:
	if not is_instance_valid(varinha):
		varinha = Sprite2D.new()
		varinha.name = "VarinhaNaEsquerda"
		varinha.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		equipamento_poses.add_child(varinha)
	varinha.texture = tex
	varinha.offset = tex.get_size() * 0.5 - PUNHO_VARINHA
	varinha.scale = Vector2.ONE * 0.55
	ultima_chave = ""


## Remove a varinha da composição visual.
func desequipar_varinha() -> void:
	if is_instance_valid(varinha):
		varinha.hide()
		varinha.queue_free()
		varinha = null
		ultima_chave = ""


## Retira o item da camada indicada.
func desequipar_visual(camada: String) -> void:
	if camada == "escudo":
		visual_escudo = null
	if camada == "arma":
		if rastro_lamina != null:
			rastro_lamina.hide()
		arma_unica = null
		empunhadura_dupla = false
		mao_apoio = null
		mao_principal = null
		mao_porte = null
		id_arma = ""
		perfil_arma = "uma_mao"
		tamanho_arma = ""
		postura = null
	if camada == "corpo":
		return
	if camadas.has(camada):
		camadas[camada].hide()
		camadas[camada].queue_free()
		camadas.erase(camada)
	libs.erase(camada)
	esconde.erase(camada)
	ultima_chave = ""


## Consulta a presença da camada na composição.
func tem_camada(camada: String) -> bool:
	return camadas.has(camada)


## Algo equipado cobre o cabelo?
func cabelo_coberto() -> bool:
	for c in esconde:
		if esconde[c]:
			return true
	return false


## Monta o quadro atual. O corpo vem pronto de `animate()`; as camadas usam a mesma
## direção, animação e índice. Devolve a textura do viewport para o Sprite3D.
func quadro(corpo: Texture2D, dir: String, anim: String, idx: int, arma_sacada: bool, progresso_saque: float = -1.0, arte_de_combate := false, punho_aparar: Vector2 = Vector2.INF, encaixes: Dictionary = {}, acao_da_arte := "") -> Texture2D:
	usa_vista_combate = false
	base_pesada = false
	if corpo == null:
		return null
	var nativo := corpo.get_size() == Vector2(CANVAS_NATIVO)
	equipamento_poses.transform = POSES_NO_NATIVO if nativo else Transform2D.IDENTITY
	var margem: Vector2i = MARGEM_ARMA if arma_unica != null else Vector2i.ZERO
	if nativo and arma_unica != null:
		var sprite_arma: Sprite2D = camadas["arma"]
		var alcance := ceili(arma_unica.get_size().length() * absf(sprite_arma.scale.y) * ESCALA_POSES)
		margem = margem.max(Vector2i.ONE * alcance)
	var tam: Vector2i = Vector2i(corpo.get_size()) + margem * 2
	if vp.size != tam:
		vp.size = tam
		vp.canvas_transform = Transform2D(0.0, Vector2(margem))
	var aparar_desenhado := (
		anim == "parry" and dir == "down" and punho_aparar.is_finite()
		and arma_unica != null and perfil_arma != "grimorio"
	)
	if anim == "parry":
		progresso_saque = -1.0
	var indice_pose := idx
	var guarda_escudo: float = visual_escudo.guarda if visual_escudo != null else 0.0
	var fase_varinha := fase_conjuracao
	pose_pixellab = ""
	if not nativo and arte_de_combate and corpo_ator != null and corpo_ator.id_sprite() == "tatsuya" and PosesTatsuya.disponivel(dir):
		if is_instance_valid(varinha) and anim == "cast" and fase_varinha >= 0.0:
			pose_pixellab = "varinha"
			indice_pose = PosesTatsuya.indice(fase_varinha, PosesTatsuya.FASES_VARINHA)
			fase_varinha = PosesTatsuya.FASES_VARINHA[indice_pose]
		elif arma_unica != null and not empunhadura_dupla:
			if progresso_saque >= 0.12 and anim != "walk" and guarda_escudo == 0.0:
				pose_pixellab = "saque"
				indice_pose = PosesTatsuya.indice(progresso_saque, PosesTatsuya.FASES_SAQUE)
				progresso_saque = PosesTatsuya.FASES_SAQUE[indice_pose]
			elif arma_sacada and anim == "atk" and fase_golpe >= 0.0:
				pose_pixellab = "golpe"
				indice_pose = mini(3, int(fase_golpe * 4.0))
			elif arma_sacada and anim in ["idle", "guard"] and progresso_saque < 0.0:
				pose_pixellab = "escudo" if guarda_escudo > 0.0 else "saque"
				indice_pose = PosesTatsuya.indice(guarda_escudo, PosesTatsuya.FASES_ESCUDO) if guarda_escudo > 0.0 else 3
	var corpo_composto: Texture2D = corpo if pose_pixellab.is_empty() else PosesTatsuya.quadro(dir, pose_pixellab, indice_pose)
	if arte_de_combate and Vistas.OMBROS.has(vista_combate) and arma_unica != null and corpo_ator != null and corpo_ator.id_sprite() == "tatsuya":
		var empunhando := perfil_arma == "grimorio" or arma_sacada or progresso_saque >= 0.65
		if empunhando and anim in ["idle", "walk", "atk", "guard"]:
			base_pesada = empunhadura_dupla and anim == "atk" and fase_golpe >= 0.24 and fase_golpe <= 0.84
			if not nativo:
				corpo_composto = Vistas.quadro_com_passada(vista_combate, corpo) if anim == "walk" else Vistas.quadro(vista_combate, base_pesada)
			usa_vista_combate = true
	if dir == "side" and vista_combate == "left" and encaixes.has("oeste"):
		encaixes = encaixes.merged(encaixes["oeste"], true)
	var punho_autoral: Vector2 = encaixes.get("mao", punho_aparar)
	usa_maos_do_quadro = punho_autoral.is_finite() and (nativo or corpo_ator == null)
	var rosto := vista_combate if usa_vista_combate else dir
	var oeste := usa_vista_combate and rosto == "left"
	var golpe_refletido := usa_vista_combate and anim == "atk" and rosto == "up"
	camadas["corpo"].texture = corpo_composto
	camadas["corpo"].flip_h = nativo and oeste
	var chave := "%d|%s|%s|%d|%s" % [corpo.get_instance_id(), rosto, anim, idx, arma_sacada]
	if golpe_refletido:
		chave += "|costas:%s" % golpe_norte
	if aparar_desenhado:
		chave += "|punho:" + str(punho_aparar)
	var rastro_visivel := rastro_lamina != null and rastro_lamina.visible
	if rastro_visivel:
		rastro_lamina.hide()
	if braco_direito != null:
		braco_direito.hide()
	if braco_esquerdo != null:
		braco_esquerdo.hide()
	var gesto_esquerdo := false
	if is_instance_valid(varinha):
		varinha.visible = anim != "death"
		var inicio: Vector2 = VARINHA_CINTO.get(dir, VARINHA_CINTO["side"])
		var fim: Vector2 = VARINHA_CONJURA.get(dir, VARINHA_CONJURA["side"])
		var sacar := 0.0
		if fase_varinha >= 0.0:
			sacar = smoothstep(0.0, 0.30, fase_varinha) * (1.0 - smoothstep(0.70, 1.0, fase_varinha))
		if encaixes.has("varinha_cinto"):
			inicio = equipamento_poses.transform.affine_inverse() * Vector2(encaixes["varinha_cinto"])
		if encaixes.has("varinha_mao"):
			fim = equipamento_poses.transform.affine_inverse() * Vector2(encaixes["varinha_mao"])
		if corpo_ator == null:
			varinha.visible = varinha.visible and encaixes.has("varinha_mao" if sacar > 0.0 else "varinha_cinto")
		varinha.position = inicio.lerp(fim, sacar).round()
		varinha.rotation_degrees = lerpf(145.0, -12.0 if dir != "up" else -72.0, sacar)
		if oeste:
			varinha.position.x = 118.0 - varinha.position.x
			varinha.rotation_degrees = 270.0 - varinha.rotation_degrees
		varinha.z_index = Z_ARMA_NA_MAO if dir != "up" and sacar >= 0.25 else -1
		gesto_esquerdo = sacar > 0.0 and varinha.visible
		if gesto_esquerdo:
			_mostrar_braco(rosto, varinha.position, true)
		chave += "|varinha:%.3f" % sacar
	var coberto := cabelo_coberto()
	var proteger_cabeca := camadas.has("arma") and dir in ["down", "up"] and anim in ["idle", "guard", "parry"]
	rosto_guarda.hide()
	luva_aparar.hide()
	luva_equipada.hide()
	luva_secundaria.hide()
	var punho_exibido := punho_autoral
	if oeste and punho_exibido.is_finite():
		punho_exibido.x = corpo.get_width() - punho_exibido.x
	var pega_autoral := usa_maos_do_quadro and (arma_sacada or anim == "parry") and anim != "death" and arma_unica != null
	if proteger_cabeca and (encaixes.has("queixo") or (corpo_ator != null and corpo_ator.id_sprite() == "tatsuya")):
		# A linha do queixo varia entre os avulsos novos e as vistas de combate.
		var altura := int(encaixes.get("queixo", 63 if nativo else (38 if usa_vista_combate else 42)))
		_exibir_recorte(rosto_guarda, corpo_composto, Rect2(0, 0, corpo_composto.get_width(), altura))
	if pega_autoral and not encaixes.get("arma_atras", false):
		var rect := Rect2(punho_autoral - Vector2(4, 4), Vector2(8, 8))
		_exibir_recorte(luva_aparar, corpo, rect)
		luva_aparar.position = punho_exibido - rect.size * 0.5
		luva_aparar.flip_h = oeste
	if pega_autoral and empunhadura_dupla and encaixes.has("apoio"):
		var apoio_fonte: Vector2 = encaixes["apoio"]
		_exibir_recorte(luva_secundaria, corpo, Rect2(apoio_fonte - Vector2(4, 4), Vector2(8, 8)))
		if oeste:
			luva_secundaria.position.x = corpo.get_width() - apoio_fonte.x - 4
		luva_secundaria.flip_h = oeste
	if camadas.has("cabelo"):
		camadas["cabelo"].z_index = Z_CABELO_GUARDA if proteger_cabeca else ORDEM["cabelo"]
	if camadas.has("elmo"):
		camadas["elmo"].z_index = Z_ELMO_GUARDA if proteger_cabeca else ORDEM["elmo"]
	var porte_ombro: bool = arma_unica != null and dir == "side" and arma_sacada and anim in ["porte", "porte_walk"]
	var braco_erguido: bool = arma_unica != null and dir == "side" and arma_sacada and postura != null and corpo_ator != null and postura.usa_braco_erguido(anim) and not usa_vista_combate and (not arte_de_combate or not empunhadura_dupla)
	var braco_desenhado: bool = porte_ombro or braco_erguido
	for c in camadas:
		if c == "corpo":
			continue
		var s: Sprite2D = camadas[c]
		if c == "escudo" and visual_escudo != null:
			var guarda_da_pose: float = PosesTatsuya.FASES_ESCUDO[indice_pose] if pose_pixellab == "escudo" else -1.0
			var punho_escudo: Vector2 = visual_escudo.aplicar(s, dir, anim, idx, guarda_da_pose)
			if encaixes.has("escudo_costas"):
				s.position = s.position.lerp(equipamento_poses.transform.affine_inverse() * Vector2(encaixes["escudo_costas"]), 1.0 - visual_escudo.guarda)
			if corpo_ator == null:
				s.visible = s.visible and encaixes.has("escudo" if visual_escudo.guarda > 0.0 else "escudo_costas")
			s.flip_h = oeste
			if oeste:
				s.position.x = 118.0 - s.position.x
				s.rotation_degrees = -s.rotation_degrees
				punho_escudo.x = 118.0 - punho_escudo.x
			if encaixes.has("escudo") and visual_escudo.guarda > 0.0:
				var ponto_escudo: Vector2 = encaixes["escudo"]
				if oeste:
					ponto_escudo.x = corpo.get_width() - ponto_escudo.x
				s.position = s.position.lerp(equipamento_poses.transform.affine_inverse() * ponto_escudo, visual_escudo.guarda)
			if visual_escudo.guarda > 0.0 and s.visible:
				_mostrar_braco(rosto, punho_escudo, true)
				gesto_esquerdo = true
			chave += "|escudo:%.4f:%.3f" % [visual_escudo.guarda, visual_escudo.recuo]
			continue
		if c == "arma" and perfil_arma == "grimorio" and arma_unica != null:
			s.position = Vector2(59, 50) if usa_vista_combate else LIVRO_POSES.get(dir, LIVRO_POSES["side"])
			s.rotation_degrees = -12.0
			var ataca := anim == "atk" and fase_golpe >= 0.0
			if ataca:
				var trilha := clampf(fase_golpe, 0.0, 1.0) * 4.0
				var fase := mini(3, int(trilha))
				var t := clampf(trilha - fase, 0.0, 1.0)
				var seguinte: Vector2 = LIVRO_GOLPE[fase + 1] if fase < 3 else LIVRO_POSES["side"]
				var angulo_seguinte: float = LIVRO_ANGULOS[fase + 1] if fase < 3 else -12.0
				var punho_livro: Vector2 = LIVRO_GOLPE[fase].lerp(seguinte, t)
				var frente_livro: Vector2 = s.position
				var movimento: Vector2 = punho_livro - LIVRO_POSES["side"]
				if usa_vista_combate:
					var angulo_vista := Vistas.angulo(rosto)
					s.position += Vector2(sin(angulo_vista) * movimento.x, cos(angulo_vista) * movimento.x * 0.62 + (-movimento.y if golpe_refletido else movimento.y))
				else:
					match dir:
						"side": s.position = punho_livro
						"up": s.position = frente_livro + Vector2(movimento.x * 0.45, -absf(movimento.x) * 0.9 + movimento.y)
						_: s.position = frente_livro + Vector2(-movimento.x * 0.55, maxf(0.0, movimento.x) * 0.6 + movimento.y)
				s.rotation_degrees = lerpf(LIVRO_ANGULOS[fase], angulo_seguinte, t)
				if golpe_refletido:
					s.rotation_degrees = -24.0 - s.rotation_degrees
				chave += "|livro:%.4f" % fase_golpe
			if usa_maos_do_quadro:
				s.position = equipamento_poses.transform.affine_inverse() * punho_exibido
			s.z_index = Z_ARMA_ATRAS if dir == "up" else Z_ARMA_NA_MAO
			s.visible = anim != "death" and (corpo_ator != null or usa_maos_do_quadro)
			mao_principal.position = Vector2(-5, 4) / s.scale
			mao_apoio.position = Vector2(5, 5) / s.scale
			_atualizar_punho(mao_principal, s, s.visible and not usa_maos_do_quadro)
			_atualizar_punho(mao_apoio, s, s.visible and not usa_maos_do_quadro)
			if s.visible:
				_mostrar_braco(rosto, s.transform * mao_principal.position, false)
				_mostrar_braco(rosto, s.transform * mao_apoio.position, true)
				if golpe_refletido:
					_ocultar_empunhadura(s.z_index)
			continue
		if c == "arma" and arma_unica != null:
			var em_mao: bool = arma_sacada or anim == "parry" or progresso_saque >= 0.0
			var z := z_da_arma(dir, em_mao)
			var punho_da_pose := punho_aparar
			if nativo and punho_da_pose.is_finite():
				punho_da_pose = POSES_NO_NATIVO.affine_inverse() * punho_da_pose
			var pose: Array = _pose_armada(dir, anim, idx, punho_da_pose) if em_mao else POSE_ARMA.get(dir, POSE_ARMA["side"])
			var golpe_vertical: bool = em_mao and dir != "side" and anim == "atk" and (fase_golpe >= 0.0 or golpe_ativo != null)
			var animacao_arma := AtaquesArmas.animacao(id_arma)
			var chaves_arma: Array = []
			var estilo_atual := ""
			var guarda_direcional: Array = _guarda_direcional(rosto, oeste) if usa_vista_combate else []
			var guarda_tras := usa_vista_combate and empunhadura_dupla and rosto == "up" and anim != "atk"
			if usa_vista_combate:
				pose = guarda_direcional.duplicate()
				if rosto == "up":
					z = Z_ARMA_ATRAS - int(guarda_tras)
				if anim == "walk":
					var passo := idx % OSCILACAO_PASSO.size()
					pose[0].y += OSCILACAO_PASSO[passo]
					if rosto in ["down", "up"]:
						pose[0].x += BALANCO_GUARDA_AXIAL[passo] * (-1.0 if rosto == "up" else 1.0)
			if arte_de_combate and em_mao and anim == "atk" and fase_golpe >= 0.0 and animacao_arma != null:
				var guarda := guarda_direcional if usa_vista_combate else _pose_armada(dir, "idle", 0)
				if not usa_vista_combate and dir == "side" and postura != null:
					var guarda_lateral: Array = postura.pose("idle", 0, corpo_ator)
					if not guarda_lateral.is_empty():
						guarda = guarda_lateral
				var direcao_golpe := rosto if usa_vista_combate else ("right" if dir == "side" else dir)
				estilo_atual = estilo_golpe if not estilo_golpe.is_empty() else animacao_arma.estilo.nome
				if golpe_refletido:
					var frente := _guarda_direcional("down", false)
					var chaves_da_frente: Array = animacao_arma.chaves_golpe("down", frente, estilo_golpe, empunhadura_dupla)
					chaves_arma = AnimacaoArma.espelhar_chaves_em_profundidade(chaves_da_frente, guarda)
				else:
					chaves_arma = animacao_arma.chaves_golpe(direcao_golpe, guarda, estilo_golpe, empunhadura_dupla)
				pose = AnimacaoArma.interpolar_golpe(chaves_arma, fase_golpe)
				z = Z_ARMA_ATRAS - 1 if golpe_refletido else Z_ARMA_NA_MAO
				chave += "|golpe:%.4f" % fase_golpe
			elif golpe_vertical:
				var golpe = golpe_ativo if golpe_ativo != null else golpe_padrao
				var fase := maxf(0.0, fase_golpe)
				pose = golpe.pose_vertical(dir, fase, AtaquesArmas.animacao(id_arma))
				z = Z_ARMA_ATRAS if golpe.arma_atras_do_corpo(dir, fase) else Z_ARMA_NA_MAO
				chave += "|golpe:%.3f" % fase
			elif dir == "side" and em_mao and not usa_vista_combate:
				if porte_ombro and corpo_ator != null and (postura == null or postura.braco_no_ombro()):
					pose = [corpo_ator.punho_no_ombro(idx), ROTACAO_PORTE[idx % ROTACAO_PORTE.size()]]
				var da_postura: Array = postura.pose(anim, idx, corpo_ator) if postura != null else []
				if not da_postura.is_empty():
					pose = da_postura
				if anim == "atk" and AtaquesArmas.GOLPES.has(id_arma):
					var estilo_habilidade: String = golpe_ativo.estilo_lateral() if golpe_ativo != null else ""
					var quadro_golpe := mini(3, int(fase_golpe * 4.0)) if fase_golpe >= 0.0 else idx
					pose = AtaquesArmas.pose(id_arma, quadro_golpe, pose[0], estilo_habilidade)
					chave += "|golpe:%d" % quadro_golpe

			if progresso_saque >= 0.0 and not usa_vista_combate:
				var origem: Array = POSE_ARMA.get(dir, POSE_ARMA["side"])
				var anim_destino := "walk" if anim == "walk" else "idle"
				var destino: Array = _pose_armada(dir, anim_destino, idx)
				if dir == "side" and postura != null:
					var guarda_lateral: Array = postura.pose(anim_destino, idx, corpo_ator)
					if not guarda_lateral.is_empty():
						destino = guarda_lateral
				var t := smoothstep(0.18, 1.0, progresso_saque)
				var posicao: Vector2 = origem[0].lerp(destino[0], t)
				posicao.y -= sin(t * PI) * (7.0 if empunhadura_dupla else 4.0)
				pose = [posicao, rad_to_deg(lerp_angle(deg_to_rad(origem[1]), deg_to_rad(destino[1]), t))]
				if progresso_saque < 0.28:
					z = z_da_arma(dir, false)
				chave += "|saque:%.3f" % progresso_saque

			var apoio := mao_apoio.position * 0.5 if usa_vista_combate and empunhadura_dupla else Vector2.ZERO
			if usa_maos_do_quadro and em_mao:
				apoio = Vector2.ZERO
				if encaixes.get("arma_atras", false):
					z = Z_ARMA_ATRAS
				var mao_local := equipamento_poses.transform.affine_inverse() * punho_exibido
				pose = pose.duplicate()
				var t := smoothstep(0.18, 1.0, progresso_saque) if progresso_saque >= 0.0 else 1.0
				pose[0] = Vector2(pose[0]).lerp(mao_local, t)
				if anim == "parry" and encaixes.has("angulo_parry"):
					pose[1] = float(encaixes["angulo_parry"])
				if empunhadura_dupla and encaixes.has("apoio") and anim != "atk":
					var eixo: Vector2 = Vector2(encaixes["apoio"]) - punho_autoral
					if oeste:
						eixo.x = -eixo.x
					if not eixo.is_zero_approx():
						pose[1] = rad_to_deg(eixo.angle() - mao_apoio.position.angle())
				for amostra in chaves_arma:
					amostra[0] = pose[0]
			elif not em_mao and encaixes.has("porte"):
				pose = pose.duplicate()
				pose[0] = equipamento_poses.transform.affine_inverse() * Vector2(encaixes["porte"])
			s.rotation_degrees = pose[1]
			s.position = _transformacao_arma(pose, s.scale, apoio).origin
			s.z_index = z
			if anim == "atk" and (corpo_ator != null or usa_maos_do_quadro) and not chaves_arma.is_empty() and estilo_atual in ["corte", "ceifar", "machado", "giro"]:
				_desenhar_rastro(chaves_arma, s.scale, apoio, estilo_atual, z - 1)
			s.visible = anim != "death" and (corpo_ator != null or (usa_maos_do_quadro if em_mao else encaixes.has("porte")))
			var pega := em_mao and s.visible and not usa_maos_do_quadro and not aparar_desenhado and (progresso_saque < 0.0 or progresso_saque >= 0.14)
			if pega and not braco_desenhado and (arte_de_combate or (pose_pixellab.is_empty() and (dir != "side" or not empunhadura_dupla or progresso_saque >= 0.0))):
				var alcance: Vector2 = s.position
				if progresso_saque >= 0.0 and progresso_saque < 0.18:
					var repouso: Vector2 = _pose_armada(dir, "idle", 0)[0]
					alcance = repouso.lerp(s.position, smoothstep(0.0, 0.18, progresso_saque))
				_mostrar_braco(rosto, alcance, false)
			if mao_principal != null:
				_atualizar_punho(mao_principal, s, pega and not (braco_desenhado and mao_porte != null and mao_porte.texture != null))
			if mao_porte != null:
				mao_porte.visible = not usa_maos_do_quadro and braco_desenhado and s.visible and mao_porte.texture != null
				mao_porte.rotation = -s.rotation
				mao_porte.scale = Vector2.ONE / s.scale
			if mao_apoio != null:
				var segurando := pega and not braco_desenhado and (progresso_saque < 0.0 or progresso_saque > 0.65)
				_atualizar_punho(mao_apoio, s, segurando)
				if segurando and (arte_de_combate or dir != "side"):
					_mostrar_braco(rosto, s.transform * mao_apoio.position, true)
			var punho_atras := dir == "up" and anim in ["idle", "guard"] and z < 0
			if (guarda_tras and mao_apoio.visible) or (pega and (golpe_refletido or punho_atras)):
				_ocultar_empunhadura(z)
			continue
		s.texture = _quadro_da_camada(libs.get(c, {}), dir, anim if acao_da_arte.is_empty() else acao_da_arte, idx)
		s.visible = s.texture != null and not (c == "cabelo" and coberto)
		s.flip_h = nativo and oeste
		s.transform = Transform2D.IDENTITY
		if s.texture != null:
			if nativo and s.texture.get_size() == Vector2(118, 85):
				s.transform = POSES_NO_NATIVO
			elif not nativo and corpo.get_size() == Vector2(118, 85) and s.texture.get_size() == Vector2(CANVAS_NATIVO):
				s.transform = POSES_NO_NATIVO.affine_inverse()
		chave += "|%s:%d:%s" % [c, s.texture.get_instance_id() if s.texture != null else 0, s.visible]
	if luva_aparar.visible and camadas.has("luvas"):
		var luvas: Sprite2D = camadas["luvas"]
		if luvas.visible and luvas.texture.get_size() == corpo.get_size():
			_exibir_recorte(luva_equipada, luvas.texture, luva_aparar.region_rect)
			luva_equipada.position = luva_aparar.position
			luva_equipada.flip_h = oeste
	if camadas.has("arma") and arma_unica == null:
		camadas["arma"].z_index = z_da_arma(dir, arma_sacada or anim == "parry")
	if anim == "atk" and fase_golpe >= 0.0 and arma_unica == null:
		var golpe = golpe_ativo if golpe_ativo != null else golpe_padrao
		var punho: Vector2 = golpe.pose_vertical(dir, fase_golpe)[0] if dir != "side" else Vector2(61.0 + 15.0 * sin(fase_golpe * PI), 54.0 - 10.0 * sin(fase_golpe * PI))
		_mostrar_braco(dir, punho, false, true)
		chave += "|soco:%.3f" % fase_golpe
	elif fase_conjuracao >= 0.0 and dir != "side" and not gesto_esquerdo and perfil_arma != "grimorio" and not empunhadura_dupla:
		var pulso := sin(fase_conjuracao * PI)
		var punho: Vector2 = OMBROS_ESQUERDA.get(dir, OMBROS_ESQUERDA["side"])
		punho += Vector2(-8.0 if dir == "up" else 12.0, lerpf(16.0, 2.0, pulso))
		_mostrar_braco(dir, punho, true, true)
		chave += "|gesto:%.3f" % pulso
	var limpa_direita := braco_direito != null and braco_direito.visible
	var limpa_esquerda := braco_esquerdo != null and braco_esquerdo.visible
	if usa_vista_combate and not limpa_esquerda:
		var ombro_livre: Vector2 = Vistas.OMBROS[rosto][1]
		var descanso := Vector2(7, 11) if golpe_norte else Vector2(-3 if oeste else 3, 13)
		_mostrar_braco(rosto, ombro_livre + descanso, true, true)
	if not nativo and arte_de_combate and not aparar_desenhado and not usa_vista_combate and corpo_ator != null and corpo_ator.has_method("limpar_bracos") and (limpa_direita or limpa_esquerda):
		var recorte := "%s:%d:%d:%s:%s" % [dir, corpo_composto.get_instance_id(), corpo.get_instance_id(), limpa_direita, limpa_esquerda]
		if not corpos_sem_bracos.has(recorte):
			corpos_sem_bracos[recorte] = corpo_ator.limpar_bracos(corpo_composto, dir, limpa_direita, limpa_esquerda, corpo)
		camadas["corpo"].texture = corpos_sem_bracos[recorte]
		chave += "|bracos:" + recorte
	chave += "|arte:%d" % corpo_composto.get_instance_id()
	if chave != ultima_chave or (rastro_visivel and not rastro_lamina.visible):
		ultima_chave = chave
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return vp.get_texture()


static func _ponta_da_arma(tex: Texture2D, punho: Vector2) -> Vector2:
	var img := tex.get_image()
	var ponta := Vector2.ZERO
	var alcance := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var delta := Vector2(x, y) - punho
			var projecao := delta.x - delta.y
			if projecao > alcance and img.get_pixel(x, y).a >= 0.6:
				alcance = projecao
				ponta = delta
	return ponta


static func _transformacao_arma(pose: Array, escala: Vector2, apoio: Vector2) -> Transform2D:
	var transformacao := Transform2D(deg_to_rad(pose[1]), escala, 0.0, pose[0])
	transformacao.origin -= transformacao.basis_xform(apoio)
	return transformacao


## A faixa contém as posições recentes da ponta, amostradas na mesma curva que move
## a arma. Ela acompanha a perspectiva do personagem e termina antes da volta à guarda.
func _desenhar_rastro(chaves: Array, escala: Vector2, apoio: Vector2, estilo: String, z: int) -> void:
	var fase := clampf(fase_golpe, INICIO_RASTRO, FIM_RASTRO)
	if fase_golpe <= INICIO_RASTRO or fase_golpe >= FIM_RASTRO or ponta_lamina.length_squared() < 16.0:
		return
	if rastro_lamina == null:
		rastro_lamina = Polygon2D.new()
		rastro_lamina.name = "RastroDaLamina"
		equipamento_poses.add_child(rastro_lamina)
	rastro_lamina.z_index = z
	var vertices := PackedVector2Array()
	var cores := PackedColorArray()
	var segmentos: Array[PackedInt32Array] = []
	var anterior := maxf(INICIO_RASTRO, fase - 0.19)
	var transpar := 1.0 - smoothstep(0.58, FIM_RASTRO, fase)
	var cor := Color("#f9c48a") if estilo == "machado" else Color("#a2e9ff")
	for i in AMOSTRAS_RASTRO:
		var t := float(i) / (AMOSTRAS_RASTRO - 1)
		var amostra := lerpf(anterior, fase, t)
		var transformacao := _transformacao_arma(AnimacaoArma.interpolar_golpe(chaves, amostra), escala, apoio)
		vertices.append(transformacao * (ponta_lamina * 0.62))
		vertices.append(transformacao * ponta_lamina)
		cores.append(Color(cor.r, cor.g, cor.b, t * transpar * 0.10))
		cores.append(Color(cor.r, cor.g, cor.b, t * transpar * 0.67))
		if i > 0:
			var atual := i * 2
			segmentos.append(PackedInt32Array([atual - 2, atual - 1, atual + 1, atual]))
	rastro_lamina.polygon = vertices
	rastro_lamina.polygons = segmentos
	rastro_lamina.vertex_colors = cores
	rastro_lamina.show()


func _guarda_direcional(rosto: String, oeste: bool) -> Array:
	if empunhadura_dupla and rosto in ["down", "up"]:
		# As mãos fecham no cabo à frente do tronco. Vendo de costas, a
		# mesma empunhadura se espelha sem trocar a mão principal e a de apoio.
		var centro := Vector2(58, 54)
		var angulo := 25.0 if mao_apoio.position.x > 0.0 else -92.0
		if rosto == "up":
			centro.x = 118.0 - centro.x
			angulo = 270.0 - angulo
		return [centro, angulo]
	var guarda: Array = Vistas.GUARDA[rosto].duplicate()
	if tamanho_arma == "haste":
		guarda[0].y -= 5.0
		guarda[1] = float(guarda[1]) + (-21.0 if oeste else 21.0)
	if empunhadura_dupla:
		guarda[0] = Vector2(59, 49).lerp(guarda[0], 0.56)
		guarda[1] = float(guarda[1]) + (21.0 if not oeste else -21.0)
	return guarda


func _pose_armada(dir: String, anim: String, idx: int, punho_aparar: Vector2 = Vector2.INF) -> Array:
	if dir == "down" and anim == "parry":
		# A lâmina do PNG já aponta para cima e para a direita. O pivô é o cabo.
		return [punho_aparar if punho_aparar.is_finite() else Vector2(54, 50), 10.0]
	if dir == "side":
		var poses: Array = PERFIS[perfil_arma].get(anim, PERFIS[perfil_arma]["idle"])
		return poses[clampi(idx, 0, poses.size() - 1)]
	var guarda: Array = GUARDA_VERTICAL.get(dir, GUARDA_VERTICAL["down"])
	var punho: Vector2 = guarda[0]
	var angulo: float = guarda[1]
	if empunhadura_dupla:
		punho.x += -7.0 if dir == "up" else 7.0
		punho.y -= 4.0
		angulo += 18.0
	if anim == "walk":
		punho.y += OSCILACAO_PASSO[idx % OSCILACAO_PASSO.size()]
	elif anim == "parry":
		punho.y -= 9.0
		angulo += -30.0 if dir == "up" else 40.0
	return [punho, angulo]


## De costas, o tronco cobre as partes da empunhadura sobrepostas à silhueta.
func _ocultar_empunhadura(z: int) -> void:
	mao_principal.z_index = Z_ARMA_ATRAS
	if braco_direito != null:
		braco_direito.z_index = z - 1
	if mao_apoio != null and mao_apoio.visible:
		mao_apoio.z_index = Z_ARMA_ATRAS
		if braco_esquerdo != null:
			braco_esquerdo.z_index = z - 1


func _atualizar_punho(mao: Sprite2D, arma: Sprite2D, visivel: bool) -> void:
	mao.visible = visivel
	mao.z_index = maxi(6, arma.z_index) + 1
	mao.rotation = -arma.rotation
	mao.scale = Vector2.ONE / arma.scale


func _mostrar_braco(dir: String, punho: Vector2, esquerdo: bool, mao_livre := false) -> void:
	if corpo_ator == null or usa_maos_do_quadro:
		return
	var braco: Sprite2D = braco_esquerdo if esquerdo else braco_direito
	if braco == null:
		braco = Sprite2D.new()
		equipamento_poses.add_child(braco)
		for caminho in [MANGA_PIXELLAB, ANTEBRACO_PIXELLAB, LUVA_PIXELLAB]:
			var parte := Sprite2D.new()
			parte.texture = load(caminho)
			parte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			braco.add_child(parte)
		if esquerdo:
			braco_esquerdo = braco
		else:
			braco_direito = braco
	var ombros := OMBROS_ESQUERDA if esquerdo else OMBROS_DIREITA
	var ombro: Vector2 = Vistas.OMBROS[dir][int(esquerdo)] if Vistas.OMBROS.has(dir) and usa_vista_combate else ombros.get(dir, ombros["side"])
	if base_pesada:
		ombro.y += 2.0
	var mao := punho.round()
	var afastamento := clampf(ombro.distance_to(mao) * 0.29, 2.0, 6.0)
	var cotovelo := ombro.lerp(mao, 0.48)
	var recolhido := usa_vista_combate and golpe_norte
	if recolhido:
		cotovelo.x = lerpf(cotovelo.x, 59.0, 0.68)
	else:
		cotovelo.x += -2.0 if ombro.x < 59.0 else 2.0
	cotovelo.y += afastamento
	var perto := (dir == "left") == esquerdo
	_posicionar_manga(braco.get_child(0), ombro, cotovelo, 6.0)
	_posicionar_manga(braco.get_child(1), cotovelo, mao, 5.5)
	var luva: Sprite2D = braco.get_child(2)
	luva.position = mao
	luva.scale = Vector2(7, 6) / luva.texture.get_size()
	luva.visible = mao_livre
	braco.z_index = 6 if not usa_vista_combate or perto else 5
	if recolhido:
		braco.z_index = Z_ARMA_ATRAS - 2
	braco.show()


func _posicionar_manga(sprite: Sprite2D, inicio: Vector2, fim: Vector2, largura: float) -> void:
	var eixo := fim - inicio
	sprite.position = (inicio + fim) * 0.5
	sprite.rotation = eixo.angle()
	sprite.scale = Vector2(eixo.length() + 4.0, largura) / sprite.texture.get_size()
	sprite.flip_v = eixo.x < 0.0


## Seleciona a profundidade da arma para a vista atual.
static func z_da_arma(dir: String, arma_sacada: bool) -> int:
	if arma_sacada:
		return Z_ARMA_ATRAS if dir == "up" else Z_ARMA_NA_MAO
	return Z_ARMA_COSTAS if dir == "up" else Z_ARMA_ATRAS


## Obtém a arte do punho principal.
func textura_luva() -> ImageTexture:
	var chave: String = corpo_ator.id_sprite()
	if not _luvas.has(chave):
		var img: Image = corpo_ator.luva()
		_luvas[chave] = ImageTexture.create_from_image(img) if img != null else null
	return _luvas[chave]


## Obtém a arte do punho secundário.
func textura_mao_de_apoio() -> Texture2D:
	if _luva_no_punho == null:
		var tex := load(LUVA_PIXELLAB) as Texture2D
		var img := tex.get_image()
		img.resize(7, 6, Image.INTERPOLATE_NEAREST)
		_luva_no_punho = ImageTexture.create_from_image(img)
	return _luva_no_punho


func _criar_camada(nome: String) -> void:
	var s := Sprite2D.new()
	s.name = nome
	s.centered = false
	s.z_index = ORDEM.get(nome, 0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp.add_child(s)
	camadas[nome] = s


func _quadro_da_camada(lib: Dictionary, dir: String, anim: String, idx: int) -> Texture2D:
	if lib.is_empty():
		return null
	var fr: Dictionary = lib.get("frames", {})
	var dset: Dictionary = fr.get(dir, {})
	var lista: Array = dset.get(anim, [])
	if lista.is_empty():
		lista = dset.get("idle", [])
	if lista.is_empty():
		return null
	var quadro_lib: Dictionary = lista[clampi(idx, 0, lista.size() - 1)]
	return quadro_lib.get("tex", null)