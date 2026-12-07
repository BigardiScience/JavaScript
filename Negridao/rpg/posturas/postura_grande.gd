class_name RpgPosturaGrande extends "res://rpg/posturas/postura_arma.gd"
## Armas grandes de duas mãos (montante, Shirogane, machados e malhos pesados):
## no ombro fora de combate, preparo acima da cabeça, arco largo e passada pesada.
## As poses de guarda vêm do perfil da arma (Shirogane e montante têm as suas).


## Fornece o nome exibido da definição.
func nome() -> String:
	return "grande"


## Define a abertura do arco da arma.
func amplitude() -> float:
	return 1.25


## Ajusta a antecipação da arma antes do golpe.
func preparo_extra() -> float:
	return -22.0


## Ajusta a oscilação da postura durante a passada.
func peso_passo() -> float:
	return 1.35


## Define se a arma é carregada fora do combate.
func transporta_fora_de_combate(slot: String) -> bool:
	return slot == "duas_maos"


## Indica se a postura apoia a arma no ombro.
func braco_no_ombro() -> bool:
	return true


## Calcula a inclinação do tronco para essa postura.
func inclinacao_corpo(anim: String) -> float:
	return 0.04 if anim == "walk" else 0.0
