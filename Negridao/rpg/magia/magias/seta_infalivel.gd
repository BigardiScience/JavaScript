class_name RpgSetaInfalivel extends "res://rpg/magia/magia.gd"
## Seta Infalível de Talude (1º círculo, Evocação): duas setas de energia, 1d4+1 de
## essência cada, que nunca erram. Aprimoramento: +2 PM, +1 seta.
## Visual: setas violetas que fazem curvas no ar antes de cravar no alvo.


const SPRITE := preload("res://sprites/magias/seta_infalivel.png")


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "seta_infalivel"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Seta Infalível de Talude"


## Define o elemento aplicado ao efeito.
func elemento() -> String:
	return "essencia"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(0.82, 0.55, 1.0)


## Retorna a expressão de dados de dano.
func dados_de_dano() -> String:
	return "1d4"


## Define o efeito de aprimorar a conjuração.
func aprimoramento() -> Dictionary:
	return {"custo": 2, "setas": 1}


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.22, 0.28)


## Fornece a duração e a amplitude do tremor.
func tremor() -> Vector2:
	return Vector2(0.05, 0.06)


## Executa a ação com o contexto de combate fornecido.
func executar(ctrl: Node, contexto: Dictionary) -> void:
	var setas: int = 2 + int(contexto.get("aprimoramentos", 0))
	var alvo = ctrl.m.nearest_enemy(ctrl.m.player.position, 18.0)
	for i in setas:
		var curva: float = (float(i) - float(setas - 1) * 0.5) * 1.6
		ctrl.projetil_magico(ctrl.a_frente(0.6, 1.3), alvo, cor(), 0.32 + 0.05 * i, curva, _acertar.bind(ctrl), SPRITE)


func _acertar(acertado: Actor, ctrl: Node) -> void:
	if acertado == null or acertado.dead:
		return
	ctrl.ferir_magia(acertado, float(ctrl.rules.rolar("1d4") + 1), elemento(), cor())
	ctrl.particulas(acertado.position + Vector3(0, 1.0, 0), cor(), 16, {"vida": 0.34, "vel": Vector2(2.0, 4.0), "gravidade": 0.0, "tamanho": 0.06})
	sacudir(ctrl)
