class_name RpgLinhagemSobrenatural extends RefCounted
## Linhagem sobrenatural do feiticeiro (classe base). Cada linhagem do livro herda daqui
## e aplica sua herança à magia lançada (elemento, cor, custo...).


## Fornece o identificador persistido nas regras.
func id() -> String:
	return ""


## Fornece o nome exibido da definição.
func nome() -> String:
	return ""


## Elemento da linhagem (para as linhagens dracônicas); vazio = não muda o elemento.
func elemento() -> String:
	return ""


## Cor que tinge os efeitos das magias do feiticeiro desta linhagem.
func cor_da_magia(cor_original: Color) -> Color:
	return cor_original
