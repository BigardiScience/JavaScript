extends GridMap

const Materiais := preload("res://mundo/materiais.gd")
const LOGICO := 0  # Item sem malha. Portas e apoios podem ocupar células invisíveis.
var biblioteca: Materiais
var vidro: bool
var ids := {}

func _init(passo: float, banco: Materiais, translucida := false) -> void:
	cell_size = Vector3.ONE * passo
	cell_octant_size = 8
	biblioteca = banco
	vidro = translucida
	mesh_library = MeshLibrary.new()
	mesh_library.create_item(LOGICO)

func pintar(p: Vector3i, cor: Color) -> void:
	if not ids.has(cor):
		var id := mesh_library.get_last_unused_item_id()
		var caixa := BoxMesh.new()
		caixa.size = cell_size
		caixa.material = biblioteca.legado(cor, vidro)
		mesh_library.create_item(id)
		mesh_library.set_item_mesh(id, caixa)
		ids[cor] = id
	set_cell_item(p, ids[cor])

func preencher(a: Vector3, b: Vector3, cor: Color) -> void:
	var ini := Vector3i((a / cell_size).round())
	var fim := Vector3i((b / cell_size).round())
	for y in range(ini.y, fim.y):
		for z in range(ini.z, fim.z):
			for x in range(ini.x, fim.x):
				pintar(Vector3i(x, y, z), cor)

func has(p: Vector3i) -> bool:
	return get_cell_item(p) != INVALID_CELL_ITEM

func erase(p: Vector3i) -> void:
	set_cell_item(p, INVALID_CELL_ITEM)
