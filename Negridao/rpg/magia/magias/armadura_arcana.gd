class_name RpgArmaduraArcana extends "res://rpg/magia/magia.gd"
## Armadura Arcana (1º círculo, Abjuração): +5 na Defesa pela cena.
## Visual: hexágonos de energia que se fecham em volta do corpo.


const SPRITE := preload("res://sprites/magias/armadura_arcana.png")


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "armadura_arcana"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Armadura Arcana"


## Identifica a escola da magia.
func escola() -> String:
	return "Abjuração"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(0.45, 0.8, 1.0)


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.25, 0.25)


## "Cena" em tempo de jogo.
const DURACAO_CENA := 300.0


## Executa a ação com o contexto de combate fornecido.
func executar(ctrl: Node, _contexto: Dictionary) -> void:
	ctrl.rules.buffs["armadura_arcana"] = {"t": DURACAO_CENA, "defesa": 5}
	var pos: Vector3 = ctrl.m.player.position
	ctrl.efeito_magico(ctrl.m.player, Vector3(0, 1.15, 0), SPRITE, 2.0, 0.65)
	ctrl.anel(pos, 1.6, cor(), 0.5)
	ctrl.disco(pos, 1.1, cor(), 0.4)
	ctrl.particulas(pos + Vector3(0, 1.0, 0), cor(), 40, {"vida": 0.6, "vel": Vector2(-2.5, -1.0), "gravidade": 0.0, "espalhar": 1.4, "tamanho": 0.08})
	ctrl.particulas(pos + Vector3(0, 0.2, 0), Color("#bdfcff"), 20, {
		"vida": 0.7, "vel": Vector2(0.7, 2.1), "gravidade": 2.6,
		"espalhar": 0.7, "tamanho": 0.05,
	})
	ctrl.m.float_text(pos + Vector3(0, 2.6, 0), "+5 Defesa", cor())
