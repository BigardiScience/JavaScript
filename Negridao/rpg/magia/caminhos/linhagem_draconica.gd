class_name RpgLinhagemDraconica extends "res://rpg/magia/caminhos/linhagem_sobrenatural.gd"
## Linhagem Dracônica. O dragão ancestral define o elemento (Tatsuya: Dragão Branco, frio)
## e tinge as magias com a cor dele. As heranças numéricas do livro (básica, aprimorada,
## superior) entram aqui quando forem confirmadas no Livro Básico.

const ELEMENTOS := {"frio": Color(0.6, 0.9, 1.0), "fogo": Color(1.0, 0.45, 0.15), "eletricidade": Color(0.7, 0.8, 1.0), "acido": Color(0.6, 1.0, 0.3)}

var elemento_escolhido: String = "frio"


func _init(elemento_do_dragao: String = "frio") -> void:
	elemento_escolhido = elemento_do_dragao if ELEMENTOS.has(elemento_do_dragao) else "frio"


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "draconica"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Dracônica"


## Define o elemento aplicado ao efeito.
func elemento() -> String:
	return elemento_escolhido


## Determina a cor de conjuração desse caminho.
func cor_da_magia(cor_original: Color) -> Color:
	return cor_original.lerp(ELEMENTOS[elemento_escolhido], 0.55)
