class_name Actor extends Node3D
## Estado físico e visual de um ator do mundo 2,5D.
var joints := {}
var kind := "human"
var face := 0.0
var walk := 0.0
var mv := 0.0
var feet := 0.0
var hp := 10.0
var max_hp := 10.0
var mat: StandardMaterial3D
var flash := 0.0
var warn := 0.0
var state := "idle"
var st_t := 0.0
var pose := ""
var swing := 0.0
var dead := false
var hit_done := false
var lunge := Vector2.ZERO
var home := Vector3.ZERO
var area := Rect2()
var goal := Vector3.ZERO
var cd := 0.0
var params := {}
var lift := 0.0
var spr: Sprite3D
var shadow: MeshInstance3D
var lib := {}
var sid := ""
var char_h := 2.2
var fade := 1.0
var act := ""
var act_t := 0.0
var act_len := 0.0
var doll = null             # Paper Doll (só quem tem equipamento com arte própria)
var doll_sig := ""
var doll_temporario := false

## Estado individual de equipamento dos NPCs. O jogador usa a ficha de RPG.
var equipamento_npc: RpgEquipamento
var classe_equipamento := ""
var arma_npc_sacada := false

func trocar_equipamento(slot: String, item_id: String) -> String:
	if equipamento_npc == null:
		return "Este ator não possui inventário de NPC."
	return equipamento_npc.trocar(slot, item_id, classe_equipamento)
