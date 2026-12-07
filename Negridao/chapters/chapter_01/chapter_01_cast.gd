class_name Chapter01Cast extends RefCounted
## Atores e alvos efêmeros de um cenário. Nunca são serializados com as flags.
# FIX: uniforme, luvas e escolhas do capítulo usam o mesmo namespace persistente.
const ID := &"chapter_01"
var hajimi: Actor
var klein: Actor
var hiroshi: Actor
var liz: Actor
var joseph: Actor
var hidetaka: Actor
var rats: Array[Actor] = []
var gloves_mesh: Dictionary
var gloves_node: MeshInstance3D
var objective_target: Variant
var objective_text: String

var _participants: Array[WeakRef] = []

## Registra apenas o elenco exigido pelo cenário que acabou de ser construído.
func observe_participants() -> void:
	_participants.clear()
	for actor: Actor in [hajimi, klein, hiroshi, liz, joseph, hidetaka] + rats:
		if is_instance_valid(actor):
			_participants.append(weakref(actor))

## Valida a geração do nível e seus atores antes de retomar uma cena suspensa.
func active(generation: int) -> bool:
	if not Game.active(generation):
		return false
	for reference: WeakRef in _participants:
		var actor: Actor = reference.get_ref()
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			return false
	return true

# FIX: as aparências de Hajimi ficam juntas na ordem de uso.
## Seleciona a aparência de tatsuya.
static func p_tatsuya(stage: int) -> Dictionary:
	# FIX: um índice legado ou inválido recebe a aparência válida mais próxima.
	if stage < 0 or stage > 3:
		push_warning("Estágio de Tatsuya fora de 0..3: %d" % stage)
	# 0 = pijama, 1 = uniforme, 2 = uniforme com luvas, 3 = espada em mãos
	# Uniforme, luvas e espada são camadas sobre o mesmo corpo.
	return {"sprite": "tatsuya_pijama" if clampi(stage, 0, 3) == 0 else "tatsuya"}

## Seleciona a aparência de hajimi.
static func p_hajimi() -> Dictionary:
	return {"sprite": "hajimi", "npc_id": "hajimi"}

## Seleciona o sprite de Hajimi com ou sem machado.
static func p_hajimi_axe(on: bool) -> Dictionary:
	return {"sprite": "hajimi_machado" if on else "hajimi", "npc_id": "hajimi"}

## Seleciona a aparência de klein.
static func p_klein() -> Dictionary:
	return {"sprite": "klein", "npc_id": "klein"}

## Seleciona a aparência de hiroshi.
static func p_hiroshi() -> Dictionary:
	return {"sprite": "hiroshi", "npc_id": "hiroshi"}

## Seleciona a aparência de liz.
static func p_liz() -> Dictionary:
	return {"sprite": "liz", "npc_id": "liz"}

## Seleciona a aparência de joseph.
static func p_joseph() -> Dictionary:
	return {"sprite": "joseph", "npc_id": "joseph"}

## Seleciona a aparência de hidetaka.
static func p_hidetaka() -> Dictionary:
	return {"sprite": "hidetaka", "npc_id": "hidetaka"}

## Seleciona a variante de figurante para o índice e a categoria.
static func p_random(i: int, kind := "civil") -> Dictionary:
	match kind:
		"enfermeira":
			return {"sprite": ["enfermeira_0", "enfermeira_1", "enfermeiro_2"][i % 3]}
		"paciente":
			return {"sprite": "paciente_%d" % (i % 3)}
		"kaiho":
			return {"sprite": "kaiho_%d" % (i % 2)}
	return {"sprite": "civil_%d" % (i % 6)}
