class_name RpgCorpos extends RefCounted
## Registro dos corpos por id de sprite. Personagem novo: crie a classe herdando
## CorpoHumanoide e registre aqui para usar braços procedurais. Os novos modelos
## podem descrever seus pontos em encaixes.tres sem uma classe de corpo.

const CLASSES := {
	"tatsuya": preload("res://rpg/corpos/corpo_tatsuya.gd"),
}

static var _corpos := {}


## Resolve a definição registrada pelo identificador.
static func para(id_sprite: String) -> RefCounted:
	if not CLASSES.has(id_sprite):
		return null
	if not _corpos.has(id_sprite):
		_corpos[id_sprite] = CLASSES[id_sprite].new()
	return _corpos[id_sprite]
