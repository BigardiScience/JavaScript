class_name RpgAnimacaoArma extends RefCounted
## Animação de UMA arma: junta o estilo de golpe dela, a postura do seu tamanho e o
## ajuste próprio (ângulo e alcance) que impede duas armas de repetirem o mesmo arco.
## É o único ponto que o Paper Doll e o main consultam para animar uma arma.

const EstilosGolpe := preload("res://rpg/armas/estilos_golpe.gd")
const EstiloGolpe := preload("res://rpg/armas/estilo_golpe.gd")

var id: String
var estilo: EstiloGolpe
var postura: RefCounted
## Graus somados ao arco (crescem até o impacto).
var ajuste: float
## Multiplicador de alcance do punho e do avanço do corpo.
var alcance: float


func _init(id_arma: String, estilo_da_arma: String, postura_da_arma: RefCounted, ajuste_angulo: float, multiplicador_alcance: float) -> void:
	id = id_arma
	postura = postura_da_arma
	estilo = EstilosGolpe.obter(postura.estilo_golpe(estilo_da_arma))
	ajuste = ajuste_angulo
	alcance = multiplicador_alcance


## [posição do punho, rotação] no quadro 0..3 do golpe, partindo da guarda `punho`.
## `estilo_forcado` troca o estilo (ex.: habilidade que varre mesmo com arma de estocada).
func pose_golpe(quadro: int, punho: Vector2, estilo_forcado: String = "") -> Array:
	var indice: int = clampi(quadro, 0, 3)
	var estilo_usado: EstiloGolpe = EstilosGolpe.obter(estilo_forcado) if not estilo_forcado.is_empty() else estilo
	var passo: Array = estilo_usado.quadro(indice)
	var amplitude: float = postura.amplitude() if postura.escala_arco() else 1.0
	# O arco é escalado em torno da guarda (45°): mesmo estilo, alcance do tamanho.
	var angulo: float = 45.0 + (float(passo[0]) - 45.0) * amplitude + ajuste * [0.5, 0.75, 1.0, 1.25][indice]
	if indice <= 1:
		angulo += postura.preparo_extra()
	var deslocamento := Vector2(passo[1], passo[2]) * alcance * (0.75 + 0.25 * amplitude)
	return [punho + deslocamento, angulo]


const Vistas := preload("res://rpg/corpos/vistas_combate.gd")
# Nas armas de duas mãos, os valores descrevem o centro da empunhadura,
# partir do qual as duas mãos são aplicadas ao mesmo cabo rígido.
const TRILHAS_DUPLAS := {
	"corte": [[-44.0, -3.0, -5.0], [-103.0, -5.0, -10.0], [61.0, 7.0, -2.0], [113.0, 5.0, 5.0]],
	"machado": [[-95.0, -4.0, -6.0], [-147.0, -7.0, -11.0], [72.0, 7.0, 2.0], [132.0, 8.0, 6.0]],
	"esmagar": [[-72.0, -3.0, -6.0], [-109.0, -3.0, -12.0], [94.0, 5.0, 7.0], [121.0, 6.0, 9.0]],
	"estocada": [[43.0, -8.0, 2.0], [45.0, -10.0, 0.0], [48.0, 15.0, 0.0], [45.0, 9.0, 1.0]],
	"artorias": [[58.0, -6.0, 2.0], [47.0, -10.0, -2.0], [45.0, 14.0, -1.0], [49.0, 8.0, 1.0]],
	"ceifar": [[128.0, -5.0, 5.0], [174.0, -8.0, 2.0], [29.0, 9.0, -3.0], [-16.0, 7.0, -6.0]],
	"giro": [[-94.0, -7.0, 1.0], [-33.0, -8.0, -6.0], [119.0, 6.0, -3.0], [213.0, 8.0, 4.0]],
}
const TEMPO_CHAVES := [0.0, 0.12, 0.28, 0.50, 0.75, 1.0]


