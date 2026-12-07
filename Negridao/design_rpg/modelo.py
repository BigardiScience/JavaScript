# Modelo de referência das fórmulas (espelho exato de rpg/regras.gd e rpg/ficha.gd).
# Usa os mesmos JSON do jogo. Gera números do GDD, builds e simulações.
import json, math, random, sys
import os
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "dados")
def load(n): return json.load(open(f"{D}/{n}.json", encoding="utf8"))
P = load("parametros"); VT = load("vertentes"); H = load("habilidades"); PO = load("poderes")
ST = load("status"); IT = load("itens"); EN = load("encantamentos"); LO = load("loot"); IN = load("inimigos")
NOS = {n["id"]: n for n in VT["nos"]}
ATTRS = P["atributos"]["lista"]

# ------------------------------------------------------------ fórmulas base
def curva(L):
	c = P["curva"]; return c["c0"] + c["c1"] * L + c["c2"] * L * L
def efetivo(a):
	s = P["atributos"]["suave"]
	return a if a <= s else s + (a - s) * P["atributos"]["fator_acima"]
def xp_prox(N): return P["xp"]["a"] * N * N + P["xp"]["b"] * N
def xp_inimigo(Ne, cat, Np):
	x = P["xp"]; f = min(x["dif_max"], max(x["dif_min"], 1 + x["dif_por_nivel"] * (Ne - Np)))
	return round(x["cat"][cat] * (x["inim_base"] + x["inim_nivel"] * Ne) * f)
def dano_ref(N):
	p = P["inimigo"]; return p["dano_a"] + p["dano_b"] * N + p["dano_c"] * N * N
def custo_bloqueio(bruto, N, Efor):
	return P["bloqueio"]["folego_base"] * (bruto / dano_ref(N)) * (1 - min(P["secundarios"]["bloqueio_for_cap"], P["secundarios"]["bloqueio_for"] * Efor))
def K(Natk): return P["mitig"]["k0"] + P["mitig"]["k1"] * Natk
def mitigacao(Dv, Natk): return min(P["mitig"]["cap"], Dv / (Dv + K(Natk))) if Dv > 0 else 0.0
def custo_hab(c, N, red): return c * (1 + P["custo_escala"] * (N - 1)) * (1 - min(P["custo_red_cap"], red))
def lerp_afixo(a, L): return a["v1"] + (a["v30"] - a["v1"]) * (L - 1) / 29.0

def inimigo(id, N):
	a = IN[id]; p = P["inimigo"]; cat = a["cat"]
	pv = p["pv_base"] * (1 + p["pv_a"] * (N - 1) + p["pv_b"] * (N - 1) ** 2) * p["cat_pv"][cat] * a["pv"]
	dano = (p["dano_a"] + p["dano_b"] * N + p["dano_c"] * N * N) * p["cat_dano"][cat] * a["dano"]
	d = (p["def_a"] + p["def_b"] * N)
	po = P["postura"]
	postura = (po["inim_base"] + po["inim_nivel"] * N) * po["cat"][cat] * a["postura"]
	return {"id": id, "nome": a["nome"], "cat": cat, "N": N, "pv": pv, "dano": dano, "def": d * a["def"], "defm": d * a["defm"],
		"res": a.get("res", {}), "postura": postura, "limiar": 100 * P["status"]["cat_limiar"][cat]}

# pipeline de dano: devolve estágios
def calc_dano(db, mult, p_attr, aditivo, mults, crit, crit_mult, def_alvo, n_atk, res, vul=0.0, bloqueio=0.0, reducao=0.0, enfraq=0.0, pen=0.0):
	s = {}
	s["base"] = db
	s["hab"] = db * mult
	s["attr"] = s["hab"] * p_attr
	s["adit"] = s["attr"] * (1 + min(P["aditivo_cap"], aditivo))
	m = 1.0
	for x in mults: m *= x
	s["mult"] = s["adit"] * min(P["mult_cap"], m)
	s["crit"] = s["mult"] * (crit_mult if crit else 1.0)
	df = s["crit"] * (1 - enfraq)
	s["final"] = df
	r = mitigacao(def_alvo * (1 - pen), n_atk)
	x = df * (1 - r)
	x *= (1 - max(P["res_elem"]["min"], res))
	x *= (1 + min(P["mitig"]["vul_cap"], vul))
	x *= (1 - bloqueio)
	x *= (1 - reducao)
	x = max(x, df * P["mitig"]["piso"], 1.0 if df > 0 else 0.0)
	s["mitig_pct"] = r
	s["recebido"] = x
	return s

