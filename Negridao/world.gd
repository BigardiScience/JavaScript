class_name VoxelWorld extends "res://mundo/legado/modelos_voxel.gd"

const Materiais := preload("res://mundo/materiais.gd")
const Grade := preload("res://mundo/grade.gd")
const Modulo := preload("res://mundo/prefabs/modulo.gd")

var banco := Materiais.new()
var malhas := {}
var raiz: Node3D
var solidos: Grade
var decoracao: Grade
var detalhes: Grade
var vidros: Grade
var apoios: Grade
var avulsos: Modulo

# O runtime libera os filhos do level_root na troca de cenário.
func iniciar(pai: Node3D, passo := 0.5, passo_fino := 0.25) -> void:
	raiz = pai
	solidos = Grade.new(passo, banco)
	decoracao = Grade.new(passo, banco)
	detalhes = Grade.new(passo_fino, banco)
	vidros = Grade.new(passo, banco, true)
	apoios = Grade.new(passo, banco)
	for g in [solidos, decoracao, detalhes, vidros, apoios]:
		raiz.add_child(g)
	avulsos = _modulo("Estrutura", Vector3.ZERO, 0.0)

func _modulo(nome: String, posicao: Vector3, rotacao: float) -> Modulo:
	var p := Modulo.new(banco, malhas, apoios)
	p.name = nome
	p.position = posicao
	p.rotation.y = rotacao
	raiz.add_child(p)
	return p

func ocupado(cel: Vector3i) -> bool:
	return solidos.has(cel) or apoios.has(cel)

func gerar_cama(posicao: Vector3, rotacao := 0.0) -> Modulo:
	var p := _modulo("Cama", posicao, rotacao)
	var madeira := banco.textura(&"madeira")
	var tecido := banco.textura(&"tecido")
	var linho := Color("e8dec8")
	for x in [-1.08, 1.08]:
		for z in [-1.75, 1.75]:
			p.criar_bloco(Vector3(x, 0.16, z), Vector3(0.16, 0.32, 0.16), madeira)
	p.criar_bloco(Vector3(0, 0.4, 0), Vector3(2.5, 0.26, 4), madeira)
	p.criar_bloco(Vector3(0, 0.765, 0.15), Vector3(2.46, 0.47, 3.68), tecido)
	p.criar_bloco(Vector3(0, 0.875, -1.85), Vector3(2.5, 1.75, 0.3), madeira)
	p.criar_bloco(Vector3(0, 1.025, 0.92), Vector3(2.47, 0.05, 1.85), tecido, Color("bfced9"))
	for x in [-0.58, 0.58]:
		p.criar_bloco(Vector3(x, 1.08, -1.12), Vector3(0.98, 0.16, 0.58), null, linho)
	p.apoio(Vector3(0, 0.5, 0), Vector3(2.5, 1, 4))
	p.apoio(Vector3(0, 0.75, -1.75), Vector3(2.5, 1.5, 0.5))
	return p

func gerar_mesa(posicao: Vector3, rotacao := 0.0) -> Modulo:
	var p := _modulo("Mesa", posicao, rotacao)
	var madeira := banco.textura(&"madeira")
	for x in [-0.52, 0.52]:
		for z in [-1.02, 1.02]:
			p.criar_bloco(Vector3(x, 0.45, z), Vector3(0.14, 0.90, 0.14), madeira)
	p.criar_bloco(Vector3(0, 0.95, 0), Vector3(1.5, 0.1, 2.5), madeira)
	p.apoio(Vector3(0, 0.5, 0), Vector3(1.5, 1, 2.5))
	return p

# Painel de 6 m. O vão vai de x=-1 a +1 e de y=1 a 2.5.
func gerar_parede_com_janela(posicao: Vector3, rotacao := 0.0) -> Modulo:
	var p := _modulo("ParedeComJanela", posicao, rotacao)
	var tijolo := banco.textura(&"tijolo")
	var madeira := banco.textura(&"madeira")
	for x in [-2.0, 2.0]:
		var centro := Vector3(x, 1.5, 0)
		var tamanho := Vector3(2, 3, 0.5)
		p.criar_bloco(centro, tamanho, tijolo)
		p.apoio(centro, tamanho)
	for faixa in [Vector2(0.5, 1.0), Vector2(2.75, 0.5)]:
		var centro := Vector3(0, faixa.x, 0)
		var tamanho := Vector3(2, faixa.y, 0.5)
		p.criar_bloco(centro, tamanho, tijolo)
		p.apoio(centro, tamanho)
	p.criar_bloco(Vector3(0, 1.05, 0), Vector3(2.14, 0.1, 0.60), madeira)
	p.criar_bloco(Vector3(0, 1.75, 0), Vector3(0.07, 1.5, 0.12), madeira)
	p.criar_bloco(Vector3(0, 1.75, -0.08), Vector3(2, 1.5, 0.035), null, Color(0.66, 0.84, 0.95, 0.24))
	return p

# Piso, divisória ou peça avulsa. O centro da caixa define a posição.
func criar_bloco(posicao: Vector3, tamanho: Vector3, textura: Texture2D,
		com_apoio := false) -> MeshInstance3D:
	if com_apoio:
		avulsos.apoio(posicao, tamanho)
	return avulsos.criar_bloco(posicao, tamanho, textura)
