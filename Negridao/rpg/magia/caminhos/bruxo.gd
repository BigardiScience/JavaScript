class_name RpgBruxo extends "res://rpg/magia/caminhos/caminho_arcano.gd"
## Bruxo: lança magias através de um foco (varinha, cajado...). Sem o foco em mãos,
## faz um teste de Misticismo com CD 20 + custo em PM; se falhar, a magia não funciona
## e os PM são gastos mesmo assim.


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "bruxo"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Bruxo"


## Avalia os requisitos do caminho arcano.
func verificar(ctrl: Node, _magia: RefCounted, custo: int) -> Dictionary:
	if ctrl.rules.equipamento.tem_canalizador():
		return {"ok": true, "gasta_pm": true, "motivo": ""}
	var teste: int = ctrl.rules.rng.randi_range(1, 20) + ctrl.rules.mod("int")
	if teste >= 20 + custo:
		return {"ok": true, "gasta_pm": true, "motivo": ""}
	return {"ok": false, "gasta_pm": true, "motivo": "Sem foco: Misticismo falhou (%d contra CD %d)" % [teste, 20 + custo]}
