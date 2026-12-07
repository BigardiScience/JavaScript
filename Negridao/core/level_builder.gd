@abstract
class_name LevelBuilder extends RefCounted
## Contrato dos construtores de mapas procedurais.

## Cria a geometria, a iluminação e os atores do cenário.
@abstract func build(scene_id: String) -> void
