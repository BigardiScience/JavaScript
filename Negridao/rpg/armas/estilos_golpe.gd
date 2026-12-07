class_name RpgEstilosGolpe extends RefCounted
## Catálogo dos estilos de golpe. Para criar um estilo novo basta registrá-lo aqui;
## armas e posturas o referenciam pelo nome.

const EstiloGolpe := preload("res://rpg/armas/estilo_golpe.gd")

static var _estilos := {}


## Resolve o estilo registrado pelo nome.
static func obter(nome: String) -> EstiloGolpe:
	if _estilos.is_empty():
		_registrar_padrao()
	return _estilos.get(nome, _estilos["corte"])


## Consulta se o estilo está registrado.
static func existe(nome: String) -> bool:
	if _estilos.is_empty():
		_registrar_padrao()
	return _estilos.has(nome)


## Associa um nome à definição do estilo de golpe.
static func registrar(estilo: EstiloGolpe) -> void:
	_estilos[estilo.nome] = estilo


static func _registrar_padrao() -> void:
	# Corte diagonal: ergue por trás da cabeça e desce cruzando o corpo.
	registrar(EstiloGolpe.new("corte", [[-62.0, -4.0, -4.0], [-38.0, -2.0, -6.0], [72.0, 5.0, 1.0], [108.0, 2.0, 3.0]], 0.10, 0.02))
	# Estocada: recolhe o braço e projeta a ponta reta para a frente.
	registrar(EstiloGolpe.new("estocada", [[40.0, -8.0, 0.0], [43.0, -5.0, -1.0], [46.0, 11.0, -1.0], [49.0, 6.0, 0.0]], 0.22, 0.0))
	# Machado carrega de trás e termina com uma varrida ampla.
	registrar(EstiloGolpe.new("machado", [[-78.0, -5.0, -4.0], [-133.0, -8.0, -8.0], [78.0, 8.0, 2.0], [134.0, 6.0, 5.0]], 0.17, 0.11, 0.05))
	# Esmagamento: arma bem acima da cabeça e pancada vertical no chão.
	registrar(EstiloGolpe.new("esmagar", [[-96.0, -5.0, -8.0], [-118.0, -3.0, -10.0], [84.0, 5.0, 4.0], [122.0, 3.0, 6.0]], 0.06, 0.05, 0.06))
	# Ceifada: lâmina baixa atrás do corpo e varrida horizontal para cima.
	registrar(EstiloGolpe.new("ceifar", [[158.0, -6.0, 3.0], [128.0, -3.0, 1.0], [44.0, 7.0, -1.0], [-14.0, 4.0, -4.0]], 0.08, -0.04))
	# Punhalada: golpe curto e rápido, quase sem preparo.
	registrar(EstiloGolpe.new("punhalada", [[62.0, -3.0, 1.0], [54.0, 0.0, 0.0], [38.0, 8.0, -2.0], [30.0, 3.0, -1.0]], 0.16, 0.0))
	# Giro: a arma dá uma volta completa ao redor do punho.
	registrar(EstiloGolpe.new("giro", [[-122.0, -2.0, -3.0], [0.0, 0.0, -5.0], [122.0, 5.0, 0.0], [238.0, 2.0, 2.0]], 0.04, 0.03))
	# Artorias (Dark Souls): haste arrastada baixa, sobe por cima da cabeça num arco
	# largo e termina numa estocada à frente.
	registrar(EstiloGolpe.new("artorias", [[190.0, -3.0, 1.0], [280.0, -1.0, -6.0], [405.0, 11.0, -1.0], [412.0, 6.0, 0.0]], 0.20, 0.04))
