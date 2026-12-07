class_name RpgFicha extends RefCounted
## Ficha do Tatsuya no estilo Tormenta20: multiclasse por nível, PV/PM por classe,
## atributos como modificadores. Dados em res://rpg/classes.json.

const Equipment = preload("res://rpg/equipamento.gd")
const ATTRS := ["for", "des", "con", "int", "sab", "car"]
const NOMES_ATTR := {"for": "Força", "des": "Destreza", "con": "Constituição", "int": "Inteligência", "sab": "Sabedoria", "car": "Carisma"}

var db: Dictionary = {}
var classes_by_id: Dictionary = {}
var habs: Dictionary = {}
var nivel := 1
var xp := 0
var attrs: Dictionary = {}
var niveis_classe: Dictionary = {}
## Caminho do Arcanista (Tormenta20): "bruxo", "feiticeiro" ou "mago".
var caminho_arcano: String = "feiticeiro"
var historico: Array = []
var niveis_pendentes := 0
var pontos_attr := 0
var hotbar: Array = ["", "", "", ""]
var hp := 0.0
var mana := 0.0
var escudo := 0.0
var statuses: Dictionary = {}
var buffs: Dictionary = {}
var cooldowns: Dictionary = {}
var claimed: Array = []
var rng := RandomNumberGenerator.new()
var equipamento := Equipment.new()


func _init() -> void:
	rng.randomize()
	var txt := FileAccess.get_file_as_string("res://rpg/classes.json")
	db = JSON.parse_string(txt)
	for c in db["classes"]:
		classes_by_id[c["id"]] = c
		for h in c["habs"]:
			var hh: Dictionary = h.duplicate()
			hh["classe"] = c["id"]
			habs[h["id"]] = hh
	reset()


## Restaura os valores iniciais para uma nova partida.
func reset() -> void:
	equipamento.reset()
	nivel = 1
	xp = 0
	attrs = {}
	for a in ATTRS:
		attrs[a] = int(db["atributos_iniciais"][a])
	var c0: String = db["classe_inicial"]
	niveis_classe = {c0: 1}
	historico = [c0]
	niveis_pendentes = 0
	pontos_attr = 0
	hotbar = ["", "", "", ""]
	statuses.clear()
	buffs.clear()
	cooldowns.clear()
	claimed.clear()
	auto_hotbar()
	hp = pv_max()
	mana = pm_max()
	escudo = 0.0


## Consulta o modificador de um atributo.
func mod(a: String) -> int:
	return int(attrs.get(a, 0))


## Calcula a experiência necessária para o nível.
static func xp_para(n: int) -> int:
	return int(n * (n - 1) * 500)


## Identifica condições que impedem agir.
static func controlled(d: Dictionary) -> bool:
	return d.has("atordoado") or d.has("congelado")


## Verifica se o talento está ativo.
func talent_active(id: String) -> bool:
	return id == "passo" and buffs.has("insolencia")


## Calcula o limite atual de pontos de vida.
func pv_max() -> float:
	var total := 0
	for i in historico.size():
		var c: Dictionary = classes_by_id[historico[i]]
		var ganho := int(c["pv_ini"]) if i == 0 else int(c["pv_nivel"])
		total += maxi(1, ganho + mod("con"))
	return float(total) + equipamento.soma("pv")


## Calcula o limite atual de pontos de mana.
func pm_max() -> float:
	var total := 0
	for cid in historico:
		total += int(classes_by_id[cid]["pm_nivel"])
	return float(total) + equipamento.soma("pm")


## Calcula a defesa com atributos e equipamento.
func defesa() -> int:
	var armor := equipamento.item("peitoral")
	var des := 0 if armor.get("pesada", false) else mod("des")
	var d := int(db["defesa_base"]) + des + int(equipamento.soma("defesa"))
	for k in buffs:
		d += int(buffs[k].get("defesa", 0))
	return d


