class_name RpgGolpes extends RefCounted
## Registro dos golpes de habilidade. Habilidade nova com animação própria: crie a classe
## herdando GolpeHabilidade (rpg/golpes/golpe_habilidade.gd) e registre aqui.

const CLASSES := {
	"ataque_especial": preload("res://rpg/golpes/ataque_especial.gd"),
	"golpe_devastador": preload("res://rpg/golpes/golpe_devastador.gd"),
	"investida_implacavel": preload("res://rpg/golpes/investida_implacavel.gd"),
}

static var _golpes := {}


## Resolve a definição registrada pelo identificador.
static func para(id: String) -> RefCounted:
	if not CLASSES.has(id):
		return null
	if not _golpes.has(id):
		_golpes[id] = CLASSES[id].new()
	return _golpes[id]


## Tempos (preparo, recuperação) do golpe, ou Vector2.ZERO se não for golpe de habilidade.
static func tempos(id: String) -> Vector2:
	var golpe = para(id)
	return golpe.tempos() if golpe != null else Vector2.ZERO
