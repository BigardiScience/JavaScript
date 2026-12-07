class_name DialogueAction extends RefCounted
## Esquema recursivo das listas de ações dos Resources de NPC.

const SPEAK := "fala"
const HERO := "tatsuya"
const THINK := "pensa"
const NARRATE := "narra"
const CHOOSE := "escolha"
const HAS_ITEM := "se_item"
const HAS_FLAG := "se_flag"
const GIVE := "da"
const TAKE := "tira"
const SET_FLAG := "flag"

## Valida tipos e aridades antes de permitir efeitos no inventário ou no diálogo.
static func valid(actions: Array) -> bool:
	for action: Variant in actions:
		if not action is Array or action.size() < 2 or not action[1] is String:
			return false
		match action[0]:
			SPEAK, HERO, THINK, NARRATE, GIVE, TAKE:
				if action.size() != 2:
					return false
			SET_FLAG:
				if action.size() != 3 or not action[2] is bool:
					return false
			HAS_ITEM, HAS_FLAG:
				if action.size() != 4 or not action[2] is Array or not action[3] is Array or not valid(action[2]) or not valid(action[3]):
					return false
			CHOOSE:
				if action.size() != 3 or not action[2] is Array or action[2].is_empty():
					return false
				for option: Variant in action[2]:
					if not option is Array or option.size() not in [2, 3] or not option[0] is String or not option[1] is Array or not valid(option[1]):
						return false
					if option.size() == 3 and not option[2] is String:
						return false
			_:
				return false
	return true
