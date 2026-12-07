# Simulador de combate em passos de 0,05 s usando as fórmulas de modelo.py
import random, modelo as M
from builds import B
BD = {b["id"]: b for b in B}
P = M.P; H = M.H; ST = M.ST

def sim(build_id, N, inim_id, n_inim=1, evita=0.75, bloqueia=0.0, seed=7, tmax=240.0, log=False):
	f = M.montar(BD[build_id], N); rng = random.Random(seed)
	E = [dict(M.inimigo(inim_id, N), hp=0.0) for _ in range(n_inim)]
	for e in E:
		e["hp"] = e["pv"]; e["acum"] = {}; e["st"] = {}; e["marca"] = 0; e["rup"] = 0.0; e["quebras"] = 0; e["prox"] = 1.0
	arq = M.IN[inim_id]; ataques = arq["ataques"]
	pv = f.pv; pm = f.pm; fol = f.folego; t = 0.0; cds = {}; atk_t = 0.0; combo = 0
	R = {"dano": 0.0, "recebido": 0.0, "mitigado": 0.0, "pm": 0.0, "crits": 0, "golpes": 0, "habs": {}, "status": {}, "quebras": 0, "detonacoes": 0, "esquivas": 0, "bloqueios": 0}
	usou_pm_hab = 0
	def vivos(): return [e for e in E if e["hp"] > 0]
	def aplica_status(e, nome, v):
		cat = e["cat"]; lim = 100 * P["status"]["cat_limiar"][cat]
		if e["st"].get("dr_" + nome, -1) > t: lim *= P["status"]["dr_mult"]
		v *= 1 + f.st.get("acumulo_pct", 0) + f.st.get("acumulo_" + nome, 0)
		e["acum"][nome] = e["acum"].get(nome, 0) + v
		if e["acum"][nome] >= lim:
			e["acum"][nome] = 0; e["st"]["dr_" + nome] = t + P["status"]["dr_tempo"]
			R["status"][nome] = R["status"].get(nome, 0) + 1
			if nome == "congelamento":
				if cat == "chefe": e["st"]["enregelado"] = t + 6; e["rup"] += e["postura"] * 0.15
				else: e["st"]["congelado"] = t + ST["congelamento"]["dur"] + f.st.get("congela_dur", 0)
			elif nome == "sangramento":
				x = e["pv"] * ST["sangramento"]["pct"][cat]; e["hp"] -= x; R["dano"] += x
			elif nome == "atordoamento":
				if cat == "chefe": e["rup"] += e["postura"] * 0.2
				else: e["st"]["atordoado"] = t + 1.0
			elif nome in ("lentidao", "vulnerabilidade", "enfraquecimento", "queimadura", "envenenamento"):
				e["st"][nome] = t + ST[nome]["dur"]
	def golpe(e, db, mult, pfator, tipo, elem, hab=None, rupt=1.0, forca_crit=False, pen=0.0, acum=None):
		costas = f.st.get("crit_costas", 0) > 0 and rng.random() < 0.5
		cc = f.crit + (f.fl.get("frio_cortante", 0) if e["st"].get("congelado", 0) > t else 0) + ((P["crit"]["costas"] + f.st.get("crit_costas", 0)) if costas else 0)
		crit = forca_crit or rng.random() < min(P["crit"]["cap"], cc)
		mults = [f.fl["costas_mult"]] if costas and f.fl.get("costas_mult") else []
		if e["st"].get("quebra", 0) > t: mults.append(P["postura"]["quebra_mult"])
		if f.fl.get("execucao") and (e["st"].get("quebra", 0) > t or e["st"].get("congelado", 0) > t or e["st"].get("atordoado", 0) > t): mults.append(f.fl["execucao"])
		if tipo == "fisico" and e["st"].get("congelado", 0) > t: mults.append(ST["congelamento"]["mult_quebra"]); e["st"]["congelado"] = 0
		adit = f.aditivo(tipo, elem, hab is not None)
		if e["cat"] != "comum": adit += f.fl.get("cacador", 0)
		if any(e["st"].get(k, 0) > t for k in ("lentidao", "vulnerabilidade", "queimadura", "congelado")): adit += f.fl.get("vs_status", 0)
		vul = ST["vulnerabilidade"]["vul_chefe" if e["cat"] == "chefe" else "vul"] if e["st"].get("vulnerabilidade", 0) > t else 0
		d = e["def"] if tipo == "fisico" else e["defm"] * (1 - f.fl.get("marca_defmag", 0) * e["marca"])
		s = M.calc_dano(db, mult, pfator, adit, mults, crit, f.crit_mult, d, N, e["res"].get(elem, 0), vul=vul, pen=pen)
		x = s["recebido"]; e["hp"] -= x; R["dano"] += x; R["golpes"] += 1; R["crits"] += crit
		if hab: R["habs"][hab] = R["habs"].get(hab, 0) + x
		if tipo == "fisico" or hab:
			e["rup"] += f.ruptura(rupt) if tipo == "fisico" else 8 * rupt * (1 + 0.1 * (N - 1))
		if e["rup"] >= e["postura"] * (1 + min(P["postura"]["quebra_inc_max"], P["postura"]["quebra_inc"] * e["quebras"])):
			e["rup"] = 0; e["quebras"] += 1; R["quebras"] += 1
			if e["cat"] == "chefe": e["st"]["quebra"] = t + P["postura"]["quebra_dur"]
			else: e["prox"] = max(e["prox"], t + P["postura"]["cambaleio"])
		if elem == "gelo":
			if crit: aplica_status(e, "congelamento", 30 * P["crit"]["acumulo_gelo"])
		if acum:
			for k, v in acum.items(): aplica_status(e, k, v)
		if elem in P["marca"]["detonadores"] or (elem == "aether" and f.fl.get("aether_detona")):
			if e["marca"] >= 3:
				dd = M.curva(N) * P["marca"]["detonacao_mult"] * f.p_mag("gelo") * (1 + f.st.get("detonacao_pct", 0))
				for o in vivos(): o["hp"] -= dd * (1 - M.mitigacao(o["defm"], N)); R["dano"] += dd * (1 - M.mitigacao(o["defm"], N))
				e["marca"] = 0; R["detonacoes"] += 1
		return crit
	def marca(e, n): e["marca"] = min(f.marca_max, e["marca"] + n)

	while t < tmax and vivos() and pv > 0:
		t += 0.05; atk_t -= 0.05
		pm = min(f.pm, pm + f.regen_pm * 0.05); fol = min(f.folego, fol + f.folego_regen * 0.05)
		alvo = vivos()[0]
		if pv < f.pv * 0.35 and R.setdefault("curas", 0) < 3:
			pv = min(f.pv, pv + f.pv * 0.4); R["curas"] += 1
		# --- jogador
		usou = False
		if atk_t <= 0:
			for hid in f.hotbar:
				if hid not in [M.NOS[n].get("hab") for n in f.nos]: continue
				h = H[hid]; c = M.custo_hab(h["custo"], N, f.custo_red)
				if cds.get(hid, 0) > t or pm < c: continue
				if h["tipo"] in ("protecao", "suporte") and pv > f.pv * 0.6 and hid not in ("brado_guerra", "passo_fantasma"): continue
				pm -= c; R["pm"] += c; cds[hid] = t + h["recarga"] * (1 - f.cdr); usou = True; atk_t = 0.6
				hm = f.hm.get(hid, {})
				if h["tipo"] in ("fisico", "magico", "hibrido"):
					alvos = vivos() if h["forma"] in ("cone", "circulo", "zona", "zona_self", "canal", "runa", "colapso", "chuva", "linha") else vivos()[: int(h.get("alvos", 1) + hm.get("alvos", 0)) if h["forma"] == "multi" else (1 + int(h.get("saltos", 0) + hm.get("saltos", 0)) if h["forma"] == "cadeia" else 1)]
					ac = int(h.get("acertos", 1) + hm.get("acertos", 0))
					ticks = int(h["dur"] / h.get("tick", 1)) if h["forma"] in ("zona", "zona_self") else 1
					mult = h["mult"]
					if h["forma"] == "multi" and h.get("divide", 0) + hm.get("divide", 0) > 0: mult = mult / max(1, len(alvos))
					for e in alvos:
						for _ in range(ac * ticks):
							if e["hp"] <= 0: break
							if h["tipo"] == "fisico": golpe(e, f.dano_hab, mult, f.p_fis, "fisico", "fisico", hid, h.get("ruptura", 1.0), pen=h.get("penetracao", 0), acum=h.get("acumulo"))
							elif h["tipo"] == "hibrido":
								golpe(e, f.dano_hab, mult * 0.5, f.p_fis, "fisico", "fisico", hid)
								golpe(e, M.curva(N), mult * 0.5, f.p_mag(h["elemento"]), "magico", h["elemento"], hid, acum=h.get("acumulo"))
							else: golpe(e, M.curva(N), mult, f.p_mag(h["elemento"]), "magico", h["elemento"], hid, acum=h.get("acumulo"))
						marca(e, h.get("marca", 0) + h.get("marca_por_s", 0) * h.get("dur", 0))
				elif h.get("protecao"):
					pass
				break
			if not usou:
				w = f.w; cm = P["combo"]["mult"][combo]; cr = P["combo"]["ruptura"][combo]
				golpe(alvo, f.dano_arma, cm, f.p_fis, "fisico", "fisico", None, cr, acum={"envenenamento": f.fl["golpe_veneno"]} if f.fl.get("golpe_veneno") else None)
				if alvo["hp"] > 0:
					golpe(alvo, f.dano_arma * f.gelo_basico, cm, f.p_mag("gelo"), "magico", "gelo")
				if combo == 2 and f.fl.get("combo3_marca"): marca(alvo, 1)
				pm = min(f.pm, pm + f.pm * P["regen_pm"]["golpe_pct"])
				combo = (combo + 1) % 3; atk_t = f.intervalo * (1.35 if combo == 0 else 1.0)
		# --- inimigos
		for e in vivos():
			if any(e["st"].get(k, 0) > t for k in ("congelado", "atordoado", "quebra")): e["prox"] = max(e["prox"], t + 0.05); continue
			if t >= e["prox"]:
				a = ataques[rng.randrange(len(ataques))] if e["cat"] != "chefe" else ataques[min(len(ataques) - 1, int(t / 7) % len(ataques))]
				lento = 1 + (ST["lentidao"]["atk"] * (0.5 if e["cat"] == "chefe" else 1) if e["st"].get("lentidao", 0) > t else 0)
				e["prox"] = t + (a["janela"] + a["ativo"] + a["rec"] + P["inimigo"]["pausa"][e["cat"]]) * lento
				if rng.random() < evita and fol >= f.esquiva_custo:
					fol -= f.esquiva_custo; R["esquivas"] += 1; continue
				bl = 0.0
				if rng.random() < bloqueia: bl = f.bloqueio; R["bloqueios"] += 1; fol -= M.custo_bloqueio(e["dano"] * a["mult"], N, f.E["for"])
				enf = ST["enfraquecimento"]["dano"] if e["st"].get("enfraquecimento", 0) > t else 0
				res = f.st.get("res_" + a["elem"], 0)
				s = M.calc_dano(e["dano"], a["mult"], 1.0, 0, [], False, 1.0, f.def_fis if a["elem"] == "fisico" else f.def_mag, N, res, bloqueio=bl, enfraq=enf)
				pv -= s["recebido"]; R["recebido"] += s["recebido"]; R["mitigado"] += s["final"] - s["recebido"]
	R.update({"t": round(t, 1), "pv_final": max(0, pv), "pv_max": f.pv, "vitoria": not vivos(), "ficha": f})
	return R

if __name__ == "__main__":
	for b in ("canonico", "lamina_pesada", "sombra_gelida", "coracao_inverno", "bastiao"):
		for N in (10, 20, 30):
			for inim, n in (("praga", 4), ("praga_robusta", 1), ("oni_infero", 1)):
				r = sim(b, N, inim, n, bloqueia=0.6 if b == "bastiao" else 0.0)
				r.setdefault("curas", 0)
				print(f"{b[:10]:10} N{N} {inim[:8]:8}x{n} t={r['t']:6.1f} venceu={r['vitoria']!s:5} DPS={r['dano']/r['t']:6.1f} recebido={r['recebido']:6.0f} PV={r['pv_final']:4.0f}/{r['pv_max']:.0f} PM={r['pm']:5.0f} curas={r['curas']} crit={r['crits']}/{r['golpes']} quebras={r['quebras']} det={r['detonacoes']} st={r['status']}")
