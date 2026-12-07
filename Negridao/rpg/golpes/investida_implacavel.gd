class_name RpgInvestidaImplacavel extends "res://rpg/golpes/golpe_habilidade.gd"
## Investida Implacável: avança em linha reta (como a manobra Investida de Tormenta20)
## e golpeia quem estiver no caminho. Corpo baixo na arrancada, estocada no fim,
## rastro de poeira e de fogo alaranjado.


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "investida_implacavel"


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.18, 0.50)


## Seleciona o estilo do golpe em perfil.
func estilo_lateral() -> String:
	return "estocada"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(1.0, 0.69, 0.31)


## Converte o tempo decorrido em fase do movimento.
func progresso(preparo: float, saida: float) -> float:
	if saida > 0.0:
		return lerpf(0.55, 0.99, smoothstep(0.70, 1.0, saida))
	return 0.5 * preparo


## De frente a estocada vem em direção à câmera: ponta apontando para baixo/frente.
func poses_frente() -> Array:
	return [[Vector2(46, 52), 88.0], [Vector2(48, 50), 95.0], [Vector2(57, 58), 135.0], [Vector2(56, 58), 128.0]]


## Calcula o deslocamento corporal durante o golpe.
func movimento_corpo(preparo: float, saida: float) -> Dictionary:
	var carga: float = preparo * (1.0 - saida)
	return {"avanco": 0.18 * carga, "giro": 0.32 * carga, "salto": 0.0, "agachamento": 0.15 * carga}


## Cria os efeitos de preparação da ação.
func efeitos_carga(ctrl: Node) -> void:
	# Poeira levantada pelos pés na arrancada.
	ctrl.particulas(ctrl.m.player.position + Vector3(0, 0.1, 0), Color(0.6, 0.55, 0.5), 16, {"vida": 0.5, "vel": Vector2(0.8, 2.0), "gravidade": -1.0, "espalhar": 0.6, "tamanho": 0.12})


## Cria os efeitos produzidos no contato.
func efeitos_impacto(ctrl: Node) -> void:
	ctrl.particulas(a_frente(ctrl, 0.8, 1.0), cor(), 24, {"vida": 0.45, "vel": Vector2(3.5, 7.0), "gravidade": -4.0, "tamanho": 0.07})
	ctrl.anel(a_frente(ctrl, 0.8, 0.1), 1.8, cor(), 0.35)
	ctrl.m.shake(0.14, 0.14)