## Bônus de ataque dos itens vestidos (soma no dano dos golpes com arma).
func bonus_ataque() -> int:
	return int(equipamento.soma("ataque"))


## Converte a defesa em fração de redução de dano.
func reducao_defesa() -> float:
	return clampf((defesa() - 10) * 0.025, 0.0, 0.6)


## Soma os bônus ativos para o campo.
func buff_soma(campo: String) -> float:
	var s := 0.0
	for k in buffs:
		s += float(buffs[k].get(campo, 0))
	return s


## Identifica a primeira classe da progressão.
func classe_inicial() -> String:
	return str(historico[0]) if not historico.is_empty() else str(db["classe_inicial"])


## Valor de Força no estilo do livro (o jogo guarda o modificador): 10 + 2 × mod.
func valor_forca() -> int:
	return 10 + 2 * mod("for")


## Carga (Tormenta20): até 3× a Força em kg sem penalidade; acima disso, penalidade –2
## e deslocamento –3m; o máximo é 10× a Força.
func carga_livre() -> float:
	return 3.0 * valor_forca()


## Calcula o limite de carga da ficha.
func carga_maxima() -> float:
	return 10.0 * valor_forca()


## Verifica a penalidade por excesso de carga.
func sobrecarregado() -> bool:
	return equipamento.peso_total() > carga_livre()


## Pega um item novo se couber na mochila e na carga máxima.
func obter_item(id: String) -> bool:
	if not Equipment.ITENS.has(id):
		return false
	if not equipamento.livre and equipamento.peso_total() + float(Equipment.ITENS[id].get("peso", 0.0)) > carga_maxima():
		return false
	return equipamento.obter(id)


## Penalidade de armadura total (armadura + escudo + carga).
func penalidade_armadura() -> int:
	return equipamento.penalidade() + (2 if sobrecarregado() else 0)


## Golpes com arma perdem a penalidade das peças vestidas sem proficiência.
func penalidade_no_dano() -> int:
	return equipamento.penalidade_sem_proficiencia(classe_inicial())


## Ritmo do golpe pela categoria da arma (leve, uma mão, duas mãos).
func velocidade_arma() -> float:
	return float(Equipment.VELOCIDADE.get(arma().get("categoria", "uma_mao"), 1.0))


## Reúne os valores derivados usados no jogo e na interface.
func stats() -> Dictionary:
	# Deslocamento base 9m: armadura pesada e sobrecarga tiram 3m cada.
	var metros := 9.0
	if equipamento.item("peitoral").get("pesada", false):
		metros -= 3.0
	if sobrecarregado():
		metros -= 3.0
	var move := metros / 9.0
	move *= 1.0 + float(equipamento.item("pes").get("move", 0.0)) + buff_soma("vel")
	return {"hp": pv_max(), "mana": pm_max(), "move": move, "defesa": defesa()}


## Resolve a arma em uso para o cálculo de combate.
func arma() -> Dictionary:
	var equipped := equipamento.arma()
	if equipped.is_empty():
		return Equipment.DESARMADO
	if equipped["estilo"] != "shirogane":
		return equipped
	var faixa: Dictionary = db["arma"]["faixas"][0]
	for f in db["arma"]["faixas"]:
		if nivel >= int(f["nivel"]):
			faixa = f
	var weapon := equipped.duplicate()
	weapon.merge(faixa)
	return weapon


## Formata a progressão de classes para exibição.
func classe_texto() -> String:
	var partes := []
	for c in db["classes"]:
		if niveis_classe.has(c["id"]):
			partes.append("%s %d" % [str(c["nome"]).split(" (")[0], int(niveis_classe[c["id"]])])
	return " / ".join(partes)


## Consulta se o personagem aprendeu a habilidade.
func aprendida(id: String) -> bool:
	if not habs.has(id):
		return false
	var h: Dictionary = habs[id]
	return int(niveis_classe.get(h["classe"], 0)) >= int(h["nivel"])


