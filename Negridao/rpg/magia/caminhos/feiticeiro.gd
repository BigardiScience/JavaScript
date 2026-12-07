class_name RpgFeiticeiro extends "res://rpg/magia/caminhos/caminho_arcano.gd"
## Feiticeiro: magia inata no sangue, atributo-chave Carisma, poder vindo de uma linhagem.

const LinhagemDraconica := preload("res://rpg/magia/caminhos/linhagem_draconica.gd")

var linhagem: RefCounted = LinhagemDraconica.new("frio")


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "feiticeiro"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Feiticeiro (%s)" % linhagem.nome()


## Indica o atributo usado no lançamento.
func atributo_chave() -> String:
	return "car"


## Determina a cor de conjuração desse caminho.
func cor_da_magia(cor_original: Color) -> Color:
	return linhagem.cor_da_magia(cor_original)
