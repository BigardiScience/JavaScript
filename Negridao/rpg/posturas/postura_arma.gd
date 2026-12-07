class_name RpgPosturaArma extends RefCounted
## Postura base de quem empunha uma arma. Cada tamanho de arma herda desta classe e
## sobrescreve só o que muda. Qualquer personagem que use o Paper Doll recebe a mesma
## postura, então novos heróis herdam guarda, passada, transporte e peso do golpe.
##
## Convenção de ângulo: 0° = lâmina 45° para cima e à frente; cresce no sentido horário.

## Nome curto usado em saves, testes e depuração.
func nome() -> String:
	return "media"


## Poses que substituem o perfil da arma: animação → lista de [posição do punho, rotação].
## Vazio = usa o perfil próprio da arma (Shirogane, montante...) ou a guarda padrão.
func poses() -> Dictionary:
	return {}


## Pose para a animação/quadro, ou [] se esta postura não define essa animação.
## `corpo` (CorpoHumanoide) dá os pontos do sprite quando o braço é desenhado.
func pose(anim: String, quadro: int, _corpo: RefCounted = null) -> Array:
	var lista: Array = poses().get(anim, [])
	if lista.is_empty():
		return []
	return lista[clampi(quadro, 0, lista.size() - 1)]


## Multiplica o arco do golpe em torno da guarda (pequena corta curto, grande corta largo).
func amplitude() -> float:
	return 1.0


## Graus a mais no preparo (quadros 0 e 1): negativo ergue a arma acima da cabeça.
func preparo_extra() -> float:
	return 0.0


## Estilo de golpe usado; por padrão o da própria arma.
func estilo_golpe(estilo_da_arma: String) -> String:
	return estilo_da_arma


## Se a amplitude se aplica ao estilo (estilos coreografados quadro a quadro ficam fixos).
func escala_arco() -> bool:
	return true


## Peso da passada: <1 leve e saltitante, >1 pesada.
func peso_passo() -> float:
	return 1.0


## Fora de combate a arma vai transportada (ombro, cajado...)?
func transporta_fora_de_combate(slot: String) -> bool:
	return false


## O transporte usa o braço desenhado sobre o ombro (quadro "porte_ombro")?
func braco_no_ombro() -> bool:
	return false


## Em combate o braço é desenhado erguido (guarda alta) nesta animação?
func usa_braco_erguido(_anim: String) -> bool:
	return false


## Inclinação do tronco para a frente (radianos) com a arma sacada.
func inclinacao_corpo(_anim: String) -> float:
	return 0.0


## Quanto o corpo agacha (0..1) com a arma sacada.
func agachamento(_anim: String) -> float:
	return 0.0
