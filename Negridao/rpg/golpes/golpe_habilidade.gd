class_name RpgGolpeHabilidade extends RefCounted
## Golpe de habilidade (classe base). Cada habilidade de combate com arma herda desta
## classe e define só o que a diferencia: ritmo, arco da arma em cada vista (lado,
## frente, costas), como o corpo acompanha e os efeitos de carga e impacto.
##
## Convenção de ângulo da arma: 0° = lâmina 45° para cima e à frente; horário.
## Fases: `preparo` vai de 0 a 1 até o impacto; `saida` vai de 0 a 1 depois dele.


## Fornece o identificador persistido nas regras.
func id() -> String:
	return ""


## (duração do preparo até o impacto, duração da recuperação) em segundos.
func tempos() -> Vector2:
	return Vector2(0.14, 0.30)


## Estilo de golpe (rpg/armas/estilos_golpe.gd) usado na vista lateral.
## Vazio = o estilo da própria arma.
func estilo_lateral() -> String:
	return ""


## Fase 0..1 usada para escolher o quadro do corpo e da arma.
func progresso(preparo: float, saida: float) -> float:
	return 0.5 * (preparo + saida)


## Arma vista de frente (personagem olhando para a câmera): [punho, rotação] por quadro 0..3.
func poses_frente() -> Array:
	return [[Vector2(44, 40), -75.0], [Vector2(43, 36), -95.0], [Vector2(58, 58), 100.0], [Vector2(56, 60), 122.0]]


## Arma vista de frente ou de costas na fase 0..1 (de costas é o espelho da frente).
## `animacao_arma` (AnimacaoArma) torna o arco único por arma: a amplitude do tamanho
## e o ajuste próprio da arma entram também nas vistas de frente e de costas.
func pose_vertical(dir: String, fase: float, animacao_arma: RefCounted = null) -> Array:
	var poses: Array = poses_frente()
	var quadro: int = clampi(int(fase * poses.size()), 0, poses.size() - 1)
	var pose: Array = poses[quadro]
	var rotacao: float = float(pose[1])
	if animacao_arma != null:
		var postura = animacao_arma.postura
		var amplitude: float = postura.amplitude() if postura.escala_arco() else 1.0
		rotacao = 45.0 + (rotacao - 45.0) * amplitude + animacao_arma.ajuste * [0.5, 0.75, 1.0, 1.25][quadro]
	if dir == "up":
		return [Vector2(118.0 - pose[0].x, pose[0].y), 270.0 - rotacao]
	return [pose[0], rotacao]


## De costas a arma passa atrás do corpo, exceto no preparo, quando sobe por cima da cabeça.
func arma_atras_do_corpo(dir: String, fase: float) -> bool:
	return dir == "up" and fase >= 0.5


## Corpo no golpe: {"avanco", "giro", "salto", "agachamento"} (giro positivo inclina à frente).
func movimento_corpo(_preparo: float, saida: float) -> Dictionary:
	return {"avanco": 0.22 * sin(saida * PI), "giro": 0.0, "salto": 0.0, "agachamento": 0.0}


## Cor dos efeitos.
func cor() -> Color:
	return Color.WHITE


## Efeitos ao começar o golpe (carga). `ctrl` é o controller do RPG.
func efeitos_carga(_ctrl: Node) -> void:
	pass


## Efeitos no impacto.
func efeitos_impacto(ctrl: Node) -> void:
	ctrl.faiscas(ctrl.m.player.position + Vector3(0, 1.0, 0), cor(), 12)


## Ponto à frente do jogador, a `dist` metros, na altura `y`.
static func a_frente(ctrl: Node, dist: float, y := 1.0) -> Vector3:
	var f: Vector2 = ctrl.frente()
	return ctrl.m.player.position + Vector3(f.x * dist, y, f.y * dist)