# ------------------------------------------------------------ itens
def item(slot, L, rar="raro", tipo=None, peso="media", afixos=(), q=None, roll=0.925, encantos=(), mitico=None, elem="gelo"):
	R = IT["raridades"][rar]
	q = q if q is not None else (R["qual"][0] + R["qual"][1]) / 2
	it = {"slot": slot, "nivel": L, "raridade": rar, "tipo": tipo, "peso": peso, "qual": q, "afixos": [], "encantos": list(encantos), "mitico": mitico}
	for k in afixos:
		a = IT["afixos"][k]; v = lerp_afixo(a, L) * roll * q
		if a.get("int"): v = max(1, round(v))
		it["afixos"].append({"k": k, "v": v, "e": elem if a.get("elem") else ""})
	return it

def item_stats(it):
	"""stats base do item (sem afixos)"""
	s = {}; L = it["nivel"]; q = it["qual"]
	if it["slot"] == "arma":
		w = IT["armas"][it["tipo"]]; s["dano_arma"] = curva(L) * w["base"] * q
	elif it["slot"] == "secundaria":
		if it["tipo"] == "catalisador":
			c = IT["secundarias"]["catalisador"]; s["poder_mag"] = (c["poder_a"] + c["poder_b"] * L) * q
		elif it["tipo"] == "guarda":
			g = IT["secundarias"]["guarda"]; s["postura"] = (g["postura_a"] + g["postura_b"] * L) * q
	elif it["slot"] in IT["armaduras"]:
		a = IT["armaduras"][it["slot"]]; pw = IT["pesos"][it["peso"]]
		d = (a["a"] + a["b"] * L) * pw["arm"] * q
		s["armadura"] = d; s["armadura_mag"] = d * IT["armaduras"]["mag"]
		s["postura_peso"] = pw["postura"]; s["folego_regen_peso"] = pw["folego_regen"] / 5.0; s["esquiva_peso"] = pw["esquiva_custo"] / 5.0
	return s

