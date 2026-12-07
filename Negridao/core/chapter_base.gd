@abstract
class_name ChapterBase extends Node
## Contrato para o ciclo de vida de um capítulo narrativo.

@export var chapter_id: StringName
@export var scenes: PackedStringArray

## Constrói o cenário e suas interações iniciais.
@abstract func build(scene_id: String) -> void

## Inicia o roteiro depois da montagem das malhas.
@abstract func start(scene_id: String) -> void

## Obtém o retrato do protagonista, inclusive na arena de RPG.
@abstract func p_tatsuya(stage: int) -> Dictionary

## Troca de cenário pelo mesmo caminho usado pelos checkpoints.
func goto(scene_id: String) -> void:
	await Game.runtime.goto(scene_id)

## Expõe o serviço de flags compartilhado pelos capítulos.
func flags() -> FlagStore:
	return Flags
