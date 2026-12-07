class_name RpgGolpeDevastador extends "res://rpg/golpes/golpe_habilidade.gd"
## Golpe Devastador: arco largo e pesado que atordoa. O corpo carrega para trás,
## ergue a arma e varre a frente inteira; o chão racha em brasas douradas.


## Fornece o identificador persistido nas regras.
func id() -> String:
	return "golpe_devastador"


## Informa a duração das fases da ação.
func tempos() -> Vector2:
	return Vector2(0.27, 0.37)


## Seleciona o estilo do golpe em perfil.
func estilo_lateral() -> String:
	return "ceifar"


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(1.0, 0.82, 0.48)


## Segura o preparo mais tempo (carga) antes de soltar o golpe.
func progresso(preparo: float, saida: float) -> float:
	var p: float = 0.5 * (preparo + saida)
	return p * 0.45 if saida == 0.0 else p


## Define a sequência de poses na vista frontal.
func poses_frente() -> Array:
	return [[Vector2(40, 44), -120.0], [Vector2(38, 41), -142.0], [Vector2(74, 52), 30.0], [Vector2(77, 55), 52.0]]


## Calcula o deslocamento corporal durante o golpe.
func movimento_corpo(preparo: float, saida: float) -> Dictionary:
	var carga: float = preparo * (1.0 - saida)
	return {"avanco": 0.10 * sin(saida * PI), "giro": -0.20 * carga + 0.32 * sin(saida * PI), "salto": 0.28 * carga, "agachamento": 0.08 * sin(saida * PI)}


## Cria os efeitos de preparação da ação.
func efeitos_carga(ctrl: Node) -> void:
	# Brasas sobem em volta do corpo enquanto ele carrega.
	ctrl.particulas(ctrl.m.player.position + Vector3(0, 0.3, 0), cor(), 22, {"vida": 0.6, "vel": Vector2(0.8, 2.2), "gravidade": 3.0, "espalhar": 0.9, "tamanho": 0.06})
	ctrl.anel(ctrl.m.player.position, 1.4, cor(), 0.3)


## Cria os efeitos produzidos no contato.
func efeitos_impacto(ctrl: Node) -> void:
	var centro: Vector3 = a_frente(ctrl, 1.6, 0.1)
	ctrl.anel(centro, 2.6, cor(), 0.5)
	ctrl.disco(centro, 1.4, Color(1.0, 0.55, 0.2), 0.35)
	# Estilhaços do chão e brasas.
	ctrl.particulas(centro, Color(0.55, 0.45, 0.35), 20, {"vida": 0.6, "vel": Vector2(3.0, 6.5), "gravidade": -12.0, "tamanho": 0.1})
	ctrl.particulas(centro + Vector3(0, 0.4, 0), cor(), 26, {"vida": 0.7, "vel": Vector2(2.0, 5.0), "gravidade": -2.0, "tamanho": 0.06})
	ctrl.m.shake(0.22, 0.18)
