class_name RpgExplosaoChamas extends "res://rpg/magia/magia.gd"
## Explosão de Chamas (1º círculo, Evocação): leque de chamas em cone, 2d6 de fogo,
## Reflexos reduz à metade. Aprimoramento: +1 PM, +1d6.
## Visual: labareda larga saindo das mãos, brasas e calor tremendo a tela.


const SPRITE := preload("res://sprites/magias/explosao_chamas.png")


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "explosao_chamas"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Explosão de Chamas"


## Define o elemento aplicado ao efeito.
func elemento() -> String:
	return "fogo"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(1.0, 0.5, 0.15)


## Retorna a expressão de dados de dano.
func dados_de_dano() -> String:
	return "2d6"


## Identifica a resistência permitida ao alvo.
func resistencia() -> String:
	return "reflexos_metade"


## Define o efeito de aprimorar a conjuração.
func aprimoramento() -> Dictionary:
	return {"custo": 1, "dados": "1d6"}


## Fornece a duração e a amplitude do tremor.
func tremor() -> Vector2:
	return Vector2(0.24, 0.24)


## Executa a ação com o contexto de combate fornecido.
func executar(ctrl: Node, contexto: Dictionary) -> void:
	var frente: Vector2 = ctrl.frente()
	ctrl.efeito_magico(ctrl.m.level_root, ctrl.a_frente(2.8, 1.0), SPRITE, 4.7, 0.38, Vector3(frente.x, 0, frente.y))
	ctrl.arco(6.0, 0.45, cor())
	ctrl.arco(4.5, 0.55, Color(1.0, 0.85, 0.3))
	for i in 4:
		ctrl.particulas(ctrl.a_frente(1.0 + 1.2 * i, 0.9), cor().lerp(Color(1, 0.9, 0.4), 0.25 * i), 20, {"vida": 0.45, "vel": Vector2(1.5, 4.0), "gravidade": 3.0, "espalhar": 0.4 + 0.3 * i, "tamanho": 0.12})
	ctrl.particulas(ctrl.a_frente(4.3, 0.85), Color("#ffb13c"), 22, {
		"vida": 0.65, "vel": Vector2(2.4, 5.2), "gravidade": -5.0,
		"espalhar": 1.25, "tamanho": 0.07,
	})
	ctrl.clarao(ctrl.a_frente(2.0, 1.0), cor(), 3.5, 0.25)
	for e in ctrl.inimigos_no_cone(6.0, 0.45):
		causar_dano(ctrl, e, contexto)
	sacudir(ctrl)
