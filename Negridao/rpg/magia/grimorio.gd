class_name RpgGrimorio extends RefCounted
## Registro das magias e dos caminhos arcanos. Magia nova: classe em rpg/magia/magias
## herdando Magia e uma linha em MAGIAS. Caminho novo: classe herdando CaminhoArcano.

const MAGIAS := {
	"raio_arcano": preload("res://rpg/magia/magias/raio_arcano.gd"),
	"seta_infalivel": preload("res://rpg/magia/magias/seta_infalivel.gd"),
	"explosao_chamas": preload("res://rpg/magia/magias/explosao_chamas.gd"),
	"armadura_arcana": preload("res://rpg/magia/magias/armadura_arcana.gd"),
	"bola_de_fogo": preload("res://rpg/magia/magias/bola_de_fogo.gd"),
}
const CAMINHOS := {
	"bruxo": preload("res://rpg/magia/caminhos/bruxo.gd"),
	"feiticeiro": preload("res://rpg/magia/caminhos/feiticeiro.gd"),
	"mago": preload("res://rpg/magia/caminhos/mago.gd"),
}

static var _magias := {}


## Resolve a definição de magia registrada pelo identificador.
static func magia(id: String) -> RefCounted:
	if not MAGIAS.has(id):
		return null
	if not _magias.has(id):
		_magias[id] = MAGIAS[id].new()
	return _magias[id]


## Resolve o caminho arcano pela escolha da ficha.
static func caminho(id: String) -> RefCounted:
	return CAMINHOS.get(id, CAMINHOS["feiticeiro"]).new()