# ------------------------------------------------------------ ficha
class Ficha:
	def __init__(self, N, nos, specs, poderes, base_extra, equip, hotbar=()):
		self.N = N; self.nos = list(nos); self.specs = list(specs); self.poderes = list(poderes)
		self.base = {a: P["atributos"]["inicial"][a] + base_extra.get(a, 0) for a in ATTRS}
		self.equip = equip; self.hotbar = list(hotbar); self.buff_attr = {}
		self.calc()

	def vert_nivel(self):
		v = {k: 0 for k in VT["vertentes"]}
		for n in self.nos: v[NOS[n]["vertente"]] += NOS[n]["custo"]
		return v

	def efeitos(self):
		ef = []
		for n in self.nos: ef += NOS[n]["efeitos"]
		for s in self.specs: ef += VT["especializacoes"][s]["efeitos"]
		for p in self.poderes: ef += PO[p]["efeitos"]
		return ef

	def calc(self):
		st = {}; fl = {}; hm = {}; item_attr = {a: 0 for a in ATTRS}
		def add(d, k, v): d[k] = d.get(k, 0) + v
		def aplicar(e):
			if e["t"] == "stat": add(st, e["k"], e["v"])
			elif e["t"] == "flag": add(fl, e["k"], e["v"])
			elif e["t"] == "hab": hm.setdefault(e["h"], {}); hm[e["h"]][e["k"]] = hm[e["h"]].get(e["k"], 0) + e["v"]
		for e in self.efeitos(): aplicar(e)
		enc_soma = {}; armadura = 0.0; armadura_mag = 0.0; postura_peso = 0; folego_reg = 0.0; esq_peso = 0.0
		self.arma = None; self.poder_mag = 0.0; self.guarda = False
		for slot, it in self.equip.items():
			if not it: continue
			b = item_stats(it)
			armadura += b.get("armadura", 0); armadura_mag += b.get("armadura_mag", 0)
			postura_peso += b.get("postura_peso", 0); folego_reg += b.get("folego_regen_peso", 0); esq_peso += b.get("esquiva_peso", 0)
			if slot == "arma": self.arma = it; self.dano_arma = b["dano_arma"]; self.dano_hab = curva(it["nivel"]) * it["qual"]
			if slot == "secundaria":
				self.poder_mag = b.get("poder_mag", 0.0)
				if it["tipo"] == "guarda": self.guarda = True; add(st, "postura", b["postura"])
			for a in it["afixos"]:
				k = a["k"]
				if k in ATTRS: item_attr[k] += a["v"]
				elif k == "res_elem": add(st, "res_" + a["e"], a["v"])
				else: add(st, k, a["v"])
			if it.get("mitico"):
				m = IT["miticos"][it["mitico"]]
				for k, v in m["afixos"].items():
					if k in ATTRS: item_attr[k] += v
					else: add(st, k, v)
				for e in m["efeitos"]: aplicar(e)
			for eid in it["encantos"]:
				E = EN["lista"][eid]
				for e in E["efeitos"]:
					if e["t"] == "stat":
						teto = E.get("teto", {}).get(e["k"])
						atual = enc_soma.get(e["k"], 0)
						v = e["v"] if teto is None else max(0, min(e["v"], teto - atual))
						enc_soma[e["k"]] = atual + v; add(st, e["k"], v)
					else: aplicar(e)
		self.st = st; self.fl = fl; self.hm = hm
		pa = P["atributos"]
		self.attr = {}; self.E = {}
		for a in ATTRS:
			v = min(pa["cap_natural"], self.base[a]) + min(pa["cap_itens"], item_attr[a]) + self.buff_attr.get(a, 0)
			v = max(pa["min"], v)
			self.attr[a] = v; self.E[a] = efetivo(v)
		E = self.E; N = self.N; sc = P["secundarios"]; vn = self.vert_nivel(); self.vn = vn
		pv = P["pv"]; pm = P["pm"]
		self.pv = (pv["base"] + sum(VT["vertentes"][k]["pv"] * vn[k] for k in vn) + E["con"] * (pv["con_a"] + pv["con_b"] * N) + st.get("pv_flat", 0)) * (1 + min(pv["pct_cap"], st.get("pv_pct", 0)))
		self.pm = (pm["base"] + sum(VT["vertentes"][k]["pm"] * vn[k] for k in vn) + (pm["int"] * E["int"] + pm["sab"] * E["sab"] + pm["car"] * E["car"]) * (1 + pm["fator_nivel"] * N) + st.get("pm_flat", 0)) * (1 + min(pm["pct_cap"], st.get("pm_pct", 0)))
		self.folego = P["folego"]["base"] + P["folego"]["con"] * E["con"] + st.get("folego_flat", 0)
		self.folego_regen = P["folego"]["regen"] * (1 + folego_reg)
		self.def_fis = (armadura + sc["def_fis_con"] * E["con"] + sc["def_fis_for"] * E["for"] + st.get("def_fis", 0)) * (1 + st.get("def_fis_pct", 0))
		self.def_mag = (armadura_mag + sc["def_mag_sab"] * E["sab"] + st.get("def_mag", 0)) * (1 + st.get("def_mag_pct", 0))
		c = P["crit"]
		self.crit = min(c["cap"], c["base"] + sc["crit_des"] * E["des"] + min(c["itens_cap"], st.get("crit_chance", 0)))
		self.crit_mult = min(c["mult_cap"], c["mult_base"] + min(c["mult_itens_cap"], st.get("crit_mult", 0)))
		self.vel_ataque = min(P["vel_ataque_cap"], min(sc["vel_ataque_des_cap"], sc["vel_ataque_des"] * E["des"]) + st.get("vel_ataque", 0))
		self.cdr = min(P["cdr_cap"], min(sc["cdr_int_cap"], sc["cdr_int"] * E["int"]) + st.get("cdr", 0))
		self.vel_mov = min(P["vel_mov_cap"], st.get("vel_mov", 0))
		self.postura = (P["postura"]["jogador_base"] + sc["postura_for"] * E["for"] + sc["postura_con"] * E["con"] + postura_peso + st.get("postura", 0)) * (1 + st.get("postura_pct", 0))
		self.res_cond = sc["res_cond_con"] * E["con"] + st.get("res_cond", 0)
		self.res_ctrl = sc["res_ctrl_sab"] * E["sab"] + st.get("res_ctrl", 0)
		self.regen_pm = self.pm * P["regen_pm"]["combate_pct"] * (1 + sc["regen_pm_sab"] * E["sab"]) * (1 + st.get("regen_pm_pct", 0))
		self.esquiva_custo = max(P["esquiva"]["min"], P["esquiva"]["custo"] - sc["esquiva_des"] * E["des"] + esq_peso + st.get("esquiva_custo", 0))
		self.bloqueio = min(0.9, (IT["secundarias"]["guarda"]["bloqueio"] if self.guarda else P["bloqueio"]["arma"]) + st.get("bloqueio", 0))
		self.ruptura_mult = 1 + sc["ruptura_car"] * E["car"] + st.get("ruptura_pct", 0)
		self.custo_red = st.get("custo_red", 0)
		self.gelo_basico = P["gelo_basico"] + st.get("gelo_basico", 0)
		self.marca_max = P["marca"]["max"] + st.get("marca_max", 0)
		self.cura_mult = 1 + sc["cura_sab"] * E["sab"] + st.get("cura_pct", 0)
		w = IT["armas"][self.arma["tipo"]] if self.arma else IT["armas"]["espada"]
		self.w = w
		self.p_fis = 1 + sum(c * E[a] for a, c in w["esc"].items()) + fl.get("fis_car", 0) * E["car"]
		self.intervalo = w["intervalo"] / (1 + self.vel_ataque)

	def p_mag(self, elem):
		esc = P["escola"].get(elem, "car")
		return 1 + P["esc_mag"] * self.E[esc] + self.poder_mag
	def aditivo(self, tipo, elem, hab=False):
		st = self.st; a = st.get("dano_pct", 0)
		a += st.get("dano_fis_pct", 0) if tipo == "fisico" else st.get("dano_mag_pct", 0)
		if elem != "fisico": a += st.get("dano_" + elem + "_pct", 0)
		if hab: a += st.get("dano_hab_pct", 0)
		return a
	def ruptura(self, hab_mult=1.0, combo=1.0):
		return self.w["ruptura"] * hab_mult * combo * (1 + P["postura"]["nivel"] * (self.N - 1)) * self.ruptura_mult

