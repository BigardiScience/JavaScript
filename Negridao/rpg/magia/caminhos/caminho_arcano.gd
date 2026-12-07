class_name RpgCaminhoArcano extends RefCounted
## Caminho do Arcanista (classe base): define o atributo-chave e as condições para lançar.
## Herdeiras: Bruxo (foco), Feiticeiro (linhagem) e Mago (grimório).


## Fornece o identificador persistido nas regras.
func id() -> String:
	return ""


## Fornece o nome exibido da definição.
func nome() -> String:
	return ""


## Atributo-chave das magias: "int" (Bruxo, Mago) ou "car" (Feiticeiro).
func atributo_chave() -> String:
	return "int"


## Checa se a magia pode ser lançada agora. Devolve "" ou o motivo da falha.
## `custo` já foi calculado; algumas falhas ainda gastam os PM (Bruxo sem foco).
func verificar(_ctrl: Node, _magia: RefCounted, _custo: int) -> Dictionary:
	return {"ok": true, "gasta_pm": true, "motivo": ""}


## Cor final dos efeitos (o Feiticeiro tinge com a linhagem).
func cor_da_magia(cor_original: Color) -> Color:
	return cor_original
