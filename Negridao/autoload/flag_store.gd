class_name FlagStore extends Node
## Estado narrativo persistente dividido por capítulo. Só escalares entram no save.

signal flag_changed(chapter: StringName, key: StringName, value: Variant)

var _chapters: Dictionary[StringName, Dictionary] = {}

## Consulta a existência da chave, inclusive quando o valor é falso.
func has_flag(chapter: StringName, key: StringName) -> bool:
	return _chapters.has(chapter) and _chapters[chapter].has(key)

## Lê sem criar uma entrada.
func get_flag(chapter: StringName, key: StringName, fallback: Variant = false) -> Variant:
	return _chapters.get(chapter, {}).get(key, fallback)

## Grava um valor serializável e notifica apenas alterações.
func set_flag(chapter: StringName, key: StringName, value: Variant) -> void:
	assert(not chapter.is_empty() and not key.is_empty())
	if typeof(value) not in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
		push_warning("Valor inválido para a flag %s/%s" % [chapter, key])
		return
	if has_flag(chapter, key) and get_flag(chapter, key) == value:
		return
	if not _chapters.has(chapter):
		_chapters[chapter] = {}
	_chapters[chapter][key] = value
	flag_changed.emit(chapter, key, value)

## Inicia outra partida sem afetar namespaces de outros capítulos.
func reset_chapter(chapter: StringName) -> void:
	_chapters.erase(chapter)

## Produz uma cópia independente para ConfigFile.
func snapshot(chapter: StringName) -> Dictionary:
	return _chapters.get(chapter, {}).duplicate()

## Importa inclusive o dicionário plano dos checkpoints anteriores.
func restore(chapter: StringName, values: Dictionary) -> void:
	reset_chapter(chapter)
	for key: Variant in values:
		# FIX: referências de objetivo de saves antigos pertenciam à cena liberada.
		if typeof(key) in [TYPE_STRING, TYPE_STRING_NAME] and key not in ["obj", "obj_t"]:
			set_flag(chapter, key, values[key])
