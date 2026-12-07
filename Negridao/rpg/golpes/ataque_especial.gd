class_name RpgAtaqueEspecial extends "res://rpg/golpes/golpe_habilidade.gd"
## Ataque Especial (Tormenta20, guerreiro 1º nível): gasta PM para somar +4 no ataque
## ou no dano por PM, até o limite do nível (+4 no 1º, +8 no 5º, +12 no 9º, +16 no 13º,
## +20 no 17º). Visual: corte rápido e preciso, a lâmina brilha e risca um arco de luz.


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "ataque_especial"


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.14, 0.30)


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(1.0, 1.0, 1.0)


## Calcula o deslocamento corporal durante o golpe.
func movimento_corpo(_preparo: float, saida: float) -> Dictionary:
	return {"avanco": 0.22 * sin(saida * PI), "giro": 0.04 * sin(saida * PI), "salto": 0.0, "agachamento": 0.0}


## Cria os efeitos de preparação da ação.
func efeitos_carga(ctrl: Node) -> void:
	# Brilho na lâmina: faíscas brancas sobem da mão.
	ctrl.particulas(a_frente(ctrl, 0.4, 1.3), cor(), 10, {"vida": 0.35, "vel": Vector2(0.6, 1.6), "gravidade": 2.0, "tamanho": 0.06})


## Cria os efeitos produzidos no contato.
func efeitos_impacto(ctrl: Node) -> void:
	ctrl.particulas(a_frente(ctrl, 1.2, 1.0), cor(), 18, {"vida": 0.4, "vel": Vector2(3.0, 6.0), "gravidade": -6.0, "tamanho": 0.07})
	ctrl.m.shake(0.06, 0.08)