## Lista as habilidades aprendidas.
func aprendidas() -> Array:
	var r := []
	for c in db["classes"]:
		for h in c["habs"]:
			if aprendida(h["id"]):
				r.append(h["id"])
	return r


## Preenche os atalhos de habilidade disponíveis.
func auto_hotbar() -> void:
	for id in aprendidas():
		if id in hotbar:
			continue
		var livre := hotbar.find("")
		if livre < 0:
			return
		hotbar[livre] = id


## Aplica experiência à progressão da ficha.
func add_xp(n: int) -> int:
	xp += n
	var novos := 0
	var maximo := int(db["nivel_max"])
	while nivel + niveis_pendentes < maximo and xp >= xp_para(nivel + niveis_pendentes + 1):
		niveis_pendentes += 1
		novos += 1
	return novos


## Aplica o avanço na classe indicada.
func subir_nivel(cid: String) -> bool:
	if niveis_pendentes <= 0 or not classes_by_id.has(cid):
		return false
	var antes := pv_max()
	niveis_pendentes -= 1
	nivel += 1
	historico.append(cid)
	niveis_classe[cid] = int(niveis_classe.get(cid, 0)) + 1
	if nivel % int(db["ponto_atributo_cada"]) == 0:
		pontos_attr += 1
	hp += pv_max() - antes
	mana = pm_max()
	auto_hotbar()
	return true


## Consome um ponto de atributo quando disponível.
func aumentar_attr(a: String) -> bool:
	if pontos_attr <= 0 or not a in ATTRS:
		return false
	var antes := pv_max()
	pontos_attr -= 1
	attrs[a] = mod(a) + 1
	hp += pv_max() - antes
	return true


## Efetua a rolagem da expressão de dados.
func rolar(dados: String) -> int:
	var p := dados.split("d")
	if p.size() != 2:
		return 0
	var total := 0
	for i in int(p[0]):
		total += rng.randi_range(1, maxi(1, int(p[1])))
	return total


## Calcula o valor médio da expressão de dados.
static func media(dados: String) -> float:
	var p := dados.split("d")
	if p.size() != 2:
		return 0.0
	return int(p[0]) * (int(p[1]) + 1) / 2.0


## Produz os dados que serão gravados no checkpoint.
func serialize() -> Dictionary:
	return {"nivel": nivel, "xp": xp, "attrs": attrs, "niveis_classe": niveis_classe, "historico": historico,
		"pendentes": niveis_pendentes, "pontos_attr": pontos_attr, "hotbar": hotbar, "caminho_arcano": caminho_arcano, "claimed": claimed, "hp": hp, "mana": mana, "equipamento": equipamento.serialize()}


## Restaura o estado a partir dos dados de checkpoint.
func restore(d: Dictionary) -> void:
	caminho_arcano = str(d.get("caminho_arcano", "feiticeiro"))
	if d.is_empty() or not d.has("historico"):
		reset()
		return
	nivel = int(d["nivel"])
	xp = int(d["xp"])
	attrs = {}
	for a in ATTRS:
		attrs[a] = int(d["attrs"].get(a, 0))
	niveis_classe = {}
	for k in d["niveis_classe"]:
		niveis_classe[k] = int(d["niveis_classe"][k])
	historico = Array(d["historico"])
	niveis_pendentes = int(d.get("pendentes", 0))
	pontos_attr = int(d.get("pontos_attr", 0))
	hotbar = Array(d.get("hotbar", ["", "", "", ""]))
	while hotbar.size() < 4:
		hotbar.append("")
	claimed = Array(d.get("claimed", []))
	equipamento.restore(d.get("equipamento"), classe_inicial())
	hp = minf(float(d.get("hp", pv_max())), pv_max())
	mana = minf(float(d.get("mana", pm_max())), pm_max())
	statuses.clear()
	buffs.clear()
	cooldowns.clear()
