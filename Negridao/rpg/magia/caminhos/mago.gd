class_name RpgMago extends "res://rpg/magia/caminhos/caminho_arcano.gd"
## Mago: estuda o grimório e memoriza magias. Só lança as magias memorizadas.


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "mago"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Mago"


var memorizadas: Array = []


## Descreve a regra de uso do foco arcano.
func regra_de_foco() -> String:
	return "Lança magias por um cajado ou um grimório empunhado com as duas mãos."


## Consulta o requisito para usar o foco.
func requisito(ctrl: Node) -> String:
	if ctrl.rules.equipamento.tem_cajado_ou_livro():
		return ""
	return "Mago precisa de um cajado ou grimório em mãos"


## Avalia os requisitos do caminho arcano.
func verificar(ctrl: Node, magia: RefCounted, _custo: int) -> Dictionary:
	var falta: String = requisito(ctrl)
	if not falta.is_empty():
		return {"ok": false, "gasta_pm": false, "motivo": falta}
	if memorizadas.is_empty() or magia.id() in memorizadas or magia.custo_base() == 0:
		return {"ok": true, "gasta_pm": true, "motivo": ""}
	return {"ok": false, "gasta_pm": false, "motivo": "%s não está memorizada" % magia.nome()}
