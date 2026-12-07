class_name RpgPosturaHaste extends "res://rpg/posturas/postura_arma.gd"
## Armas de haste (lança, pique, tridente, alabarda, bordão) na postura do Artorias
## (Dark Souls): agachado e curvado à frente, braço erguido segurando a haste na altura
## da cabeça, cruzada por cima do ombro com a ponta para trás. O golpe desce por trás,
## sobe por cima da cabeça e termina em estocada. Fora de combate vai em pé, como cajado.

## Ângulo da haste na guarda alta por quadro de passada (ponta para trás, levemente acima).
const ROTACAO_GUARDA_ALTA := [236.0, 238.0, 235.0, 237.0]

const POSES := {
	"porte": [[Vector2(61, 52), -45.0]],
	"porte_walk": [[Vector2(61, 52), -45.0], [Vector2(62, 51), -43.0],
		[Vector2(61, 53), -45.0], [Vector2(61, 52), -47.0]],
}


## Fornece o nome exibido da definição.
func nome() -> String:
	return "haste"


## Fornece as poses associadas à postura.
func poses() -> Dictionary:
	return POSES


## Na guarda alta o punho vem do braço erguido do corpo de quem empunha.
func pose(anim: String, quadro: int, corpo: RefCounted = null) -> Array:
	if usa_braco_erguido(anim) and corpo != null:
		return [corpo.punho_guarda_alta(quadro), ROTACAO_GUARDA_ALTA[quadro % ROTACAO_GUARDA_ALTA.size()]]
	return super(anim, quadro, corpo)


## Indica se a animação utiliza o braço erguido.
func usa_braco_erguido(anim: String) -> bool:
	return anim in ["idle", "walk"]


## Escolhe o estilo aplicado ao golpe da arma.
func estilo_golpe(estilo_da_arma: String) -> String:
	return "artorias" if estilo_da_arma == "estocada" else estilo_da_arma


## Determina se a postura altera o arco do golpe.
func escala_arco() -> bool:
	return false


## Ajusta a oscilação da postura durante a passada.
func peso_passo() -> float:
	return 0.9


## Define se a arma é carregada fora do combate.
func transporta_fora_de_combate(slot: String) -> bool:
	return slot == "duas_maos"


## Curvado como o Artorias: bem inclinado na guarda e na passada.
func inclinacao_corpo(anim: String) -> float:
	return 0.10 if anim in ["idle", "walk"] else 0.06


## Define o rebaixamento do corpo nessa postura.
func agachamento(anim: String) -> float:
	return 0.12 if anim in ["idle", "walk"] else 0.0
