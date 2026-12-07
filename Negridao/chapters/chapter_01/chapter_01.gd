class_name Chapter01 extends ChapterBase
## Monta as dependências do capítulo e separa construção de direção de cena.
const PROLOGUE := [
	"Inglaterra, 21 de março de 2025. Uma data marcante em que dois meteoritos de cores distintas, vermelho carmesim e o outro bizarramente negro, foram detectados na atmosfera do nosso querido Planeta Terra pelo observatório real de Greenwich, em Londres, mesmo lugar onde esses meteoritos caíram posteriormente.",
	"Após meses de estudo, cientistas perceberam que ambos os meteoritos possuíam uma relação vital para a humanidade. Com isso, a humanidade conseguiu a primeira extração de ambos: uma espécie de líquido viscoso azul que foi injetado nas veias de uma cobaia humana, que imediatamente demonstrou capacidades físicas incríveis, inclusive a materialização do fogo apenas ao manuseá-lo com suas mãos.",
	"Era o início da Era da Mana. Um ano depois, toda a população usufruía desse poder, até mesmo religiosos fanáticos criaram centenas de cultos que vangloriavam esses meteoritos, que foram nomeados de Nether e Aether.",
	"Mas algo estava estranho, o céu estava mais escuro mesmo durante o dia, parecia que o universo encontrava-se perdendo seu brilho. Nenhuma alma na Terra imaginaria que era o início da Era da Negridão, e muito menos que esses demônios sairiam do além para nos massacrar.",
	"Mas por qual motivo viramos presas?! Oh Deus misericordioso, por que nos abandonaste?",
]


var builder := Chapter01Build.new()
var sewer := Chapter01Esgoto.new()
var directors: Dictionary[String, Chapter01Dialogue] = {
	"sonho": Chapter01Sonho.new(),
	"quarto": Chapter01Quarto.new(),
	"recepcao": Chapter01Recepcao.new(),
	"reuniao": Chapter01Reuniao.new(),
	"rua": Chapter01Rua.new(),
	"esgoto": sewer,
}
var combat := Chapter01Combat.new()
var npcs := NPCDirector.new()

func _init() -> void:
	chapter_id = Chapter01Cast.ID
	scenes = PackedStringArray(["sonho", "quarto", "recepcao", "reuniao", "rua", "esgoto"])
	npcs.chapter_id = chapter_id
	builder.npcs = npcs
	sewer.combat = combat
	add_child(npcs)
	for director: Chapter01Dialogue in directors.values():
		add_child(director)
	add_child(combat)

## Cria um elenco por mapa, inclusive ao revisitar o mesmo local.
func build(scene_id: String) -> void:
	var cast := Chapter01Cast.new()
	builder.cast = cast
	directors[scene_id].cast = cast
	combat.cast = cast
	builder.build(scene_id)
	cast.observe_participants()

## Entrega o controle ao roteiro após a construção.
func start(scene_id: String) -> void:
	await directors[scene_id].start()

## Preserva o ponto de entrada utilizado pela arena.
func p_tatsuya(stage: int) -> Dictionary:
	return Chapter01Cast.p_tatsuya(stage)

## Fornece as posições de fotografia do teste visual do quarto.
func fotos_quarto() -> Array:
	return builder.fotos_quarto()