# ------------------------------------------------------------ builds
def montar(build, N):
	"""aplica a ordem da build até o nível N; devolve Ficha"""
	nos = []; specs = []; pts = N; vn = {k: 0 for k in VT["vertentes"]}
	for nid in build["nos"]:
		n = NOS[nid]; c = n["custo"]
		if c > pts: break
		if vn[n["vertente"]] < P["tiers"][str(min(3, n["tier"]))]: raise Exception(f"tier {nid}")
		if n.get("spec") and n["spec"] not in specs:
			lim = P["especializacao"]["nivel1"] if not specs else P["especializacao"]["nivel2"]
			if N < lim or vn[n["vertente"]] < P["especializacao"]["pontos"] or len(specs) >= 2: break
			specs.append(n["spec"])
		nos.append(nid); vn[n["vertente"]] += c; pts -= c
	extra = {}
	for i, a in enumerate(build["atributos"]):
		if (i + 1) * 2 <= N: extra[a] = extra.get(a, 0) + 1
	base = {a: P["atributos"]["inicial"][a] + extra.get(a, 0) for a in ATTRS}
	pods = []
	for lv in P["poder_niveis"]:
		if lv > N: break
		for pid in build["poderes"]:
			if pid in pods: continue
			if req_ok(PO[pid]["req"], base, vn, lv): pods.append(pid); break
	eq = {}
	for slot, d in build["equip"].items():
		if d.get("mitico"):
			eq[slot] = item(slot, max(1, N), "mitico", tipo=d.get("tipo"), peso=d.get("peso", "media"), mitico=d["mitico"], encantos=d.get("enc", []) if N >= 5 else [])
		else:
			rar = "raro" if N >= 5 else "incomum"
			af = d.get("af", [])[: IT["raridades"][rar]["afixos"]]
			enc = d.get("enc", [])[: IT["raridades"][rar]["slots_enc"]]
			eq[slot] = item(slot, N, rar, tipo=d.get("tipo"), peso=d.get("peso", build.get("peso", "media")), afixos=af, encantos=enc)
	return Ficha(N, nos, specs, pods, extra, eq, build.get("hotbar", []))

def req_ok(req, base, vn, nivel):
	for k, v in req.items():
		if k == "nivel":
			if nivel < v: return False
		elif k.startswith("vert_n:"):
			if sum(1 for x in vn.values() if x >= int(k.split(":")[1])) < v: return False
		elif k.startswith("vert:"):
			if max(vn[x] for x in k[5:].split("|")) < v: return False
		else:
			if max(base[x] for x in k.split("|")) < v: return False
	return True

if __name__ == "__main__":
	print(curva(1), curva(10), curva(30), xp_prox(1), xp_prox(29))
	print(inimigo("praga", 1))
