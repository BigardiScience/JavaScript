class_name RpgAtaquesArmas extends RefCounted
## Catálogo de animação das armas e fachada do subsistema de armas.
##
## Arquitetura (rpg/armas, rpg/posturas, rpg/corpos):
## - EstiloGolpe (rpg/armas/estilo_golpe.gd): movimento da arma e do corpo num golpe.
## - PosturaArma (rpg/posturas/postura_arma.gd) e herdeiras por tamanho de arma:
##   guarda, passada, transporte, peso do golpe e postura do tronco.
## - CorpoHumanoide (rpg/corpos/corpo_humanoide.gd) e herdeiras por personagem:
##   braço no ombro, mão própria e paleta da manga.
## - AnimacaoArma (rpg/armas/animacao_arma.gd): junta estilo + postura + ajuste de UMA arma.
## Para uma arma nova: uma linha em ARMAS (e em CLASSES se não for média).
## Para um tamanho novo: uma classe em rpg/posturas herdando PosturaArma e uma linha em POSTURAS.

const AnimacaoArma := preload("res://rpg/armas/animacao_arma.gd")

## Arma → [estilo de golpe, ajuste de ângulo, multiplicador de alcance]
const ARMAS := {
	"shirogane": ["corte", 14.0, 1.15],
	"montante": ["corte", 6.0, 1.30],
	"espada_longa": ["corte", 0.0, 1.0],
	"espada_longa_cruel": ["corte", -9.0, 1.05],
	"espada_curta": ["corte", 11.0, 0.85],
	"lamina_dragao_azul": ["corte", 5.0, 1.10],
	"cimitarra": ["corte", -17.0, 0.95],
	"adaga": ["punhalada", 0.0, 1.0],
	"florete": ["estocada", -6.0, 1.20],
	"lanca": ["estocada", 0.0, 1.35],
	"pique": ["estocada", 4.0, 1.55],
	"tridente": ["estocada", 9.0, 1.30],
	"clava": ["esmagar", -8.0, 0.90],
	"maca": ["esmagar", 0.0, 1.0],
	"martelo_guerra": ["esmagar", 12.0, 1.05],
	"picareta": ["esmagar", 18.0, 1.05],
	"machadinha": ["machado", -15.0, 0.85],
	"machado_batalha": ["machado", 3.0, 1.10],
	"tacape": ["esmagar", -4.0, 1.25],
	"machado_guerra": ["machado", 9.0, 1.35],
	"foice": ["ceifar", 0.0, 0.90],
	"gadanho": ["ceifar", 10.0, 1.30],
	"alabarda": ["ceifar", -8.0, 1.40],
	"alfange": ["ceifar", 18.0, 1.15],
	"mangual": ["giro", 0.0, 1.0],
	"bordao": ["giro", 15.0, 1.20],
	"cajado_arcano": ["esmagar", 11.0, 1.15],
}

## Mantém a API antiga: GOLPES.has(id) diz se a arma tem animação própria.
const GOLPES := ARMAS

## Tamanho da arma: muda a guarda, a passada, o transporte e o peso do golpe.
## Armas fora desta lista são médias.
const CLASSES := {
	"adaga": "pequena", "espada_curta": "pequena", "machadinha": "pequena", "foice": "pequena",
	"lanca": "haste", "pique": "haste", "tridente": "haste", "alabarda": "haste", "bordao": "haste", "cajado_arcano": "haste",
	"shirogane": "grande", "montante": "grande", "tacape": "grande", "machado_guerra": "grande",
	"gadanho": "grande", "alfange": "grande",
}

## Cada tamanho é uma classe de postura herdada de PosturaArma.
const POSTURAS := {
	"pequena": preload("res://rpg/posturas/postura_pequena.gd"),
	"media": preload("res://rpg/posturas/postura_media.gd"),
	"haste": preload("res://rpg/posturas/postura_haste.gd"),
	"grande": preload("res://rpg/posturas/postura_grande.gd"),
}

static var _posturas := {}
static var _animacoes := {}


## Tamanho da arma ("pequena", "media", "haste", "grande") ou "" se desconhecida.
static func classe(id: String) -> String:
	return CLASSES.get(id, "media") if ARMAS.has(id) else ""


## Postura compartilhada do tamanho da arma; null para id desconhecido.
static func postura(id: String) -> RefCounted:
	var tamanho: String = classe(id)
	if tamanho.is_empty():
		return null
	if not _posturas.has(tamanho):
		_posturas[tamanho] = POSTURAS[tamanho].new()
	return _posturas[tamanho]


## Animação completa da arma (cacheada); null para id desconhecido.
static func animacao(id: String) -> AnimacaoArma:
	if not ARMAS.has(id):
		return null
	if not _animacoes.has(id):
		var dados: Array = ARMAS[id]
		_animacoes[id] = AnimacaoArma.new(id, dados[0], postura(id), float(dados[1]), float(dados[2]))
	return _animacoes[id]


## [posição do punho, rotação] do quadro de golpe (atalho usado pelo Paper Doll).
## `estilo` força outro estilo de golpe (habilidades como o Golpe Devastador).
static func pose(id: String, quadro: int, punho: Vector2, estilo: String = "") -> Array:
	var anim: AnimacaoArma = animacao(id)
	if anim == null:
		anim = AnimacaoArma.new(id, "corte", POSTURAS["media"].new(), 0.0, 1.0)
	return anim.pose_golpe(quadro, punho, estilo)
