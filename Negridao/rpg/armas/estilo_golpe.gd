class_name RpgEstiloGolpe extends RefCounted
## Um estilo de golpe: o movimento da arma em quatro quadros-chave (preparo, carga,
## impacto, saída) e o quanto o corpo acompanha. Dados puros, sem estado de jogo.
##
## Convenção de ângulo: 0° = lâmina 45° para cima e à frente; cresce no sentido horário.

var nome: String
## Por quadro: [rotação, avanço x do punho, elevação y do punho].
var quadros: Array
## Avanço do corpo no impacto (unidades de mundo, multiplicado pelo alcance da arma).
var avanco: float
## Giro do tronco no impacto (radianos; positivo = inclina para a frente).
var giro_corpo: float
## Agachamento curto logo após o impacto (pancadas pesadas).
var pancada: float


func _init(nome_estilo: String, quadros_chave: Array, avanco_corpo: float, giro: float, agachamento: float = 0.0) -> void:
	nome = nome_estilo
	quadros = quadros_chave
	avanco = avanco_corpo
	giro_corpo = giro
	pancada = agachamento


## Obtém o quadro visual correspondente à pose solicitada.
func quadro(indice: int) -> Array:
	return quadros[clampi(indice, 0, quadros.size() - 1)]


## Movimento do corpo na fase 0..1 do golpe.
func movimento_corpo(fase: float, alcance: float) -> Dictionary:
	var impulso: float = sin(clampf(fase, 0.0, 1.0) * PI)
	return {
		"avanco": avanco * alcance * impulso,
		"giro": giro_corpo * impulso,
		"agachamento": pancada * smoothstep(0.5, 0.75, fase) * (1.0 - smoothstep(0.75, 1.0, fase)),
	}
