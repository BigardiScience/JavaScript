class_name RpgRaioArcano extends "res://rpg/magia/magia.gd"
## Raio Arcano (poder de arcanista): 1d8 de essência em alcance curto, +1d8 a cada nível
## ímpar, sem custo em PM. Visual: feixe de energia que estala até o alvo.


const SPRITE := preload("res://sprites/magias/raio_arcano.png")


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "raio_arcano"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Raio Arcano"


## Define o elemento aplicado ao efeito.
func elemento() -> String:
	return "essencia"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(0.75, 0.6, 1.0)


## Retorna o custo em PM antes dos aprimoramentos.
func custo_base() -> int:
	return 0


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.16, 0.20)


## Determina os dados de dano adicionais pelo nível.
func dados_por_nivel(nivel: int) -> String:
	return "%dd8" % ((maxi(1, nivel) + 1) / 2)


## Retorna a expressão de dados de dano.
func dados_de_dano() -> String:
	return "1d8"


## Cria os efeitos de preparação da ação.
func efeitos_carga(ctrl: Node) -> void:
	ctrl.particulas(ctrl.a_frente(0.5, 1.2), cor(), 14, {"vida": 0.2, "vel": Vector2(0.3, 1.0), "gravidade": 0.0, "tamanho": 0.05})


## Executa a ação com o contexto de combate fornecido.
func executar(ctrl: Node, contexto: Dictionary) -> void:
	var alvo = ctrl.m.nearest_enemy(ctrl.m.player.position, 9.0)
	var destino: Vector3 = alvo.position + Vector3(0, 1.0, 0) if alvo else ctrl.a_frente(9.0, 1.0)
	ctrl.feixe(ctrl.a_frente(0.5, 1.2), destino, cor(), 0.23, SPRITE)
	if alvo:
		var dano: float = float(ctrl.rules.rolar(dados_por_nivel(int(contexto["nivel"]))))
		ctrl.ferir_magia(alvo, dano, elemento(), cor())
