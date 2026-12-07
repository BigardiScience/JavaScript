extends Node3D

const Materiais := preload("res://mundo/materiais.gd")
const Grade := preload("res://mundo/grade.gd")
var banco: Materiais
var caixas: Dictionary
var apoios: Grade

func _init(materiais: Materiais, malhas: Dictionary, grade: Grade) -> void:
	banco = materiais
	caixas = malhas
	apoios = grade

# Centro e dimensões locais em metros. Usar size mantém os texels em escala local.
func criar_bloco(posicao: Vector3, tamanho: Vector3, textura: Texture2D,
		tom := Color.WHITE) -> MeshInstance3D:
	if not caixas.has(tamanho):
		var caixa := BoxMesh.new()
		caixa.size = tamanho
		caixas[tamanho] = caixa
	var peca := MeshInstance3D.new()
	peca.mesh = caixas[tamanho]
	peca.material_override = banco.material(textura, tom)
	peca.position = posicao
	add_child(peca)
	return peca

# O motor consulta células sob os pés. Projeta apenas o volume jogável do prefab estático.
func apoio(centro: Vector3, tamanho: Vector3) -> void:
	var volume := AABB(centro - tamanho * 0.5, tamanho)
	var limites: AABB = transform * volume
	var inversa := transform.affine_inverse()
	var ini := Vector3i((limites.position / apoios.cell_size).floor())
	var fim := Vector3i((limites.end / apoios.cell_size).ceil())
	for y in range(ini.y, fim.y):
		for z in range(ini.z, fim.z):
			for x in range(ini.x, fim.x):
				var cel := Vector3i(x, y, z)
				if volume.has_point(inversa * apoios.map_to_local(cel)):
					apoios.set_cell_item(cel, Grade.LOGICO)
