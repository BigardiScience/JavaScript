class_name RpgBolaDeFogo extends "res://rpg/magia/magia.gd"
## Bola de Fogo (2º círculo, Evocação): explosão de 6m de raio, 6d6 de fogo, Reflexos
## reduz à metade. Aprimoramento: +2 PM, +2d6 (um arcanista de 11º nível gasta até
## 11 PM e causa 14d6). Visual: esfera que cresce na mão, voa e explode num cogumelo
## de fogo com onda de choque, clarão e tremor forte.


const SPRITE := preload("res://sprites/magias/bola_de_fogo.png")


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "bola_de_fogo"


## Fornece o nome exibido da definição.
func nome() -> String:
	return "Bola de Fogo"


## Indica o círculo necessário à conjuração.
func circulo() -> int:
	return 2


## Define o elemento aplicado ao efeito.
func elemento() -> String:
	return "fogo"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(1.0, 0.42, 0.1)


## Retorna a expressão de dados de dano.
func dados_de_dano() -> String:
	return "6d6"


## Identifica a resistência permitida ao alvo.
func resistencia() -> String:
	return "reflexos_metade"


## Define o efeito de aprimorar a conjuração.
func aprimoramento() -> Dictionary:
	return {"custo": 2, "dados": "2d6"}


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.45, 0.40)


## Fornece a duração e a amplitude do tremor.
func tremor() -> Vector2:
	return Vector2(0.52, 0.42)


const RAIO := 6.0


## Cria os efeitos de preparação da ação.
func efeitos_carga(ctrl: Node) -> void:
	super(ctrl)
	ctrl.particulas(ctrl.a_frente(0.6, 1.4), cor(), 34, {"vida": tempos().x, "vel": Vector2(-1.5, -0.5), "gravidade": 0.0, "espalhar": 0.9, "tamanho": 0.09})


## Executa a ação com o contexto de combate fornecido.
func executar(ctrl: Node, contexto: Dictionary) -> void:
	var alvo = ctrl.m.nearest_enemy(ctrl.m.player.position, 30.0)
	var ponto: Vector3 = alvo.position if alvo else ctrl.a_frente(8.0, 0.0)
	ctrl.alerta(ponto, RAIO, cor(), 0.3)
	ctrl.projetil_magico(ctrl.a_frente(0.6, 1.4), null, cor(), 0.3, 0.0, _explodir.bind(ctrl, ponto, contexto), SPRITE, ponto + Vector3(0, 1.0, 0))


func _explodir(_acertado: Actor, ctrl: Node, ponto: Vector3, contexto: Dictionary) -> void:
	ctrl.efeito_magico(ctrl.m.level_root, ponto + Vector3(0, 2.1, 0), SPRITE, 4.8, 0.55)
	ctrl.disco(ponto, RAIO, cor(), 0.5)
	ctrl.anel(ponto, RAIO, Color(1, 0.85, 0.4), 0.6)
	ctrl.anel(ponto, RAIO * 0.6, cor(), 0.4)
	ctrl.particulas(ponto + Vector3(0, 0.5, 0), cor(), 76, {"vida": 0.8, "vel": Vector2(3.0, 9.0), "gravidade": -3.0, "espalhar": 1.5, "tamanho": 0.16})
	ctrl.particulas(ponto + Vector3(0, 2.0, 0), Color(0.28, 0.22, 0.27), 38, {"vida": 1.2, "vel": Vector2(1.0, 3.0), "gravidade": 1.5, "espalhar": 2.0, "tamanho": 0.22})
	ctrl.particulas(ponto + Vector3(0, 0.8, 0), Color("#ffe4a1"), 34, {
		"vida": 0.55, "vel": Vector2(5.5, 11.0), "gravidade": -9.0,
		"espalhar": 0.65, "tamanho": 0.08,
	})
	ctrl.clarao(ponto + Vector3(0, 1.5, 0), Color("#ff9f57"), 6.5, 0.32)
	for e in ctrl.inimigos_em(ponto, RAIO):
		causar_dano(ctrl, e, contexto)
	sacudir(ctrl)