## Mantém a trajetória de corte no plano da tela e projeta o alcance em
## profundidade nas estocadas. A recuperação termina exatamente na guarda.
func chaves_golpe(vista: String, guarda: Array, estilo_forcado: String, duas_maos: bool) -> Array:
	var estilo_usado := EstilosGolpe.obter(estilo_forcado) if not estilo_forcado.is_empty() else estilo
	var nome := estilo_usado.nome
	var rumo := Vistas.angulo(vista)
	var lado := sin(rumo)
	var profundidade := cos(rumo)
	var estocada := nome in ["estocada", "punhalada", "artorias"]
	var sinal := -1.0 if lado < -0.1 or (absf(lado) < 0.1 and profundidade < 0.0) else 1.0
	var posicoes: Array = [guarda]
	for i in 4:
		var passo: Array = TRILHAS_DUPLAS.get(nome, TRILHAS_DUPLAS["corte"])[i] if duas_maos else estilo_usado.quadro(i)
		var pose := pose_golpe(i, guarda[0], estilo_forcado)
		var angulo: float = float(passo[0]) + ajuste * 0.55 if duas_maos else pose[1]
		var punho: Vector2 = Vector2(59, 48).lerp(guarda[0], 0.54) if duas_maos else guarda[0]
		var x: float = float(passo[1]) * alcance
		var y: float = float(passo[2])
		if estocada:
			punho += Vector2(lado * x, profundidade * x * 0.59 + y)
			angulo = lerpf(angulo, 69.0 + y * 2.2, absf(profundidade) * 0.83)
		else:
			var abertura := 0.88 if duas_maos else 1.05
			punho += Vector2(x * sinal * abertura, y + profundidade * x * 0.24)
			angulo -= profundidade * 22.0
		if sinal < 0.0:
			angulo = 270.0 - angulo
		posicoes.append([punho, angulo])
	posicoes.append(guarda)
	return posicoes


## Transfere a trajetória da guarda frontal para a guarda de costas.
## A altura na tela e o giro se espelham em torno da empunhadura de descanso.
static func espelhar_chaves_em_profundidade(chaves: Array, guarda_de_costas: Array) -> Array:
	var guarda_frontal: Array = chaves[0]
	var espelho: Array = []
	for pose in chaves:
		var deslocamento: Vector2 = pose[0] - guarda_frontal[0]
		var giro: float = pose[1] - guarda_frontal[1]
		espelho.append([guarda_de_costas[0] + Vector2(deslocamento.x, -deslocamento.y), guarda_de_costas[1] - giro])
	return espelho


## Amostra o golpe na fase normalizada fornecida.
static func interpolar_golpe(posicoes: Array, fase: float) -> Array:
	var trecho := 0
	while trecho < TEMPO_CHAVES.size() - 2 and fase >= TEMPO_CHAVES[trecho + 1]:
		trecho += 1
	var t := inverse_lerp(float(TEMPO_CHAVES[trecho]), float(TEMPO_CHAVES[trecho + 1]), clampf(fase, 0.0, 1.0))
	# Preparação e volta suaves. A lâmina acelera até o ponto de contato (0.50).
	var peso := smoothstep(0.0, 1.0, t)
	if trecho == 2:
		peso = pow(t, 1.45)
	elif trecho == 3:
		peso = 1.0 - (1.0 - t) * (1.0 - t)
	var inicio: Array = posicoes[trecho]
	var fim: Array = posicoes[trecho + 1]
	var giro := lerpf(float(inicio[1]), float(fim[1]), peso)
	if trecho == 0 or trecho == TEMPO_CHAVES.size() - 2:
		giro = rad_to_deg(lerp_angle(deg_to_rad(inicio[1]), deg_to_rad(fim[1]), peso))
	return [inicio[0].lerp(fim[0], peso), giro]


## Como o corpo acompanha o golpe na fase 0..1: avanço, giro do tronco e agachamento.
func movimento_corpo(fase: float, estilo_forcado := "") -> Dictionary:
	var estilo_usado := EstilosGolpe.obter(estilo_forcado) if not estilo_forcado.is_empty() else estilo
	return estilo_usado.movimento_corpo(fase, alcance)
