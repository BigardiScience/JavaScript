# Gera rpg/classes.json: classes do Tormenta20 (JdA) adaptadas para combate em tempo real.
# PV inicial, PV por nível e PM por nível seguem o livro básico. Habilidades: adaptações próprias.
import json, os
OUT = os.path.join(os.path.dirname(__file__), "..", "rpg", "classes.json")

def C(id, nome, pv, pm, chave, papel, habs):
	return {"id": id, "nome": nome, "pv_ini": pv, "pv_nivel": pv // 4, "pm_nivel": pm, "chave": chave, "papel": papel, "habs": habs}

def H(id, nome, nivel, custo, cd, tipo, desc, **k):
	d = {"id": id, "nome": nome, "nivel": nivel, "custo": custo, "recarga": cd, "tipo": tipo, "desc": desc}
	d.update(k)
	return d

# tipos: golpe (arco à frente), investida (avança e acerta no caminho), giro (área ao redor),
#        projetil, area (área no inimigo mais próximo), buff, cura, marca (status no alvo), passo (teleporta às costas)
CLASSES = [
	C("guerreiro", "Guerreiro", 20, 3, "for", "Mestre das armas: golpes pesados e investidas.", [
		H("ataque_especial", "Ataque Especial", 1, 1, 2.0, "golpe", "Golpe reforçado: arma + 2d6.", dados="2d6", arma=True, raio=2.2, cor="ffffff"),
		H("golpe_devastador", "Golpe Devastador", 3, 2, 6.0, "golpe", "Arco largo: arma + 3d6 e atordoa 0,8 s.", dados="3d6", arma=True, raio=3.0, angulo=-0.2, status="atordoado", st_dur=0.8, cor="ffd27a"),
		H("investida_implacavel", "Investida Implacável", 5, 3, 8.0, "investida", "Avança 6 m: arma + 4d6 em quem estiver no caminho.", dados="4d6", arma=True, dist=6.0, cor="ffb050")]),
	C("arcanista", "Arcanista (Feiticeiro do Dragão)", 8, 6, "car", "Magia de gelo do Dragão Branco: dano à distância e controle.", [
		H("seta_gelida", "Seta Gélida", 1, 1, 1.2, "projetil", "Projétil de gelo: 2d6 + CAR e Lentidão.", dados="2d6", attr=True, elem="gelo", status="lento", st_dur=3.0, alcance=12.0, cor="8fe3ff"),
		H("escudo_gelo", "Escudo de Gelo", 2, 2, 14.0, "buff", "Escudo que absorve 8 + CAR×3 de dano por 8 s.", escudo=8, escudo_attr=3, dur=8.0, cor="8fe3ff"),
		H("sopro_inverno", "Sopro do Inverno", 3, 3, 6.0, "golpe", "Cone de 6 m: 3d8 de gelo + CAR; Lentidão.", dados="3d8", attr=True, elem="gelo", raio=6.0, angulo=0.5, status="lento", st_dur=4.0, cor="bff0ff"),
		H("nevasca_escarlate", "Nevasca Escarlate", 5, 5, 14.0, "multi", "Até 3 alvos a 9 m dividem 8d6 de gelo; ficam congelados 1,5 s.", dados="8d6", attr=True, elem="gelo", alcance=9.0, alvos=3, divide=True, status="congelado", st_dur=1.5, cor="ff5a7a")]),
	C("barbaro", "Bárbaro", 24, 3, "for", "Fúria e força bruta.", [
		H("furia", "Fúria", 1, 2, 20.0, "buff", "+4 de dano e −20% de dano recebido por 12 s.", dano_bonus=4, reducao=0.2, dur=12.0, cor="ff4030"),
		H("golpe_brutal", "Golpe Brutal", 3, 2, 5.0, "golpe", "Arma + 3d8.", dados="3d8", arma=True, raio=2.5, cor="ff7050"),
		H("rugido", "Rugido Selvagem", 5, 3, 12.0, "giro", "2d6 num raio de 4 m e atordoa 1 s.", dados="2d6", attr=True, raio=4.0, status="atordoado", st_dur=1.0, cor="ff6040")]),
	C("bardo", "Bardo", 12, 4, "car", "Música mágica: inspira e confunde.", [
		H("inspiracao", "Inspiração", 1, 2, 20.0, "buff", "+2 de dano e +15% de velocidade por 15 s.", dano_bonus=2, vel=0.15, dur=15.0, cor="ffd84a"),
		H("nota_dissonante", "Nota Dissonante", 3, 2, 6.0, "area", "2d8 + CAR em 3 m e Vulnerabilidade.", dados="2d8", attr=True, raio=3.0, alcance=9.0, status="vulneravel", st_dur=6.0, cor="e080ff"),
		H("cancao_sono", "Canção do Sono", 5, 4, 18.0, "area", "Atordoa tudo num raio de 4 m por 2,5 s.", dados="0d0", raio=4.0, alcance=9.0, status="atordoado", st_dur=2.5, cor="b090ff")]),
	C("bucaneiro", "Bucaneiro", 16, 3, "des", "Esgrima audaciosa e mobilidade.", [
		H("estocada_audaz", "Estocada Audaz", 1, 1, 2.5, "golpe", "Golpe rápido: arma + DES + 1d8.", dados="1d8", arma=True, attr=True, raio=2.4, angulo=0.6, cor="ffffff"),
		H("rasteira", "Rasteira Galante", 3, 2, 6.0, "investida", "Avança 4 m: 2d6 + DES e Lentidão.", dados="2d6", attr=True, dist=4.0, status="lento", st_dur=3.0, cor="c0e0ff"),
		H("insolencia", "Insolência", 5, 3, 20.0, "buff", "Esquiva recarrega na metade do tempo por 10 s.", esquiva=0.5, dur=10.0, cor="80ffd0")]),
	C("cacador", "Caçador", 16, 4, "des", "Rastreia e abate presas à distância.", [
		H("marca_presa", "Marca da Presa", 1, 1, 10.0, "marca", "Marca o inimigo mais próximo: seus golpes nele causam +1d8 por 12 s.", status="marcado", st_dur=12.0, alcance=10.0, cor="ff3030"),
		H("flecha_certeira", "Flecha Certeira", 3, 2, 4.0, "projetil", "Disparo de 3d8 + DES.", dados="3d8", attr=True, alcance=14.0, cor="e0d0a0"),
		H("chuva_flechas", "Chuva de Flechas", 5, 4, 12.0, "area", "4d6 + DES num raio de 4 m.", dados="4d6", attr=True, raio=4.0, alcance=12.0, cor="e0d0a0")]),
	C("cavaleiro", "Cavaleiro", 20, 3, "for", "Defensor honrado: aguenta e protege.", [
		H("baluarte", "Baluarte", 1, 1, 15.0, "buff", "+5 de Defesa e −30% de dano recebido por 10 s.", defesa=5, reducao=0.3, dur=10.0, cor="a0c0ff"),
		H("golpe_escudo", "Golpe de Escudo", 3, 2, 6.0, "golpe", "2d6 + FOR e atordoa 1 s.", dados="2d6", attr=True, raio=2.2, status="atordoado", st_dur=1.0, cor="d0e0ff"),
		H("carga", "Carga do Cavaleiro", 5, 3, 10.0, "investida", "Avança 7 m: arma + 4d8.", dados="4d8", arma=True, dist=7.0, cor="ffe0a0")]),
	C("clerigo", "Clérigo", 16, 5, "sab", "Fé que cura e pune.", [
		H("curar_ferimentos", "Curar Ferimentos", 1, 1, 4.0, "cura", "Cura 2d8 + SAB.", dados="2d8", attr=True, cor="80ff90"),
		H("luz_sagrada", "Luz Sagrada", 3, 2, 4.0, "projetil", "3d6 + SAB (dobro contra criaturas do Nigris).", dados="3d6", attr=True, elem="luz", alcance=12.0, cor="fff2a0"),
		H("circulo_protecao", "Círculo de Proteção", 5, 4, 25.0, "buff", "Escudo de 10 + SAB×3 e regenera 2% PV/s por 10 s.", escudo=10, escudo_attr=3, regen=0.02, dur=10.0, cor="fff2a0")]),
	C("druida", "Druida", 16, 4, "sab", "Natureza selvagem: espinhos e garras.", [
		H("espinhos", "Espinhos", 1, 1, 4.0, "area", "2d6 + SAB em 2,5 m e Lentidão.", dados="2d6", attr=True, raio=2.5, alcance=9.0, status="lento", st_dur=3.0, cor="70d060"),
		H("garras", "Garras Selvagens", 3, 2, 5.0, "golpe", "3 golpes de 1d8 + SAB.", dados="1d8", attr=True, acertos=3, raio=2.2, cor="a0e070"),
		H("furia_natureza", "Fúria da Natureza", 5, 5, 15.0, "giro", "5d6 + SAB num raio de 5 m.", dados="5d6", attr=True, raio=5.0, cor="60c050")]),
	C("guerreiro_x", "", 0, 0, "", "", []),
	C("inventor", "Inventor", 12, 4, "int", "Alquimia e engenhocas.", [
		H("bomba", "Bomba Alquímica", 1, 1, 3.0, "area", "2d6 + INT de fogo em 2 m e Queimadura.", dados="2d6", attr=True, elem="fogo", raio=2.0, alcance=10.0, status="queimando", st_dur=4.0, cor="ff8030"),
		H("granada_gelo", "Granada de Gelo", 3, 2, 8.0, "area", "3d6 + INT de gelo em 3 m; congela 1 s.", dados="3d6", attr=True, elem="gelo", raio=3.0, alcance=10.0, status="congelado", st_dur=1.0, cor="8fe3ff"),
		H("elixir", "Elixir de Batalha", 5, 3, 25.0, "buff", "Cura 20% PV e +25% de dano por 12 s.", cura_pct=0.2, dano_pct=0.25, dur=12.0, cor="ff80d0")]),
	C("ladino", "Ladino", 12, 4, "des", "Golpes furtivos e venenos.", [
		H("golpe_furtivo", "Golpe Furtivo", 1, 1, 3.0, "golpe", "Arma + 2d6; dobra os dados se acertar pelas costas.", dados="2d6", arma=True, raio=2.0, costas=2.0, cor="c0a0ff"),
		H("passo_sombrio", "Passo Sombrio", 3, 2, 7.0, "passo", "Surge às costas do inimigo mais próximo: 3d6 + DES.", dados="3d6", attr=True, alcance=8.0, cor="8060c0"),
		H("lamina_envenenada", "Lâmina Envenenada", 5, 3, 20.0, "buff", "Por 12 s seus golpes envenenam (1d6/s por 4 s).", veneno=True, dur=12.0, cor="80ff60")]),
	C("lutador", "Lutador", 20, 3, "for", "Combate desarmado em sequência.", [
		H("golpe_relampago", "Golpe Relâmpago", 1, 1, 3.0, "golpe", "3 golpes de 1d6 + FOR.", dados="1d6", attr=True, acertos=3, raio=2.0, cor="ffffff"),
		H("arremesso", "Arremesso", 3, 2, 7.0, "golpe", "2d8 + FOR e atordoa 1,5 s.", dados="2d8", attr=True, raio=2.0, angulo=0.4, status="atordoado", st_dur=1.5, cor="ffe0c0"),
		H("furia_golpes", "Fúria de Golpes", 5, 3, 10.0, "giro", "5 golpes de 1d8 + FOR ao redor.", dados="1d8", attr=True, acertos=5, raio=2.6, cor="ffd090")]),
	C("nobre", "Nobre", 16, 4, "car", "Liderança e presença.", [
		H("palavras_afiadas", "Palavras Afiadas", 1, 1, 4.0, "projetil", "2d6 + CAR e Vulnerabilidade.", dados="2d6", attr=True, alcance=10.0, status="vulneravel", st_dur=6.0, cor="ffd0f0"),
		H("comandar", "Comandar", 3, 2, 18.0, "buff", "+3 de dano por 12 s.", dano_bonus=3, dur=12.0, cor="ffe080"),
		H("presenca_imponente", "Presença Imponente", 5, 4, 20.0, "giro", "Atordoa tudo num raio de 5 m por 2 s.", dados="0d0", raio=5.0, status="atordoado", st_dur=2.0, cor="ffc0e0")]),
	C("paladino", "Paladino", 20, 3, "for", "Guerreiro sagrado: golpeia e cura.", [
		H("golpe_divino", "Golpe Divino", 1, 2, 4.0, "golpe", "Arma + 2d8 de luz (dobro contra o Nigris).", dados="2d8", arma=True, elem="luz", raio=2.3, cor="fff2a0"),
		H("cura_maos", "Cura pelas Mãos", 3, 2, 10.0, "cura", "Cura 3d8 + CAR.", dados="3d8", attr_cura="car", attr=True, cor="80ff90"),
		H("aura_sagrada", "Aura Sagrada", 5, 4, 25.0, "buff", "−20% de dano recebido e +1d6 de luz nos golpes por 15 s.", reducao=0.2, luz=True, dur=15.0, cor="fff2a0")]),
]
CLASSES = [c for c in CLASSES if c["nome"]]

ARMA = {"nome": "Shirogane", "faixas": [
	{"nivel": 1, "dados": "1d10", "gelo": "1d4", "bonus": 0},
	{"nivel": 6, "dados": "1d12", "gelo": "2d6", "bonus": 1},
	{"nivel": 11, "dados": "1d12", "gelo": "3d6", "bonus": 2},
	{"nivel": 16, "dados": "2d8", "gelo": "4d6", "bonus": 3}], "critico": 19, "mult_critico": 2, "alcance": 2.2}

INIMIGOS = {
	"praga": {"nome": "Praga", "pv": 28, "pv_nivel": 0.3, "dano": "1d8", "dano_bonus": 2, "defesa": 12, "vel": 3.8, "janela": 0.45, "rec": 0.75, "alcance": 2.8, "xp": 200, "nigris": True},
	"praga_robusta": {"nome": "Praga Robusta", "pv": 95, "pv_nivel": 0.3, "dano": "2d8", "dano_bonus": 3, "defesa": 15, "vel": 3.2, "janela": 0.7, "rec": 0.9, "alcance": 3.0, "xp": 700, "nigris": True, "escala": 1.35,
		"esmagar": {"dano": "2d10", "raio": 2.4, "janela": 1.0, "cd": 6.0}},
	"oni_infero": {"nome": "Oni Infero", "pv": 380, "pv_nivel": 0.3, "dano": "2d10", "dano_bonus": 5, "defesa": 18, "vel": 3.4, "janela": 0.8, "rec": 1.0, "alcance": 3.2, "xp": 2500, "nigris": True, "escala": 2.0,
		"esmagar": {"dano": "3d10", "raio": 3.5, "janela": 1.1, "cd": 7.0}},
}

DADOS = {"versao": 2, "nivel_max": 20, "atributos_iniciais": {"for": 4, "des": 2, "con": 3, "int": 1, "sab": 0, "car": 2},
	"classe_inicial": "guerreiro", "ponto_atributo_cada": 4, "defesa_base": 10, "armadura": {"nome": "Uniforme Kaihō", "defesa": 2},
	"pm_regen_s": 0.33, "pm_por_golpe": 0.34, "classes": CLASSES, "arma": ARMA, "inimigos": INIMIGOS,
	"xp_cena": 300}
os.makedirs(os.path.dirname(OUT), exist_ok=True)
json.dump(DADOS, open(OUT, "w", encoding="utf8"), ensure_ascii=False, indent=1)
print("classes:", len(CLASSES), "habilidades:", sum(len(c["habs"]) for c in CLASSES))
