class_name RpgPosturaPequena extends "res://rpg/posturas/postura_arma.gd"
## Armas leves de uma mão (adaga, espada curta, machadinha, foice):
## faca junto ao quadril com a ponta à frente, golpe curto e passada leve.

const POSES := {
	"idle": [[Vector2(61, 55), 30.0]],
	"walk": [[Vector2(61, 55), 28.0], [Vector2(61, 56), 32.0],
		[Vector2(61, 55), 30.0], [Vector2(61, 55), 26.0]],
}


## Fornece o nome exibido da definição.
func nome() -> String:
	return "pequena"


## Fornece as poses associadas à postura.
func poses() -> Dictionary:
	return POSES


## Define a abertura do arco da arma.
func amplitude() -> float:
	return 0.65


## Ajusta a oscilação da postura durante a passada.
func peso_passo() -> float:
	return 0.7


## Define o rebaixamento do corpo nessa postura.
func agachamento(anim: String) -> float:
	return 0.03 if anim in ["idle", "walk"] else 0.0
