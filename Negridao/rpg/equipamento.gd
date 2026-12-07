class_name RpgEquipamento extends RefCounted
## Inventário, slots e requisitos de equipamento.

const Slots := preload("res://rpg/slots_equipamento.gd")
const SLOTS := Slots.NOMES

# Armas, armaduras e escudos da Tabela 3-3 e 3-4 do Tormenta20 (dano, crítico, Defesa,
# penalidade e peso do livro). Adaptação ao jogo em tempo real:
#  - categoria muda o ritmo do golpe: leve ×1,15, uma mão ×1,0, duas mãos ×0,85 (e o alcance);
#  - "penalidade" de armadura e escudo soma e deixa a esquiva mais lenta (+0,04 s por ponto);
#    sem proficiência a peça ainda pode ser vestida, mas a penalidade também sai do dano;
#  - "peso" conta na carga: até 3× o valor de Força em kg sem penalidade, até 10× no máximo;
#  - "estilo" é só o desenho da lâmina (Shirogane, uma mão ou duas mãos) até cada arma ter arte.
# Itens marcados "Negridão" são do jogo (Kaihō); partes avulsas não dão Defesa, como no livro.
# "visual" é a pasta da camada no Paper Doll; "esconde_cabelo" vale para elmos fechados.
# "icone" é opcional (res://sprites/icones/<id>.png): a ficha mostra quando o arquivo existir.
const ITENS := {
	"elmo_kaiho": {"nome": "Elmo Kaihō", "slot": "elmo", "pm": 1, "peso": 1.5, "visual": "tatsuya_elmo_kaiho", "esconde_cabelo": true, "desc": "Negridão · +1 PM máximo"},
	"luvas_aderentes": {"nome": "Luvas de treino", "slot": "luvas", "parry": 0.04, "peso": 0.5, "visual": "tatsuya_luvas_treino", "desc": "Negridão · +0,04 s na janela de aparar"},
	"calcas_viagem": {"nome": "Calças de viagem", "slot": "calcas", "esquiva": 0.05, "peso": 1, "visual": "tatsuya_calcas_viagem", "desc": "Negridão · −0,05 s na recarga da esquiva"},
	"botas_campo": {"nome": "Botas de campo", "slot": "pes", "move": 0.07, "peso": 1, "visual": "tatsuya_botas_campo", "desc": "Negridão · +7% de velocidade de movimento"},
	"shirogane": {"nome": "Shirogane", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "shirogane", "critico": 19, "mult_critico": 2, "peso": 2.5, "alcance": 2.2, "sprite_arma": "res://sprites/armas/shirogane.png", "pivo_arma": Vector2(11, 38), "escala_arma": 1.0, "perfil_animacao": "shirogane", "exclusivo_de": "tatsuya", "desc": "Exclusiva de Tatsuya · duas mãos · lâmina de gelo que evolui com ele"},
	"uniforme": {"nome": "Uniforme Kaihō", "slot": "peitoral", "defesa": 2, "penalidade": 0, "peso": 4, "visual": "tatsuya_uniforme", "desc": "Leve · +2 Defesa · tecido reforçado da Kaihō"},
	"acolchoada": {"nome": "Armadura acolchoada", "slot": "peitoral", "defesa": 1, "penalidade": 0, "peso": 5, "visual": "tatsuya_acolchoada", "pv": 2, "desc": "Leve · +1 Defesa · +2 PV"},
	"couro": {"nome": "Armadura de couro", "slot": "peitoral", "defesa": 2, "penalidade": 0, "peso": 7, "visual": "tatsuya_couro", "desc": "Leve · +2 Defesa"},
	"couro_batido": {"nome": "Couro batido", "slot": "peitoral", "defesa": 3, "penalidade": 1, "peso": 10, "visual": "tatsuya_couro_batido", "desc": "Leve · +3 Defesa · penalidade –1"},
	"couro_batido_ajustado": {"nome": "Couro batido ajustado", "slot": "peitoral", "defesa": 3, "penalidade": 0, "peso": 10, "visual": "tatsuya_couro_batido", "desc": "Leve · +3 Defesa · superior: ajustada"},
	"gibao_peles": {"nome": "Gibão de peles", "slot": "peitoral", "defesa": 4, "penalidade": 3, "peso": 12, "visual": "tatsuya_gibao_peles", "desc": "Leve · +4 Defesa · penalidade –3"},
	"couraca": {"nome": "Couraça", "slot": "peitoral", "defesa": 5, "penalidade": 4, "peso": 15, "visual": "tatsuya_couraca", "desc": "Leve · +5 Defesa · penalidade –4"},
	"brunea": {"nome": "Brunea", "slot": "peitoral", "defesa": 5, "penalidade": 2, "peso": 15, "visual": "tatsuya_brunea", "pesada": true, "proficiencia": "pesada", "desc": "Pesada · +5 Defesa · penalidade –2 · sem Destreza na Defesa · deslocamento –3m"},
	"cota_malha": {"nome": "Cota de malha", "slot": "peitoral", "defesa": 6, "penalidade": 2, "peso": 20, "visual": "tatsuya_cota_malha", "pesada": true, "proficiencia": "pesada", "desc": "Pesada · +6 Defesa · penalidade –2 · sem Destreza na Defesa · deslocamento –3m"},
	"loriga": {"nome": "Loriga segmentada", "slot": "peitoral", "defesa": 7, "penalidade": 3, "peso": 17, "visual": "tatsuya_loriga", "pesada": true, "proficiencia": "pesada", "desc": "Pesada · +7 Defesa · penalidade –3 · sem Destreza na Defesa · deslocamento –3m"},
	"meia_armadura": {"nome": "Meia armadura", "slot": "peitoral", "defesa": 8, "penalidade": 4, "peso": 22, "visual": "tatsuya_meia_armadura", "pesada": true, "proficiencia": "pesada", "desc": "Pesada · +8 Defesa · penalidade –4 · sem Destreza na Defesa · deslocamento –3m"},
	"armadura_completa": {"nome": "Armadura completa", "slot": "peitoral", "defesa": 10, "penalidade": 5, "peso": 25, "visual": "tatsuya_armadura_completa", "pesada": true, "proficiencia": "pesada", "desc": "Pesada · +10 Defesa · penalidade –5 · sem Destreza na Defesa · deslocamento –3m"},
	# A varinha usa só a mão esquerda. Cajado e grimório são armas e focos de duas mãos.
	"varinha_arcana": {"nome": "Varinha arcana", "slot": "escudo", "categoria": "canalizador", "canalizador": true, "foco": "varinha", "defesa": 0, "penalidade": 0, "peso": 0.5, "desc": "Foco de bruxo · com ele em mãos, o Bruxo lança magias sem teste de Misticismo"},
	"cajado_arcano": {"nome": "Cajado arcano", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "canalizador": true, "foco": "cajado", "dados": "1d6", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 2, "alcance": 2.5, "sprite_arma": "res://sprites/armas/bordao.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93, "desc": "Foco de Mago e Bruxo · duas mãos"},
	"grimorio_arcano": {"nome": "Grimório arcano", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "desarmado", "canalizador": true, "foco": "livro", "dados": "1d3", "critico": 20, "mult_critico": 2, "peso": 1.5, "alcance": 1.25, "sprite_arma": "res://sprites/icones/grimorio_arcano.png", "pivo_arma": Vector2(25, 25), "escala_arma": 0.45, "perfil_animacao": "grimorio", "desc": "Foco de Mago e Bruxo · duas mãos · golpe curto com o livro"},
	"escudo_leve": {"nome": "Escudo leve", "slot": "escudo", "defesa": 1, "penalidade": 1, "peso": 3, "proficiencia": "escudo", "desc": "Mão esquerda · +1 Defesa · penalidade –1"},
	"escudo_pesado": {"nome": "Escudo pesado", "slot": "escudo", "sprite_escudo": "res://sprites/icones/escudo_pesado.png", "escala_escudo": 0.76, "defesa": 2, "penalidade": 2, "peso": 7, "proficiencia": "escudo", "desc": "Mão esquerda · +2 Defesa · penalidade –2"},
	"adaga": {"nome": "Adaga", "slot": "uma_mao", "categoria": "leve", "estilo": "espada_longa", "dados": "1d4", "critico": 19, "mult_critico": 2, "proficiencia": "simples", "peso": 0.5, "alcance": 1.9, "visual": "tatsuya_adaga", "desc": "Simples · leve · 1d4 · crítico 19/×2", "sprite_arma": "res://sprites/armas/adaga.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.75},
	"espada_curta": {"nome": "Espada curta", "slot": "uma_mao", "categoria": "leve", "estilo": "espada_longa", "dados": "1d6", "critico": 19, "mult_critico": 2, "proficiencia": "simples", "peso": 1, "alcance": 1.9, "visual": "tatsuya_espada_curta", "desc": "Simples · leve · 1d6 · crítico 19/×2", "sprite_arma": "res://sprites/armas/espada_curta.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.75},
	"foice": {"nome": "Foice", "slot": "uma_mao", "categoria": "leve", "estilo": "espada_longa", "dados": "1d6", "critico": 20, "mult_critico": 3, "proficiencia": "simples", "peso": 1, "alcance": 1.9, "visual": "tatsuya_foice", "desc": "Simples · leve · 1d6 · crítico 20/×3", "sprite_arma": "res://sprites/armas/foice.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.75},
	"clava": {"nome": "Clava", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d6", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 1.5, "alcance": 2.2, "visual": "tatsuya_clava", "desc": "Simples · uma mão · 1d6 · crítico 20/×2", "sprite_arma": "res://sprites/armas/clava.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"lanca": {"nome": "Lança", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d6", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 1.5, "alcance": 2.6, "visual": "tatsuya_lanca", "desc": "Simples · uma mão · 1d6 · crítico 20/×2 · alcance maior", "sprite_arma": "res://sprites/armas/lanca.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"maca": {"nome": "Maça", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 6, "alcance": 2.2, "visual": "tatsuya_maca", "desc": "Simples · uma mão · 1d8 · crítico 20/×2", "sprite_arma": "res://sprites/armas/maca.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"bordao": {"nome": "Bordão", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "1d6", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 2, "alcance": 2.5, "visual": "tatsuya_bordao", "bonus": 1, "desc": "Simples · duas mãos · 1d6 · crítico 20/×2 · arma dupla: +1 de dano", "sprite_arma": "res://sprites/armas/bordao.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93},
	"pique": {"nome": "Pique", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "1d8", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 5, "alcance": 3.0, "visual": "tatsuya_pique", "desc": "Simples · duas mãos · 1d8 · crítico 20/×2 · alongada", "sprite_arma": "res://sprites/armas/pique.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93},
	"tacape": {"nome": "Tacape", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "1d10", "critico": 20, "mult_critico": 2, "proficiencia": "simples", "peso": 4, "alcance": 2.5, "visual": "tatsuya_tacape", "desc": "Simples · duas mãos · 1d10 · crítico 20/×2", "sprite_arma": "res://sprites/armas/tacape.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93},
	"machadinha": {"nome": "Machadinha", "slot": "uma_mao", "categoria": "leve", "estilo": "espada_longa", "dados": "1d6", "critico": 20, "mult_critico": 3, "proficiencia": "marcial", "peso": 2, "alcance": 1.9, "visual": "tatsuya_machadinha", "desc": "Marcial · leve · 1d6 · crítico 20/×3", "sprite_arma": "res://sprites/armas/machadinha.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.75},
	"cimitarra": {"nome": "Cimitarra", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d6", "critico": 18, "mult_critico": 2, "proficiencia": "marcial", "peso": 2, "alcance": 2.2, "visual": "tatsuya_cimitarra", "desc": "Marcial · uma mão · 1d6 · crítico 18/×2", "sprite_arma": "res://sprites/armas/cimitarra.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.82},
	"espada_longa": {"nome": "Espada Básica", "perfil_animacao": "basica", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 19, "mult_critico": 2, "proficiencia": "marcial", "peso": 2, "alcance": 2.2, "visual": "tatsuya_espada_longa", "desc": "Marcial · uma mão · 1d8 · crítico 19/×2", "sprite_arma": "res://sprites/armas/espada_longa.png", "pivo_arma": Vector2(10, 26), "escala_arma": 0.82},
	"florete": {"nome": "Florete", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d6", "critico": 18, "mult_critico": 2, "proficiencia": "marcial", "peso": 1, "alcance": 2.2, "visual": "tatsuya_florete", "desc": "Marcial · uma mão · 1d6 · crítico 18/×2", "sprite_arma": "res://sprites/armas/florete.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.82},
	"machado_batalha": {"nome": "Machado de batalha", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 20, "mult_critico": 3, "proficiencia": "marcial", "peso": 3, "alcance": 2.2, "visual": "tatsuya_machado_batalha", "desc": "Marcial · uma mão · 1d8 · crítico 20/×3", "sprite_arma": "res://sprites/armas/machado_batalha.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"mangual": {"nome": "Mangual", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 20, "mult_critico": 2, "proficiencia": "marcial", "peso": 2.5, "alcance": 2.2, "visual": "tatsuya_mangual", "desc": "Marcial · uma mão · 1d8 · crítico 20/×2", "sprite_arma": "res://sprites/armas/mangual.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"martelo_guerra": {"nome": "Martelo de guerra", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 20, "mult_critico": 3, "proficiencia": "marcial", "peso": 2.5, "alcance": 2.2, "visual": "tatsuya_martelo_guerra", "desc": "Marcial · uma mão · 1d8 · crítico 20/×3", "sprite_arma": "res://sprites/armas/martelo_guerra.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"picareta": {"nome": "Picareta", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d6", "critico": 20, "mult_critico": 4, "proficiencia": "marcial", "peso": 3, "alcance": 2.2, "visual": "tatsuya_picareta", "desc": "Marcial · uma mão · 1d6 · crítico 20/×4", "sprite_arma": "res://sprites/armas/picareta.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"tridente": {"nome": "Tridente", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 20, "mult_critico": 2, "proficiencia": "marcial", "peso": 2, "alcance": 2.2, "visual": "tatsuya_tridente", "desc": "Marcial · uma mão · 1d8 · crítico 20/×2", "sprite_arma": "res://sprites/armas/tridente.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.82},
	"alabarda": {"nome": "Alabarda", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "1d10", "critico": 20, "mult_critico": 3, "proficiencia": "marcial", "peso": 6, "alcance": 2.8, "visual": "tatsuya_alabarda", "desc": "Marcial · duas mãos · 1d10 · crítico 20/×3 · alcance maior", "sprite_arma": "res://sprites/armas/alabarda.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93},
	"alfange": {"nome": "Alfange", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "2d4", "critico": 18, "mult_critico": 2, "proficiencia": "marcial", "peso": 4, "alcance": 2.5, "visual": "tatsuya_alfange", "desc": "Marcial · duas mãos · 2d4 · crítico 18/×2", "sprite_arma": "res://sprites/armas/alfange.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.93},
	"gadanho": {"nome": "Gadanho", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "2d4", "critico": 20, "mult_critico": 4, "proficiencia": "marcial", "peso": 5, "alcance": 2.5, "visual": "tatsuya_gadanho", "desc": "Marcial · duas mãos · 2d4 · crítico 20/×4", "sprite_arma": "res://sprites/armas/gadanho.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93},
	"machado_guerra": {"nome": "Machado de guerra", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "1d12", "critico": 20, "mult_critico": 3, "proficiencia": "marcial", "peso": 6, "alcance": 2.5, "visual": "tatsuya_machado_guerra", "desc": "Marcial · duas mãos · 1d12 · crítico 20/×3", "sprite_arma": "res://sprites/armas/machado_guerra.png", "pivo_arma": Vector2(10, 38), "escala_arma": 0.93},
	"lamina_dragao_azul": {"nome": "Lâmina do Dragão Azul", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 19, "mult_critico": 2, "proficiencia": "marcial", "peso": 2, "perfil_animacao": "uma_mao", "alcance": 2.2, "ataque": 1, "sprite_arma": "res://sprites/armas/lamina_dragao_azul.png", "desc": "Marcial · uma mão · 1d8 · crítico 19/×2 · superior: fogo azul (+1 de dano) · dragão na guarda"},
	"montante": {"nome": "Montante", "slot": "duas_maos", "categoria": "duas_maos", "estilo": "montante", "dados": "2d6", "critico": 19, "mult_critico": 2, "proficiencia": "marcial", "peso": 4, "alcance": 2.5, "sprite_arma": "res://sprites/armas/montante.png", "pivo_arma": Vector2(9, 38), "escala_arma": 0.94, "perfil_animacao": "montante", "desc": "Marcial · duas mãos · 2d6 · crítico 19/×2"},
	"espada_longa_cruel": {"nome": "Espada longa cruel", "slot": "uma_mao", "categoria": "uma_mao", "estilo": "espada_longa", "dados": "1d8", "critico": 19, "mult_critico": 2, "proficiencia": "marcial", "peso": 2, "alcance": 2.2, "visual": "tatsuya_espada_longa", "ataque": 1, "desc": "Marcial · uma mão · 1d8 · crítico 19/×2 · superior: cruel (+1 de dano)", "sprite_arma": "res://sprites/armas/espada_longa_cruel.png", "pivo_arma": Vector2(13, 35), "escala_arma": 0.82},
}

## Modo história: Tatsuya começa só com a Shirogane e o Uniforme; o resto é coletado
## (caixas pelo caminho e espólios). Na arena, `liberar_tudo()` dá todos os itens.
const INICIAIS := ["shirogane", "uniforme"]
## Achados por tipo de inimigo (chance, lista). A praga robusta sempre deixa a Brunea na primeira vez.
const ESPOLIOS := {
	"praga": [0.08, ["adaga", "espada_curta", "foice", "clava", "lanca", "acolchoada", "couro", "luvas_aderentes", "calcas_viagem", "botas_campo"]],
	"praga_robusta": [0.3, ["machadinha", "cimitarra", "florete", "mangual", "tridente", "maca", "tacape", "gibao_peles", "couro_batido", "espada_longa", "escudo_leve", "elmo_kaiho"]],
	"oni_infero": [1.0, ["machado_batalha", "martelo_guerra", "alfange", "machado_guerra", "alabarda", "montante", "gadanho", "picareta", "pique", "bordao", "couraca", "cota_malha", "loriga", "meia_armadura", "armadura_completa", "escudo_pesado", "espada_longa_cruel", "couro_batido_ajustado", "lamina_dragao_azul"]],
}
const VELOCIDADE := {"leve": 1.15, "uma_mao": 1.0, "duas_maos": 0.85}
const MARCIAIS := ["barbaro", "bardo", "bucaneiro", "cacador", "cavaleiro", "guerreiro", "nobre", "paladino"]
const PESADAS := ["cavaleiro", "guerreiro", "nobre", "paladino"]
const ESCUDOS := ["barbaro", "bucaneiro", "cacador", "cavaleiro", "clerigo", "druida", "guerreiro", "nobre", "paladino"]
const DESARMADO := {"nome": "Desarmado", "estilo": "desarmado", "categoria": "leve", "dados": "1d3", "critico": 20, "mult_critico": 2, "alcance": 1.25}
## Quantos itens cabem na mochila (os equipados não ocupam espaço).
const CAPACIDADE := 12

## Mochila: itens guardados. Os equipados ficam só em `equipado`.
var personagem: String = "tatsuya"
var inventario: Array = []
var equipado: Dictionary = {}
## Modo livre (arena): todos os itens, mochila sem limite, sem exigência de proficiência
## e a carga conta só o que está vestido.
var livre := false


## Restaura os valores iniciais para uma nova partida.
func reset() -> void:
	livre = false
	equipado = {"peitoral": "uniforme"}
	if pode_usar(ITENS["shirogane"]):
		equipado["duas_maos"] = "shirogane"
	inventario = []
	for id in INICIAIS:
		if pode_usar(ITENS[id]) and not possui(id):
			inventario.append(id)


## Consulta a posse de um item pelo identificador.
func possui(id: String) -> bool:
	return id in inventario or id in equipado.values()


## Calcula quantos espaços restam na mochila.
func espaco_livre() -> int:
	if livre:
		return 999
	return CAPACIDADE - inventario.size()


## Arena: todos os itens à disposição, para testar qualquer combinação.
func liberar_tudo() -> void:
	livre = true
	for id in ITENS:
		if pode_usar(ITENS[id]) and not possui(id):
			inventario.append(id)


## Consulta se a mochila atingiu a capacidade.
func mochila_cheia() -> bool:
	return espaco_livre() <= 0


## Guarda um item novo na mochila. Falha se já tiver o item ou a mochila estiver cheia.
func obter(id: String) -> bool:
	if not ITENS.has(id) or not pode_usar(ITENS[id]) or possui(id) or mochila_cheia():
		return false
	inventario.append(id)
	return true


## Identifica o equipamento de escudo pelos dados do item.
static func eh_escudo(dados: Dictionary) -> bool:
	return dados.get("slot") == "escudo" and not dados.get("canalizador", false)


## Verifica as restrições dos espaços das mãos.
func requisito_maos(dados: Dictionary) -> String:
	if eh_escudo(dados) and (item("uma_mao").is_empty() or equipado.has("duas_maos")):
		return "Equipe uma arma de uma mão na direita para usar um escudo."
	return ""


## Obtém os dados do item equipado no espaço indicado.
func item(slot: String) -> Dictionary:
	return ITENS.get(equipado.get(slot, ""), {})


## O personagem segura um foco arcano (canalizador) em alguma das mãos?
func tem_canalizador() -> bool:
	for slot in ["uma_mao", "duas_maos", "escudo"]:
		if item(slot).get("canalizador", false):
			return true
	return false


## O Mago canaliza magia pelo cajado ou grimório empunhado.
func tem_cajado_ou_livro() -> bool:
	return str(item("duas_maos").get("foco", "")) in ["cajado", "livro"]


## Resolve a arma em uso para o cálculo de combate.
func arma() -> Dictionary:
	return item("duas_maos") if equipado.has("duas_maos") else item("uma_mao")


## Opções de um espaço na ficha: o item vestido e os da mochila que cabem nele.
func opcoes(slot: String) -> Array:
	var lista := []
	if equipado.has(slot):
		lista.append(equipado[slot])
	for id in inventario:
		if ITENS[id]["slot"] == slot:
			lista.append(id)
	return lista


## Arma sem proficiência não pode ser usada. Armadura e escudo podem, com penalidade (ver ficha).
func pode_usar(item_data: Dictionary) -> bool:
	return item_data.get("exclusivo_de", personagem) == personagem


## Verifica se os requisitos do item impedem equipá-lo.
func bloqueia(item_data: Dictionary, classe_inicial: String) -> bool:
	if not pode_usar(item_data):
		return true
	if livre:
		return false
	return item_data.get("proficiencia", "") == "marcial" and exige(item_data, classe_inicial)


## Verifica se falta à classe a proficiência exigida pelo item.
func exige(item_data: Dictionary, classe_inicial: String) -> bool:
	match item_data.get("proficiencia", ""):
		"marcial": return classe_inicial not in MARCIAIS
		"pesada": return classe_inicial not in PESADAS
		"escudo": return classe_inicial not in ESCUDOS
	return false


## Soma de um bônus numérico ("ataque", "defesa", "pm"...) de tudo que está vestido.
func soma(campo: String) -> float:
	var t := 0.0
	for slot in equipado:
		t += float(item(slot).get(campo, 0))
	return t


## Soma o peso transportado pela ficha.
func peso_total() -> float:
	var t := 0.0
	if not livre:
		for id in inventario:
			t += float(ITENS[id].get("peso", 0.0))
	for slot in equipado:
		t += float(item(slot).get("peso", 0.0))
	return t


## Penalidade de armadura e escudo vestidos (soma, como no livro).
func penalidade() -> int:
	return int(soma("penalidade"))


## Penalidade das peças vestidas sem proficiência (sai também do dano).
func penalidade_sem_proficiencia(classe_inicial: String) -> int:
	var t := 0
	if livre:
		return 0
	for slot in ["peitoral", "escudo"]:
		var it := item(slot)
		if not it.is_empty() and exige(it, classe_inicial):
			t += int(it.get("penalidade", 0))
	return t


## Espaços que precisam ser liberados para vestir o item no seu espaço.
func conflitos(slot: String) -> Array:
	var lista := []
	match slot:
		"duas_maos":
			for s in ["uma_mao", "escudo"]:
				if equipado.has(s):
					lista.append(s)
		"uma_mao", "escudo":
			if equipado.has("duas_maos"):
				lista.append("duas_maos")
	if equipado.has(slot):
		lista.append(slot)
	return lista


## Veste um item da mochila. Devolve {"erro": "", "devolvidos": [ids que voltaram à mochila]}.
## Arma de duas mãos tira a arma de uma mão e o escudo juntos, se houver espaço para guardar os dois.
func equipar(id: String, classe_inicial: String) -> Dictionary:
	if not ITENS.has(id) or id not in inventario:
		return {"erro": "Item indisponível.", "devolvidos": []}
	var dados: Dictionary = ITENS[id]
	var slot: String = dados["slot"]
	if not SLOTS.has(slot):
		return {"erro": "Espaço inválido.", "devolvidos": []}
	if not pode_usar(dados):
		return {"erro": "Esta arma é exclusiva de Tatsuya.", "devolvidos": []}
	if bloqueia(dados, classe_inicial):
		return {"erro": "O personagem não tem a proficiência necessária.", "devolvidos": []}
	var requisito := requisito_maos(dados)
	if not requisito.is_empty():
		return {"erro": requisito, "devolvidos": []}
	var sair := conflitos(slot)
	# O item novo libera uma vaga na mochila; cada peça tirada ocupa uma.
	if sair.size() > espaco_livre() + 1:
		var nomes := []
		for s in sair:
			nomes.append(item(s)["nome"])
		return {"erro": "Mochila cheia: libere espaço para guardar %s." % " e ".join(nomes), "devolvidos": []}
	inventario.erase(id)
	var devolvidos := []
	for s in sair:
		devolvidos.append(equipado[s])
		inventario.append(equipado[s])
		equipado.erase(s)
	equipado[slot] = id
	return {"erro": "", "devolvidos": devolvidos}


## Tira o item de um espaço e guarda na mochila. Bloqueado com a mochila cheia.
func desequipar(slot: String) -> Dictionary:
	if not equipado.has(slot):
		return {"erro": "", "devolvidos": []}
	var slots := [slot]
	if slot == "uma_mao" and eh_escudo(item("escudo")):
		slots.append("escudo")
	if espaco_livre() < slots.size():
		var nomes := []
		for s in slots:
			nomes.append(item(s)["nome"])
		return {"erro": "Mochila cheia: não há onde guardar %s." % " e ".join(nomes), "devolvidos": []}
	var devolvidos := []
	for s in slots:
		var id: String = equipado[s]
		equipado.erase(s)
		inventario.append(id)
		devolvidos.append(id)
	return {"erro": "", "devolvidos": devolvidos}


## Atalho usado pela ficha: id vazio tira; senão veste. Devolve a mensagem de erro ("" = ok).
func trocar(slot: String, id: String, classe_inicial: String) -> String:
	if not SLOTS.has(slot):
		return "Espaço inválido."
	if id.is_empty():
		return desequipar(slot)["erro"]
	if equipado.get(slot, "") == id:
		return ""
	if ITENS.has(id) and ITENS[id]["slot"] != slot:
		return "Item indisponível para este espaço."
	return equipar(id, classe_inicial)["erro"]


## Produz os dados que serão gravados no checkpoint.
func serialize() -> Dictionary:
	return {"inventario": inventario.duplicate(), "equipado": equipado.duplicate(), "versao": 3}


## Restaura o estado a partir dos dados de checkpoint.
func restore(data: Variant, classe_inicial: String, kit_do_jogador := true) -> void:
	if kit_do_jogador:
		reset()
	else:
		livre = false
		inventario.clear()
		equipado.clear()
	if not data is Dictionary:
		return
	var slots_salvos: Dictionary = data["equipado"].duplicate() if data.get("equipado") is Dictionary else {}
	if slots_salvos.get("uma_mao") == "shirogane" and not slots_salvos.has("duas_maos"):
		slots_salvos["duas_maos"] = "shirogane"
		slots_salvos.erase("uma_mao")
	# Focos antigos ocupavam a mão esquerda. Se as duas mãos já estavam ocupadas,
	# a arma salva tem prioridade e o foco volta à mochila.
	var foco_antigo = slots_salvos.get("escudo", "")
	if foco_antigo in ["cajado_arcano", "grimorio_arcano"] and not slots_salvos.has("duas_maos"):
		slots_salvos["duas_maos"] = foco_antigo
		slots_salvos.erase("escudo")
	# Junta tudo o que o jogador tinha (saves antigos guardavam os vestidos na lista também).
	var todos := []
	if kit_do_jogador:
		for id in INICIAIS:
			todos.append(id)
	if data.get("inventario") is Array:
		for id in data["inventario"]:
			if id is String and ITENS.has(id) and id not in todos:
				todos.append(id)
	if data.get("equipado") is Dictionary:
		for id in slots_salvos.values():
			if id is String and ITENS.has(id) and id not in todos:
				todos.append(id)
	equipado.clear()
	inventario.clear()
	for id in todos:
		if pode_usar(ITENS[id]):
			inventario.append(id)
	if data.get("equipado") is Dictionary:
		for slot in SLOTS:
			var id = slots_salvos.get(slot, "")
			if slot in ["uma_mao", "escudo"] and equipado.has("duas_maos"):
				continue
			if id is String and not id.is_empty() and id in inventario and ITENS[id]["slot"] == slot:
				if not bloqueia(ITENS[id], classe_inicial) and requisito_maos(ITENS[id]).is_empty():
					inventario.erase(id)
					equipado[slot] = id
					if slot == "duas_maos":
						for s in ["uma_mao", "escudo"]:
							if equipado.has(s) and s != slot:
								inventario.append(equipado[s])
								equipado.erase(s)
	# Mochila acima do limite (save antigo): o excesso fica, mas nada novo entra até liberar espaço.
