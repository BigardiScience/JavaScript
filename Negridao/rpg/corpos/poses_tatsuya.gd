class_name RpgPosesTatsuya extends RefCounted
## Quadros do PixelLab no canvas do Tatsuya, com os pés na mesma linha da arte base.
## Cada linha do atlas tem quatro poses. A vista lateral é espelhada pelo Sprite3D.

const FOLHAS := {
	"down": "res://sprites/tatsuya_combate/frente.png",
	"up": "res://sprites/tatsuya_combate/costas.png",
	"side": "res://sprites/tatsuya_combate/lado.png",
}
const LINHAS := {"saque": 0, "golpe": 1, "escudo": 2, "varinha": 3}
const FASES_SAQUE := [0.16, 0.45, 0.73, 1.0]
const FASES_ESCUDO := [0.15, 0.45, 0.73, 1.0]
const FASES_VARINHA := [0.16, 0.38, 0.812, 0.904]
const GRADE := Vector2(4, 4)
static var _quadros := {}
static var _disponiveis := {}


## Consulta se a folha possui a direção solicitada.
static func disponivel(dir: String) -> bool:
	if not _disponiveis.has(dir):
		var caminho: String = FOLHAS.get(dir, "")
		_disponiveis[dir] = not caminho.is_empty() and ResourceLoader.exists(caminho, "Texture2D")
	return _disponiveis[dir]


## Seleciona o índice da fase de animação.
static func indice(fase: float, referencias: Array) -> int:
	for i in referencias.size() - 1:
		if fase < (float(referencias[i]) + float(referencias[i + 1])) * 0.5:
			return i
	return referencias.size() - 1


## Obtém o quadro visual correspondente à pose solicitada.
static func quadro(dir: String, acao: String, i: int) -> AtlasTexture:
	var chave := "%s/%s/%d" % [dir, acao, i]
	if not _quadros.has(chave):
		var textura := AtlasTexture.new()
		textura.atlas = load(FOLHAS[dir])
		var celula := textura.atlas.get_size() / GRADE
		textura.region = Rect2(Vector2(i, LINHAS[acao]) * celula, celula)
		textura.filter_clip = true
		_quadros[chave] = textura
	return _quadros[chave]
