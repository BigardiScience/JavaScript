extends Node
## Testes do sistema RPG. Rodar: Testar.bat (resultado em testes/integracao.json).
## Cobre regras da ficha, todas as habilidades, IA dos inimigos, aparar, salvamento,
## equipamento e menus. Qualquer erro de script durante o teste também conta como falha.
const Rules = preload("res://rpg/ficha.gd")
const PaperDoll = preload("res://rpg/paper_doll.gd")
const TIPOS_DE_DANO := ["golpe", "giro", "investida", "projetil", "area", "multi", "passo"]

var m
var falhas: Array = []
var ok := 0
var erros := ErrorCounter.new()


## Conta os erros de script e do motor enquanto o teste roda.
class ErrorCounter extends Logger:
	var lista: Array = []
	var trava := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		trava.lock()
		lista.append("%s (%s:%d %s)" % [rationale if not rationale.is_empty() else code, file.get_file(), line, function])
		trava.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


## Itens que antes vinham de início; agora são coletados na história.
const KIT := ["elmo_kaiho", "couro_batido", "luvas_aderentes", "calcas_viagem", "botas_campo", "espada_longa", "montante", "escudo_leve"]


func kit(ficha: RpgFicha) -> void:
	for id in KIT:
		ficha.equipamento.obter(id)


func checa(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas.append(nome)


## Espera pelo relógio do jogo (o mesmo que move os personagens e os golpes).
func espera(segundos: float) -> void:
	var fim: float = m.clock + segundos
	var quadros := 0
	while m.clock < fim and quadros < 4000:
		await get_tree().process_frame
		quadros += 1


func vivos() -> Array:
	var r := []
	for e in m.enemies:
		if not e.dead:
			r.append(e)
	return r


func soma_pv() -> float:
	var t := 0.0
	for e in vivos():
		t += e.hp
	return t


## Encerra o encontro atual e começa o próximo da arena.
func nova_onda() -> void:
	for e in vivos():
		m.hurt_enemy(e, 99999.0, Vector2.ZERO)
	var limite := 0
	while m.in_combat and limite < 120:
		await get_tree().process_frame
		limite += 1
	m.rpg.next_wave()
	await get_tree().process_frame


## Coloca o Tatsuya na origem olhando para o norte e os inimigos parados logo à frente.
func posicionar(congelar := true) -> void:
	m.player.position = Vector3(0, 0, 4)
	m.player.feet = 0.0
	m.player.face = PI
	m.dodge_t = 0.0
	m.iframe = 0.0
	var i := 0
	for e in vivos():
		e.position = Vector3(-0.7 + 0.7 * i, 0, 2.4)
		e.feet = 0.0
		e.face = 0.0
		e.hp = 99999.0
		e.max_hp = 99999.0
		e.params["st"] = {}
		if congelar:
			e.params["st"]["atordoado"] = 999.0
			e.state = "recover"
			e.st_t = 999.0
		i += 1


## Exercita as transições pela IA real. O alvo sai da mira no segundo soco.
func testar_combo_oni(oni: Actor) -> void:
	# A arena já estava em combate. Deixa dissipar os anéis da sequência anterior.
	var dt := 1.0 / 60.0
	for i in 150:
		m.rpg.atualizar_aneis_oni(dt)
	posicionar(false)
	oni.position = Vector3.ZERO
	oni.state = "chase"
	oni.params["cd_esmagar"] = 0.0
	m.player.position = Vector3(2.6, 0, 0)
	m.hp = 99999.0
	m.rpg.rules.hp = m.hp
	var passos: Array[String] = []
	var aneis: Array = []
	var acertos_onda := 0
	var acertos_anel := 0
	var dano_no_soco := false
	var terminou := false
	var quadros_ok := true
	for i in 400:
		m.iframe -= dt
		var pv: float = m.hp
		m.rpg.atualizar_aneis_oni(dt)
		if m.hp < pv:
			acertos_anel += 1
		if terminou:
			if m.rpg.aneis_oni.is_empty():
				break
			continue
		var antes := oni.state
		pv = m.hp
		m.rpg.update_enemy(oni, dt)
		m.animate(oni, dt)
		if m.hp < pv:
			if antes == "oni_impacto":
				acertos_onda += 1
				m.player.position.x = 4.35
			else:
				dano_no_soco = true
		if antes == oni.state:
			continue
		passos.append(oni.state)
		if oni.state == "recover":
			terminou = true
			continue
		if oni.state in ["oni_direto", "oni_cruzado"] and not m.rpg.aneis_oni.is_empty():
			aneis.append(m.rpg.aneis_oni.back())
			if aneis.size() == 2:
				m.player.position.z += 3.0
		var pose := oni.state.trim_prefix("oni_")
		var quadros: Array = oni.lib["frames"]["side"].get(pose, [])
		quadros_ok = quadros_ok and not quadros.is_empty() and oni.spr.texture == quadros[0]["tex"]
	checa(passos == ["oni_agachar", "oni_salto", "oni_impacto", "oni_mira", "oni_direto",
		"oni_mira", "oni_cruzado", "oni_mira", "oni_direto", "recover"], "Oni salta, aterrissa e dá três socos")
	checa(quadros_ok, "Oni usa os quadros próprios em todas as fases do combo")
	checa(acertos_onda == 1 and not dano_no_soco, "Onda inicial acerta uma vez e o soco no piso não causa dano instantâneo à distância")
	checa(aneis.size() == 3 and m.rpg.aneis_oni.is_empty(), "Um anel por soco, todos com percurso finito")
	checa(aneis.size() == 3 and aneis[0].acertou and not aneis[1].acertou and aneis[2].acertou and acertos_anel == 2,
		"Primeiro anel acerta, esquiva evita o segundo e o terceiro corrige a mira e acerta uma vez")
	oni.state = "oni_mira"
	oni.params["socos_oni"] = 0
	m.rpg.aplicar_status(oni, "atordoado", 1.0)
	m.rpg.update_enemy(oni, dt)
	checa(oni.state == "recover" and oni.params["socos_oni"] == 0, "Interromper a mira cancela o restante da série")


## Camada de teste com o mesmo canvas e os mesmos quadros do corpo.
func camada_falsa(base: Dictionary, cor: Color) -> Dictionary:
	var frames := {}
	for dk in base["frames"]:
		frames[dk] = {}
		for an in base["frames"][dk]:
			var lista := []
			for q in base["frames"][dk][an]:
				var t: Texture2D = q["tex"]
				var img := Image.create(t.get_width(), t.get_height(), false, Image.FORMAT_RGBA8)
				img.fill_rect(Rect2i(0, 0, t.get_width(), maxi(1, t.get_height() / 5)), cor)
				lista.append({"tex": ImageTexture.create_from_image(img), "foot": q["foot"]})
			frames[dk][an] = lista
	return {"frames": frames, "ph": base["ph"]}


## Mochila, trocas, mãos ocupadas e bônus dos itens.
func testar_gerenciador_de_equipamento() -> void:
	var f = Rules.new()
	kit(f)
	var b = f.equipamento
	var cap: int = b.CAPACIDADE
	checa(not b.possui("") and b.possui("uniforme") and "uniforme" not in b.inventario, "mochila: item vestido não ocupa espaço")
	var def0: int = f.defesa()
	var r: Dictionary = b.equipar("couro_batido", "guerreiro")
	checa(r["erro"] == "" and r["devolvidos"] == ["uniforme"] and "uniforme" in b.inventario, "equipar devolve o item anterior à mochila")
	checa(f.defesa() == def0 + 1, "Defesa atualiza com a armadura nova")
	var arc = Rules.new()
	kit(arc)
	arc.equipamento.obter("adaga")
	arc.equipamento.equipar("adaga", "arcanista")
	checa(arc.equipamento.equipar("escudo_leve", "arcanista")["erro"] == "" and arc.equipamento.penalidade_sem_proficiencia("arcanista") == 1, "escudo sem proficiência entra com penalidade no dano")
	checa(arc.equipamento.equipar("montante", "arcanista")["erro"] != "", "arma marcial sem proficiência é bloqueada")
	b.equipar("espada_longa", "guerreiro")
	r = b.equipar("escudo_leve", "guerreiro")
	checa(r["erro"] == "" and b.equipado.get("escudo", "") == "escudo_leve" and f.defesa() == def0 + 2, "escudo equipado soma Defesa")
	r = b.equipar("montante", "guerreiro")
	checa(r["erro"] == "" and r["devolvidos"].has("espada_longa") and r["devolvidos"].has("escudo_leve"), "duas mãos guarda arma e escudo juntos")
	checa(not b.equipado.has("uma_mao") and not b.equipado.has("escudo") and f.arma()["estilo"] == "montante", "duas mãos deixa a outra mão livre")
	r = b.equipar("escudo_leve", "guerreiro")
	checa(r["erro"] != "" and b.equipado.get("duas_maos") == "montante" and "escudo_leve" in b.inventario, "escudo exige uma arma de uma mão")
	r = b.equipar("shirogane", "guerreiro")
	checa(r["erro"] == "" and b.equipado.get("duas_maos", "") == "shirogane" and not b.equipado.has("escudo"), "Shirogane usa as duas mãos e guarda o escudo")
	b.equipar("espada_longa", "guerreiro")
	b.equipar("escudo_leve", "guerreiro")

	# Mochila cheia: duas mãos não entra (precisaria guardar duas peças) e nada sai.
	while b.inventario.size() < cap:
		b.inventario.append("botas_campo")
	var antes: Dictionary = b.equipado.duplicate()
	r = b.equipar("montante", "guerreiro")
	checa(r["erro"].begins_with("Mochila cheia") and b.equipado == antes and "montante" in b.inventario, "mochila cheia bloqueia duas mãos com escudo")
	r = b.desequipar("escudo")
	checa(r["erro"] != "" and b.equipado.get("escudo", "") == "escudo_leve", "mochila cheia bloqueia desequipar")
	b.inventario.erase("botas_campo")
	r = b.desequipar("uma_mao")
	checa(r["erro"] != "" and b.equipado == antes, "uma vaga não basta para guardar arma e escudo juntos")
	b.inventario.append("botas_campo")
	checa(b.trocar("peitoral", "", "guerreiro") != "", "ficha também respeita a mochila cheia")
	r = b.equipar("uniforme", "guerreiro")
	checa(r["erro"] == "" and r["devolvidos"] == ["couro_batido"], "troca direta funciona com a mochila cheia")
	checa(not b.obter("adaga"), "item novo não entra com a mochila cheia")
	while b.inventario.count("botas_campo") > 1:
		b.inventario.erase("botas_campo")
	r = b.desequipar("uma_mao")
	checa(r["erro"] == "" and r["devolvidos"] == ["espada_longa", "escudo_leve"] and not b.equipado.has("escudo"), "desequipar a arma guarda também o escudo")
	checa(b.equipar("escudo_leve", "guerreiro")["erro"] != "", "escudo não equipa com a mão direita vazia")
	checa(b.trocar("uma_mao", "escudo_leve", "guerreiro") != "", "escudo só entra pela mão esquerda")

	# Bônus de ataque soma no dano dos golpes com arma.
	checa(f.obter_item("espada_longa_cruel") and b.equipar("espada_longa_cruel", "guerreiro")["erro"] == "", "equipa espada longa cruel")
	checa(f.bonus_ataque() == 1, "bônus de ataque dos itens (cruel +1)")

	# Salvamento novo e saves antigos (que listavam os vestidos na mochila também).
	var c = Rules.new()
	c.restore(f.serialize())
	checa(c.equipamento.equipado == b.equipado and c.equipamento.inventario.size() == b.inventario.size(), "salvamento da mochila e do equipamento")
	var velho = Rules.new()
	velho.equipamento.restore({"inventario": ["shirogane", "uniforme", "montante", "escudo_leve"], "equipado": {"uniforme": "x", "peitoral": "uniforme", "duas_maos": "montante", "escudo": "escudo_leve"}}, "guerreiro")
	var ve = velho.equipamento
	var duplicado := false
	for id in ve.inventario:
		if ve.inventario.count(id) > 1 or id in ve.equipado.values():
			duplicado = true
	checa(not duplicado, "save antigo não duplica itens")
	checa(ve.equipado.get("duas_maos", "") == "montante" and not ve.equipado.has("escudo") and "escudo_leve" in ve.inventario, "save antigo respeita duas mãos")


## Itens do livro (Tabelas 3-3 e 3-4) e a adaptação: ritmo, carga, penalidade, espólios.
func testar_foco_arcano() -> void:
	var Grimorio = preload("res://rpg/magia/grimorio.gd")
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar rules\n"
	stub.reload()
	var ctrl: Node = stub.new()
	var f = Rules.new()
	ctrl.rules = f
	var e = f.equipamento
	var mago = Grimorio.caminho("mago")
	var bruxo = Grimorio.caminho("bruxo")
	var seta = Grimorio.magia("seta_infalivel")
	# Mago: cajado ou grimório.
	e.equipado = {}
	var sem_foco: Dictionary = mago.verificar(ctrl, seta, 1)
	checa(not sem_foco["ok"] and not sem_foco["gasta_pm"], "Mago sem cajado nem grimório não lança")
	e.restore({"equipado": {"escudo": "grimorio_arcano", "uma_mao": "adaga"}}, "arcanista")
	checa(e.arma().get("foco") == "livro" and "adaga" in e.inventario, "save antigo migra o grimório para duas mãos")
	checa(mago.verificar(ctrl, seta, 1)["ok"], "Mago lança com o grimório")
	e.equipado = {"duas_maos": "cajado_arcano"}
	checa(mago.verificar(ctrl, seta, 1)["ok"], "Mago lança com o cajado")
	e.restore({"equipado": {"escudo": "escudo_leve"}}, "arcanista")
	checa(not e.equipado.has("escudo") and "escudo_leve" in e.inventario, "save antigo guarda escudo sem arma na direita")
	e.liberar_tudo()
	e.equipar("adaga", "arcanista")
	e.equipar("escudo_pesado", "arcanista")
	var r: Dictionary = e.equipar("cajado_arcano", "arcanista")
	checa(r["devolvidos"] == ["adaga", "escudo_pesado"], "cajado de duas mãos guarda a arma e o escudo")
	checa(e.equipar("escudo_leve", "arcanista")["erro"] != "", "cajado bloqueia o escudo")
	e.equipado = {"escudo": "varinha_arcana"}
	checa(not mago.verificar(ctrl, seta, 1)["ok"], "varinha não serve de foco para o Mago")

	checa(bruxo.verificar(ctrl, seta, 1)["ok"], "Bruxo lança através do cajado empunhado")
	e.equipado = {"escudo": "varinha_arcana"}
	checa(bruxo.verificar(ctrl, seta, 1)["ok"], "Bruxo mantém a varinha como foco na mão esquerda")
	ctrl.free()


func testar_itens_do_livro() -> void:
	var E = Rules.Equipment
	var completos := true
	for id in E.ITENS:
		var it: Dictionary = E.ITENS[id]
		if not it.has("peso") or not it.has("desc") or not E.SLOTS.has(it["slot"]):
			completos = false
		if it["slot"] in ["uma_mao", "duas_maos"] and id != "shirogane":
			for campo in ["dados", "critico", "mult_critico", "categoria", "estilo", "alcance"]:
				if not it.has(campo):
					completos = false
		if it["slot"] in ["peitoral", "escudo"] and (not it.has("defesa") or not it.has("penalidade")):
			completos = false
	checa(completos, "itens do livro com todos os campos")
	checa(E.ITENS.size() >= 40, "armas, armaduras e escudos do livro cadastrados")
	var mt: Dictionary = E.ITENS["montante"]
	checa(mt["dados"] == "2d6" and int(mt["critico"]) == 19 and float(mt["peso"]) == 4.0, "Montante como no livro (2d6, 19, 4kg)")
	var ac: Dictionary = E.ITENS["armadura_completa"]
	checa(int(ac["defesa"]) == 10 and int(ac["penalidade"]) == 5 and ac.get("pesada", false), "Armadura completa como no livro (+10, –5, pesada)")
	checa(int(E.ITENS["escudo_pesado"]["defesa"]) == 2 and int(E.ITENS["machado_guerra"]["mult_critico"]) == 3, "escudo pesado +2 e machado de guerra ×3")
	var espolios_ok := true
	for tipo in E.ESPOLIOS:
		for id in E.ESPOLIOS[tipo][1]:
			if not E.ITENS.has(id):
				espolios_ok = false
	checa(espolios_ok, "tabela de espólios só com itens existentes")

	# Equilíbrio: dano médio por segundo de cada arma marcial fica perto da espada longa.
	var r = Rules.new()
	kit(r)
	var base := 0.0
	var faixa_ok := true
	var dps := {}
	for id in E.ITENS:
		var it: Dictionary = E.ITENS[id]
		if it.get("proficiencia", "") != "marcial" or not it.has("dados"):
			continue
		var p := (21.0 - float(it["critico"])) / 20.0
		var medio: float = Rules.media(str(it["dados"])) * (1.0 + p * (float(it["mult_critico"]) - 1.0)) + float(it.get("ataque", 0)) + 4.0
		dps[id] = medio * float(E.VELOCIDADE[it["categoria"]])
	base = dps["espada_longa"]
	for id in dps:
		if absf(dps[id] / base - 1.0) > 0.15 and id != "espada_longa_cruel":
			faixa_ok = false
	checa(faixa_ok, "armas marciais equilibradas (±15% da espada longa)")

	r.equipamento.obter("adaga")
	r.equipamento.equipar("adaga", "guerreiro")
	checa(is_equal_approx(r.velocidade_arma(), 1.15), "arma leve golpeia mais rápido")
	r.equipamento.equipar("montante", "guerreiro")
	checa(is_equal_approx(r.velocidade_arma(), 0.85), "arma de duas mãos golpeia mais devagar")
	var des_def: int = r.defesa()
	r.obter_item("brunea")
	r.equipamento.equipar("brunea", "guerreiro")
	checa(r.defesa() == des_def - r.mod("des") + 5 - 2 and is_equal_approx(r.stats()["move"], 6.0 / 9.0), "armadura pesada: sem Destreza e –3m")
	checa(r.penalidade_armadura() == 2 and r.penalidade_no_dano() == 0, "penalidade de armadura com proficiência não tira dano")
	var a2 = Rules.new()
	a2.restore({})
	a2.historico = ["arcanista"]
	a2.obter_item("brunea")
	a2.equipamento.equipar("brunea", "arcanista")
	checa(a2.equipamento.item("peitoral").get("nome", "") == "Brunea" and a2.penalidade_no_dano() == 2, "armadura sem proficiência: penalidade sai do dano")

	# Carga: até 3× a Força sem penalidade; acima, –3m e penalidade –2; nunca acima de 10×.
	var c = Rules.new()
	var livre: float = c.carga_livre()
	checa(is_equal_approx(livre, 54.0) and is_equal_approx(c.carga_maxima(), 180.0), "carga do livro com Força 18 (mod +4)")
	for id in ["armadura_completa", "meia_armadura", "cota_malha"]:
		c.obter_item(id)
	checa(c.sobrecarregado() and c.penalidade_armadura() >= 2 and c.stats()["move"] < 1.0, "sobrecarga reduz deslocamento e dá penalidade")
	c.equipamento.inventario.clear()
	for i in 6:
		c.equipamento.inventario.append("armadura_completa")
	checa(c.obter_item("loriga"), "pega item enquanto cabe na carga máxima")
	checa(not c.obter_item("cota_malha"), "carga máxima (10× a Força) bloqueia item pesado")
	c.equipamento.inventario.clear()
	for i in 7:
		c.equipamento.inventario.append("armadura_completa")
	checa(not c.obter_item("adaga"), "acima de 10× a Força não pega mais nada")

	# Espólio: o Oni sempre deixa um item do livro.
	var antes: int = m.rpg.rules.equipamento.inventario.size()
	m.rpg.soltar_espolio("oni_infero")
	checa(m.rpg.rules.equipamento.inventario.size() == antes + 1 or m.rpg.rules.equipamento.mochila_cheia(), "Oni deixa equipamento")


func testar_catalogo_animado() -> void:
	var equipamento = Rules.Equipment.new()
	var ataques = preload("res://rpg/ataques_armas.gd")
	equipamento.liberar_tudo()
	var golpes := {}
	var total: int = 0
	var valido: bool = true
	var separados: bool = true
	var livro_animado := false
	var p = m.player
	var corpo: Dictionary = m.load_sprites("tatsuya")["frames"]["side"]
	var doll = m.PaperDoll.new(p)
	for id in equipamento.ITENS:
		var item: Dictionary = equipamento.ITENS[id]
		var slot: String = item["slot"]
		if slot not in ["uma_mao", "duas_maos"]:
			continue
		total += 1
		var livro: bool = item.get("perfil_animacao") == "grimorio"
		valido = valido and equipamento.possui(id) and (livro or ataques.GOLPES.has(id))
		separados = separados and (item["categoria"] == "duas_maos") == (slot == "duas_maos")
		if not item.has("sprite_arma") or not ResourceLoader.exists(item["sprite_arma"], "Texture2D"):
			valido = false
			continue
		doll.equipar_arma_unica(load(item["sprite_arma"]), item.get("pivo_arma", Vector2(4, 27)), float(item.get("escala_arma", 1.0)), slot == "duas_maos", item.get("perfil_animacao", ""), id)
		if livro:
			var base: Texture2D = corpo["idle"][0]["sem_bainha"]
			doll.fase_golpe = 0.0
			doll.quadro(base, "side", "atk", 0, false)
			var preparo: Vector2 = doll.camadas["arma"].position
			doll.fase_golpe = 0.5
			doll.quadro(base, "side", "atk", 0, false)
			livro_animado = doll.camadas["arma"].position.x > preparo.x and doll.braco_direito.visible and doll.braco_esquerdo.visible and doll.mao_apoio.visible
			continue
		var arco: Array[float] = []
		for i in 4:
			doll.quadro(corpo["atk"][i]["sem_bainha"], "side", "atk", i, true)
			arco.append(doll.camadas["arma"].rotation_degrees)
		golpes[str(arco)] = true
		doll.quadro(corpo["walk"][1]["sem_bainha"], "side", "walk", 1, true)
		var mao_no_cabo: bool = doll.mao_principal.visible or (doll.mao_porte != null and doll.mao_porte.visible)
		valido = valido and mao_no_cabo and (is_instance_valid(doll.mao_apoio) == (slot == "duas_maos"))
		doll.quadro(corpo["idle"][0]["sem_bainha"], "side", "idle", 0, false)
		valido = valido and not doll.mao_principal.visible
	doll.liberar()
	checa(total == 28 and valido and separados, "28 armas disponíveis com sprite e empunhadura do slot")
	checa(golpes.size() == total - 1, "cada arma de balanço tem arco próprio")
	checa(livro_animado, "grimório avança com o punho no impacto")


func testar_paper_doll() -> void:
	var r = m.rpg.rules
	var p = m.player
	var eq = r.equipamento
	var guardado: Dictionary = eq.equipado.duplicate()
	var mochila: Array = eq.inventario.duplicate()
	var inicial: String = str(r.historico[0])
	m.rpg.guardar_arma()
	eq.trocar("elmo", "", inicial)
	eq.trocar("uma_mao", "", inicial)
	eq.trocar("duas_maos", "", inicial)
	p.doll_sig = ""
	for i in 3:
		await get_tree().process_frame
	checa(p.doll == null, "Paper Doll: sem arte de camada, sprite direto e sem viewport")

	var corpo: Dictionary = m.load_sprites(p.sid)
	var elmo := camada_falsa(corpo, Color(0.8, 0.2, 0.2))
	var cabelo := camada_falsa(corpo, Color(0.9, 0.9, 1.0))
	var arma := camada_falsa(corpo, Color(0.3, 0.6, 1.0))
	m.layer_lib["tatsuya_elmo_kaiho"] = elmo
	m.layer_lib[p.sid + "_cabelo"] = cabelo
	m.layer_lib["tatsuya_alabarda"] = arma
	eq.obter("elmo_kaiho")
	eq.obter("alabarda")
	checa(eq.trocar("elmo", "elmo_kaiho", inicial) == "", "Paper Doll: equipa o elmo")
	for i in 3:
		await get_tree().process_frame
	var doll = p.doll
	checa(doll != null and doll.valido() and doll.vp.get_parent() == p, "Paper Doll: viewport criado no personagem")
	checa(p.spr.texture is ViewportTexture, "Paper Doll: Sprite3D único mostra a composição")
	checa(doll != null and doll.tem_camada("elmo") and doll.tem_camada("cabelo"), "Paper Doll: camadas de elmo e cabelo")
	if doll == null:
		return
	doll.quadro(corpo["frames"]["down"]["idle"][0]["tex"], "down", "idle", 0, false)
	checa(not doll.camadas["cabelo"].visible and doll.camadas["elmo"].visible, "Paper Doll: elmo fechado esconde o cabelo")
	# Com janela (Testar.bat), confere a imagem que o viewport realmente desenhou.
	if DisplayServer.get_name() != "headless":
		m.player.face = 0.0
		for i in 4:
			await RenderingServer.frame_post_draw
		var img: Image = doll.vp.get_texture().get_image()
		var opacos := 0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.5:
					opacos += 1
		var faixa := img.get_width() * maxi(1, img.get_height() / 5)
		var topo := img.get_pixel(img.get_width() / 2, 1)
		checa(topo.r > 0.6 and topo.g < 0.4 and topo.a > 0.5, "Paper Doll: elmo desenhado no viewport")
		checa(opacos > faixa + 200, "Paper Doll: corpo desenhado no viewport junto com o elmo")
		img.save_png(ProjectSettings.globalize_path("res://testes/paper_doll_camadas.png"))
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://testes/paper_doll_jogo.png"))

	checa(eq.trocar("duas_maos", "alabarda", inicial) == "", "Paper Doll: equipa a alabarda")
	for i in 3:
		await get_tree().process_frame
	checa(doll.tem_camada("arma"), "Paper Doll: camada da arma")
	checa(doll.id_arma == "alabarda" and doll.arma_unica != null, "alabarda equipa seu próprio sprite de campo")
	doll.equipar_visual("arma", arma)
	if not doll.tem_camada("arma"):
		return
	doll.quadro(corpo["frames"]["up"]["idle"][0]["tex"], "up", "idle", 0, false)
	var z_costas: int = doll.camadas["arma"].z_index
	doll.quadro(corpo["frames"]["down"]["idle"][0]["tex"], "down", "idle", 0, false)
	var z_frente: int = doll.camadas["arma"].z_index
	doll.quadro(corpo["frames"]["side"]["idle"][0]["tex"], "side", "idle", 0, true)
	var z_lado: int = doll.camadas["arma"].z_index
	checa(z_costas > doll.camadas["peitoral" if doll.tem_camada("peitoral") else "corpo"].z_index and z_costas > 0, "Paper Doll: de costas a arma fica por cima do corpo")
	checa(z_frente < 0, "Paper Doll: de frente a arma fica atrás do corpo")
	checa(z_lado > doll.camadas["elmo"].z_index, "Paper Doll: arma sacada de lado fica na frente")

	# Mesmo quadro em todas as camadas, inclusive animações curtas.
	var sincronia := true
	for dk in ["down", "up", "side"]:
		var dset: Dictionary = corpo["frames"].get(dk, {})
		for an in dset:
			var lista: Array = dset[an]
			for i in lista.size():
				doll.quadro(lista[i]["tex"], dk, an, i, false)
				if doll.camadas["corpo"].texture != lista[i]["tex"]:
					sincronia = false
				if doll.camadas["elmo"].texture != elmo["frames"][dk][an][i]["tex"]:
					sincronia = false
				if doll.camadas["arma"].texture != arma["frames"][dk][an][i]["tex"]:
					sincronia = false
	checa(sincronia, "Paper Doll: corpo e camadas no mesmo quadro")
	doll.quadro(corpo["frames"]["down"]["idle"][0]["tex"], "down", "animacao_que_nao_existe", 3, false)
	checa(doll.camadas["elmo"].texture == elmo["frames"]["down"]["idle"][0]["tex"], "Paper Doll: quadro que falta usa o parado")
	var tam_corpo: Vector2i = Vector2i(corpo["frames"]["down"]["idle"][0]["tex"].get_size())
	checa(doll.vp.size == tam_corpo, "Paper Doll: viewport do tamanho do canvas do corpo")

	# Jogo rodando com o Paper Doll ativo: ataque, habilidade e troca pela arena.
	m.atk_cd = 0.0
	m.rpg.start_attack()
	await espera(0.6)
	m.rpg.alternar_visual("elmo", "elmo_kaiho", "")
	for i in 3:
		await get_tree().process_frame
	doll.quadro(corpo["frames"]["down"]["idle"][0]["tex"], "down", "idle", 0, false)
	checa(not doll.tem_camada("elmo") and doll.camadas["cabelo"].visible, "Paper Doll: tirar o elmo devolve o cabelo")

	# Arma de sprite único (Lâmina do Dragão Azul): pose e camada por direção, bônus de dano.
	eq.obter("lamina_dragao_azul")
	var atk0: int = m.rpg.rules.bonus_ataque()
	checa(eq.trocar("uma_mao", "lamina_dragao_azul", inicial) == "", "equipa a Lâmina do Dragão Azul")
	for i in 3:
		await get_tree().process_frame
	checa(m.rpg.rules.bonus_ataque() == atk0 + 1, "Lâmina do Dragão Azul soma +1 de dano")
	doll = p.doll
	if doll == null:
		checa(false, "Paper Doll ativo com a Lâmina")
		return
	checa(doll.tem_camada("arma") and doll.arma_unica != null and doll.camadas["arma"].texture == doll.arma_unica, "arma de sprite único na camada Arma")
	doll.quadro(corpo["frames"]["up"]["idle"][0]["tex"], "up", "idle", 0, false)
	var z_up: int = doll.camadas["arma"].z_index
	var rot_up: float = doll.camadas["arma"].rotation_degrees
	doll.quadro(corpo["frames"]["down"]["idle"][0]["tex"], "down", "idle", 0, false)
	var z_down: int = doll.camadas["arma"].z_index
	var pos_down: Vector2 = doll.camadas["arma"].position
	doll.quadro(corpo["frames"]["side"]["idle"][0]["tex"], "side", "idle", 0, true)
	checa(z_up > 4 and z_down < 0 and doll.camadas["arma"].z_index > z_up and not is_equal_approx(rot_up, doll.camadas["arma"].rotation_degrees) and pos_down != doll.camadas["arma"].position, "arma única: costas por cima, frente atrás, de lado na mão")
	var sem_bainha: bool = true
	for direcao in ["up", "down", "side"]:
		for quadros in corpo["frames"][direcao].values():
			for quadro in quadros:
				if not quadro.has("sem_bainha"):
					continue
				sem_bainha = sem_bainha and quadro["sem_bainha"].get_size() == quadro["tex"].get_size()
	var costas: Dictionary = corpo["frames"]["up"]["idle"][0]
	var textura: Texture2D = m.frame_texture(p, costas, "up", "idle", 0, false)
	checa(sem_bainha and textura is ViewportTexture and doll.camadas["corpo"].texture == costas["sem_bainha"], "arma única usa o corpo sem a bainha antiga")
	var escudos_visiveis := true
	for id in ["escudo_leve", "escudo_pesado"]:
		var erro: String = eq.equipar(id, inicial)["erro"]
		if not erro.is_empty():
			escudos_visiveis = false
			continue
		m.frame_texture(p, costas, "up", "idle", 0, false)
		var escudo: Sprite2D = doll.camadas["escudo"]
		escudos_visiveis = escudos_visiveis and escudo.visible and escudo.z_index > 0
		var frente: Dictionary = corpo["frames"]["down"]["idle"][0]
		m.frame_texture(p, frente, "down", "idle", 0, false)
		escudos_visiveis = escudos_visiveis and escudo.z_index < 0
		doll.visual_escudo.atualizar(true, 1.0)
		m.frame_texture(p, frente, "down", "parry", 0, false)
		escudos_visiveis = escudos_visiveis and escudo.z_index > 0
		doll.visual_escudo.atualizar(false, 1.0)
		m.frame_texture(p, frente, "down", "walk", 1, false)
		escudos_visiveis = escudos_visiveis and escudo.z_index < 0
	checa(escudos_visiveis, "escudos leve e pesado usam a mesma transição das costas para a guarda")
	var f8: InputEventKey = InputEventKey.new()
	f8.keycode = KEY_F8
	f8.pressed = true
	var alternou: bool = m.rpg.handle_input(f8) and eq.equipado.get("duas_maos", "") == "montante"
	alternou = alternou and m.rpg.handle_input(f8) and eq.equipado.get("uma_mao", "") == "espada_longa"
	alternou = alternou and m.rpg.handle_input(f8) and eq.equipado.get("duas_maos", "") == "shirogane"
	alternou = alternou and m.rpg.handle_input(f8) and eq.equipado.get("uma_mao", "") == "lamina_dragao_azul"
	checa(alternou, "F8 passa por Montante, Espada Básica, Shirogane e Dragão Azul")
	var shirogane: Dictionary = eq.ITENS["shirogane"]
	var arte_original: Texture2D = load(shirogane["sprite_arma"])
	checa(arte_original != null and arte_original.get_size() == Vector2(48, 48), "Shirogane usa a katana de Equipamentos.zip")
	var outra_ficha = eq.get_script().new()
	outra_ficha.personagem = "outro"
	outra_ficha.reset()
	outra_ficha.liberar_tudo()
	checa(not outra_ficha.possui("shirogane") and outra_ficha.possui("lamina_dragao_azul"), "Shirogane é exclusiva de Tatsuya e Dragão Azul é equipamento")
	outra_ficha.personagem = "tatsuya"
	outra_ficha.restore({"equipado": {"uma_mao": "shirogane", "escudo": "escudo_leve"}}, inicial)
	checa(outra_ficha.equipado.get("duas_maos", "") == "shirogane" and outra_ficha.inventario.has("escudo_leve"), "save antigo migra a Shirogane e mantém o escudo na mochila")
	doll.equipar_arma_unica(arte_original, Vector2(11, 38), 0.82, true)
	doll.quadro(costas["sem_bainha"], "up", "idle", 0, false)
	var escondida: bool = not doll.mao_apoio.visible
	doll.quadro(costas["sem_bainha"], "side", "atk", 1, true)
	checa(escondida and doll.mao_apoio.visible and is_equal_approx(doll.camadas["arma"].rotation_degrees, -5.0), "Shirogane tem guarda de duas mãos e arco de golpe próprio")
	var lateral: Dictionary = corpo["frames"]["side"]
	var passos: Array = lateral["walk"]
	doll.quadro(passos[0]["porte_ombro"], "side", "porte_walk", 0, true)
	var angulo_ombro: float = doll.camadas["arma"].rotation_degrees
	var ombro_sem_apoio: bool = not doll.mao_apoio.visible
	var arma_no_ombro: Sprite2D = doll.camadas["arma"]
	checa(arma_no_ombro.position.y >= 45.0 and angulo_ombro > 240.0
		and doll.mao_porte != null and doll.mao_porte.visible and not doll.mao_principal.visible
		and doll.mao_porte.texture != null and doll.mao_porte.texture.get_size() == Vector2(13, 12)
		and not doll.mao_porte.z_as_relative and doll.mao_porte.z_index > arma_no_ombro.z_index,
		"Shirogane inclinada no ombro com a luva original do Tatsuya segurando o cabo")
	doll.quadro(passos[1]["sem_bainha"], "side", "walk", 1, true)
	checa(passos.size() >= 4 and ombro_sem_apoio and doll.mao_apoio.visible and angulo_ombro != doll.camadas["arma"].rotation_degrees, "Shirogane alterna entre transporte no ombro e caminhada em guarda")
	doll.equipar_arma_unica(load(eq.ITENS["montante"]["sprite_arma"]), Vector2(9, 38), 0.94, true, "montante")
	doll.quadro(passos[1]["sem_bainha"], "side", "walk", 1, true)
	checa(doll.perfil_arma == "montante" and is_equal_approx(doll.camadas["arma"].rotation_degrees, -12.0), "Montante tem arte e perfil próprios")
	var guarda_por_tamanho: Array[float] = []
	var guarda_alta_ok: bool = false
	for id_tamanho in ["adaga", "espada_longa", "lanca", "montante"]:
		var it: Dictionary = eq.ITENS[id_tamanho]
		doll.equipar_arma_unica(load(it["sprite_arma"]), it.get("pivo_arma", Vector2(4, 27)), float(it.get("escala_arma", 1.0)), it["slot"] == "duas_maos", it.get("perfil_animacao", ""), id_tamanho)
		doll.quadro(passos[0]["sem_bainha"], "side", "walk", 0, true)
		guarda_por_tamanho.append(doll.camadas["arma"].rotation_degrees)
		if id_tamanho == "lanca":
			guarda_alta_ok = doll.mao_porte != null and doll.mao_porte.visible and not doll.mao_principal.visible and doll.camadas["arma"].position == doll.corpo_ator.punho_guarda_alta(0)
	var guardas_esperadas: Array[float] = [28.0, -8.0, 236.0, -16.0]
	var guardas_ok: bool = guarda_por_tamanho.size() == guardas_esperadas.size()
	for i in guardas_esperadas.size():
		guardas_ok = guardas_ok and absf(guarda_por_tamanho[i] - guardas_esperadas[i]) < 0.01
	if not guardas_ok:
		print("guardas por tamanho: ", guarda_por_tamanho)
	checa(guarda_alta_ok and passos[0].has("guarda_alta") and passos[0].has("porte_ombro"), "lança na guarda alta do Artorias: braço erguido, mão própria no cabo")
	checa(doll.tamanho_arma == "grande" and guardas_ok, "armas pequenas, médias, de haste e grandes têm guardas diferentes")
	var base_postura: Script = preload("res://rpg/posturas/postura_arma.gd")
	var herdam: bool = true
	for tamanho in ["pequena", "media", "haste", "grande"]:
		var inst = preload("res://rpg/ataques_armas.gd").POSTURAS[tamanho].new()
		herdam = herdam and inst.get_script().get_base_script() == base_postura and inst.nome() == tamanho
	var haste = preload("res://rpg/ataques_armas.gd").postura("lanca")
	var corpo_base: Script = preload("res://rpg/corpos/corpo_humanoide.gd")
	var corpo_t = preload("res://rpg/corpos/corpo_tatsuya.gd").new()
	checa(herdam and haste.inclinacao_corpo("walk") > 0.05 and haste.usa_braco_erguido("walk") and haste.estilo_golpe("estocada") == "artorias"
		and corpo_t.get_script().get_base_script() == corpo_base and corpo_t.luva() != null,
		"posturas e corpos herdam das classes base (novos personagens herdam)")
	var anim_lanca = preload("res://rpg/ataques_armas.gd").animacao("lanca")
	var anim_maca = preload("res://rpg/ataques_armas.gd").animacao("maca")
	checa(anim_lanca.estilo.nome == "artorias" and anim_lanca.movimento_corpo(0.5)["avanco"] > anim_maca.movimento_corpo(0.5)["avanco"]
		and anim_maca.movimento_corpo(0.7)["agachamento"] > 0.0 and preload("res://rpg/ataques_armas.gd").animacao("arma_inexistente") == null,
		"estilo de golpe decide o movimento do corpo (lança avança, maça agacha na pancada)")
	var golpes_reg = preload("res://rpg/golpes/golpes.gd")
	var base_golpe: Script = preload("res://rpg/golpes/golpe_habilidade.gd")
	var golpes_ok: bool = golpes_reg.tempos("golpe_devastador") == Vector2(0.27, 0.37) and golpes_reg.tempos("basico") == Vector2.ZERO
	for id_golpe in ["ataque_especial", "golpe_devastador", "investida_implacavel"]:
		golpes_ok = golpes_ok and golpes_reg.para(id_golpe).get_script().get_base_script() == base_golpe
	checa(golpes_ok, "golpes de guerreiro herdam de GolpeHabilidade")
	var devastador = golpes_reg.para("golpe_devastador")
	doll.golpe_ativo = devastador
	doll.fase_golpe = 0.6
	doll.quadro(corpo["frames"]["down"]["idle"][0]["sem_bainha"], "down", "atk", 0, true)
	var frente_ok: bool = doll.camadas["arma"].position == devastador.poses_frente()[2][0] and doll.mao_principal.visible
	doll.quadro(corpo["frames"]["up"]["idle"][0]["sem_bainha"], "up", "atk", 0, true)
	var costas_ok: bool = is_equal_approx(doll.camadas["arma"].rotation_degrees, float(devastador.pose_vertical("up", 0.6, preload("res://rpg/ataques_armas.gd").animacao(doll.id_arma))[1])) and doll.camadas["arma"].z_index < 0
	doll.golpe_ativo = null
	doll.fase_golpe = -1.0
	var especial: Dictionary = r.habs["ataque_especial"]
	checa(int(especial.get("bonus_por_pm", 0)) == 4 and not especial.has("dados") and m.rpg.custo_de(especial) == 1, "Ataque Especial como no livro: +4 por PM, 1 PM no 1º nível")
	var grimorio = preload("res://rpg/magia/grimorio.gd")
	var base_magia: Script = preload("res://rpg/magia/magia.gd")
	var magias_ok: bool = true
	for id_magia in grimorio.MAGIAS:
		magias_ok = magias_ok and grimorio.magia(id_magia).get_script().get_base_script() == base_magia
	var bola = grimorio.magia("bola_de_fogo")
	magias_ok = magias_ok and bola.custo_base() == 3 and bola.custo(4) == 11 and bola.dados_totais(4) == "14d6" and bola.aprimoramentos_possiveis(11, 50.0) == 4
	magias_ok = magias_ok and grimorio.magia("seta_infalivel").custo_base() == 1 and grimorio.magia("raio_arcano").custo_base() == 0
	var caminhos_ok: bool = grimorio.caminho("bruxo").atributo_chave() == "int" and grimorio.caminho("feiticeiro").atributo_chave() == "car" and grimorio.caminho("mago").atributo_chave() == "int"
	checa(magias_ok and caminhos_ok and eq.ITENS.has("varinha_arcana"), "magias de Tormenta20: custo por círculo, aprimoramento (Bola de Fogo 11 PM = 14d6) e caminhos")
	checa(frente_ok and costas_ok, "golpes animados de frente e de costas (arma no punho, atrás do corpo de costas)")
	doll.equipar_arma_unica(load(eq.ITENS["lamina_dragao_azul"]["sprite_arma"]))
	checa(eq.trocar("uma_mao", "", inicial) == "", "desequipa a Lâmina")
	for i in 3:
		await get_tree().process_frame
	checa(m.rpg.rules.bonus_ataque() == atk0 and (p.doll == null or not p.doll.tem_camada("arma")), "desequipar limpa a arma e o bônus")

	# O cabelo separado continua visível mesmo quando o ator tira a última peça.
	eq.trocar("duas_maos", "", inicial)
	m.animate(p, 0.0)
	checa(p.doll != null and p.doll.camadas.cabelo.visible, "cabelo separado visível sem equipamento")
	m.layer_lib.erase(p.sid + "_cabelo")
	p.doll_sig = ""
	for i in 3:
		await get_tree().process_frame
	checa(p.doll == null and not is_instance_valid(doll.vp), "Paper Doll: desmonta quando não há camada")
	checa(not (p.spr.texture is ViewportTexture), "Paper Doll: volta ao sprite direto")

	m.layer_lib.clear()
	eq.equipado = guardado
	eq.inventario = mochila
	p.doll_sig = ""
	await get_tree().process_frame


func testar_tiras_do_tatsuya() -> void:
	var jogador: Actor = m.player
	var equipamento = m.rpg.rules.equipamento
	var anterior: Dictionary = equipamento.equipado.duplicate()
	var mochila: Array = equipamento.inventario.duplicate()
	var face_anterior := jogador.face
	var frames: Dictionary = jogador.lib["frames"]
	equipamento.equipado.clear()
	jogador.mv = 1.0
	m.set_act(jogador, "", 0.0)
	for vista in [["down", "walk", 0.0], ["side", "walk", PI / 2], ["side", "walk_left", -PI / 2]]:
		var direcao: Dictionary = frames[vista[0]]
		var passos: Array = direcao.get(vista[1], direcao.get("walk", []))
		var correto := not passos.is_empty()
		jogador.face = m.yaw + float(vista[2])
		for i in passos.size():
			jogador.walk = (float(i) + 0.1) / 1.6
			m.animate(jogador, 0.0)
			correto = correto and jogador.spr.texture == passos[i]["tex"] and jogador.spr.flip_h == (vista[2] < 0)
		checa(correto, "Tatsuya exibe a sequência de caminhada carregada: %s/%s" % [vista[0], vista[1]])

	jogador.mv = 0.0
	jogador.face = m.yaw
	equipamento.equipar("espada_curta", "guerreiro")
	m.rpg.weapon_drawn = true
	m.rpg.attack = {"id": "basico", "rec": 0.25}
	m.set_act(jogador, "atk", 0.5)
	var golpe: Array = frames["down"].get("golpeespada", [])
	# Pontos medidos na luva que sobe atrás da cabeça e volta à altura do quadril.
	var punhos_frente := [Vector2(47, 86), Vector2(79, 56), Vector2(42, 53), Vector2(44, 88), Vector2(42, 91)]
	var punhos_lado := [Vector2(81, 86), Vector2(48, 55), Vector2(86, 51), Vector2(85, 86), Vector2(88, 90)]
	for vista in [["down", 0.0], ["side", PI / 2], ["side", -PI / 2]]:
		var dir: String = vista[0]
		var oeste: bool = vista[1] < 0
		var quadros: Array = golpe if dir == "down" else frames.side.atk
		checa(quadros.size() == 5, "cinco poses do golpe " + dir)
		jogador.face = m.yaw + float(vista[1])
		for i in mini(5, quadros.size()):
			jogador.act_t = 0.5 - (float(i) + 0.5) * 0.1
			m.animate(jogador, 0.0)
			var doll: RpgPaperDoll = jogador.doll
			var arma: Sprite2D = doll.camadas.arma
			var punho: Vector2 = punhos_frente[i] if dir == "down" else punhos_lado[i]
			if oeste:
				punho.x = 128.0 - punho.x
			checa(jogador.spr.texture == doll.textura() and doll.camadas.corpo.texture == quadros[i].tex
				and doll.camadas.corpo.flip_h == oeste and not jogador.spr.flip_h
				and arma.visible and arma.global_position.is_equal_approx(punho)
				and (arma.z_index < doll.camadas.corpo.z_index) == (i == 1),
				"cabo na luva do arco %s, quadro %d" % [vista, i + 1])
	jogador.face = m.yaw + PI
	m.animate(jogador, 0.0)
	checa(jogador.spr.texture is ViewportTexture, "golpe de costas usa o Paper Doll")
	jogador.face = m.yaw
	m.rpg.attack["id"] = "ataque_especial"
	m.animate(jogador, 0.0)
	checa(jogador.spr.texture is ViewportTexture, "habilidade frontal conserva sua própria animação")
	m.rpg.attack["id"] = "basico"
	equipamento.equipar("escudo_leve", "guerreiro")
	m.animate(jogador, 0.0)
	checa(jogador.spr.texture is ViewportTexture, "golpe com escudo conserva o equipamento visível")
	equipamento.equipar("montante", "guerreiro")
	m.animate(jogador, 0.0)
	checa(jogador.spr.texture is ViewportTexture and jogador.doll.empunhadura_dupla, "montante conserva o golpe de duas mãos")
	equipamento.obter("shirogane")
	equipamento.equipar("shirogane", "guerreiro")
	jogador.face = m.yaw - PI / 2
	jogador.act_t = 0.05
	m.animate(jogador, 0.0)
	var katana: Sprite2D = jogador.doll.camadas.arma
	checa(jogador.doll.id_arma == "shirogane" and katana.global_position.is_equal_approx(Vector2(40, 90)),
		"Shirogane termina o arco lateral no punho direito")
	m.set_act(jogador, "", 0.0)
	m.animate(jogador, 0.0)
	checa(jogador.spr.flip_h and katana.global_position.is_equal_approx(Vector2(71, 88)), "porte oeste mantém o cabo na mão distante")
	jogador.mv = 1.0
	jogador.walk = 2.1 / 1.6
	m.animate(jogador, 0.0)
	checa(jogador.spr.flip_h and katana.global_position.is_equal_approx(Vector2(79, 88)), "passada oeste acompanha a mão direita")
	jogador.mv = 0.0
	equipamento.equipado = anterior
	equipamento.inventario = mochila
	m.rpg.attack.clear()
	m.rpg.guardar_arma()
	m.set_act(jogador, "", 0.0)
	jogador.face = face_anterior
	jogador.walk = 0.0


func testar_animacao_direcional() -> void:
	var ctrl = m.rpg
	var jogador = m.player
	var eq = ctrl.rules.equipamento
	var itens: Dictionary = eq.equipado.duplicate()
	var mochila: Array = eq.inventario.duplicate()
	var face: float = jogador.face
	eq.equipar("espada_curta", "guerreiro")
	var poses: Dictionary = m.load_sprites(jogador.sid)["frames"]
	var ambos_os_lados_ok := true
	var golpes_ok := true
	for vista in [["down", 0.0], ["up", PI], ["side", PI * 0.5], ["side", -PI * 0.5]]:
		var dir: String = vista[0]
		jogador.face = m.yaw + float(vista[1])
		ctrl.guardar_arma()
		m.set_act(jogador, "weapon_draw", 0.44)
		ctrl.scene_draw_until = m.clock + 0.4
		m.animate(jogador, 0.0)
		var boneco = jogador.doll
		var na_bainha: Vector2 = boneco.camadas["arma"].position
		ctrl.scene_draw_until = m.clock + 0.14
		m.animate(jogador, 0.0)
		var no_saque: Vector2 = boneco.camadas["arma"].position
		ctrl.scene_draw_until = -1.0
		ctrl.weapon_drawn = true
		m.set_act(jogador, "idle", 0.0)
		m.animate(jogador, 0.0)
		var armado: Vector2 = boneco.camadas["arma"].position
		var base: Texture2D = poses[dir]["idle"][0]["sem_bainha"]
		var usa_atlas: bool = boneco.PosesTatsuya.disponivel(dir)
		var corpo_armado: Texture2D = boneco.camadas["corpo"].texture
		ambos_os_lados_ok = ambos_os_lados_ok and corpo_armado != base and boneco.braco_direito.visible
		ambos_os_lados_ok = ambos_os_lados_ok and na_bainha != no_saque and no_saque != armado
		ambos_os_lados_ok = ambos_os_lados_ok and boneco.mao_principal.visible and boneco.mao_apoio == null
		ambos_os_lados_ok = ambos_os_lados_ok and (boneco.pose_pixellab == "saque" if usa_atlas else boneco.braco_direito.visible)
		ambos_os_lados_ok = ambos_os_lados_ok and not jogador.spr.flip_h and boneco.usa_vista_combate
		for acao in ["atk", "ataque_especial", "golpe_devastador", "investida_implacavel"]:
			var duracao: Vector2 = m.rpg.Golpes.tempos(acao)
			if duracao == Vector2.ZERO:
				duracao = Vector2(0.12, 0.24)
			m.set_act(jogador, acao, duracao.x + duracao.y)
			jogador.act_t = jogador.act_len - duracao.x * 0.25
			m.animate(jogador, 0.0)
			var preparo: Vector2 = boneco.camadas["arma"].position
			var angulo: float = boneco.camadas["arma"].rotation
			jogador.act_t = duracao.y * 0.35
			m.animate(jogador, 0.0)
			var corpo_golpe: Texture2D = boneco.camadas["corpo"].texture
			golpes_ok = golpes_ok and corpo_golpe != base and boneco.braco_direito.visible
			golpes_ok = golpes_ok and (preparo != boneco.camadas["arma"].position or not is_equal_approx(angulo, boneco.camadas["arma"].rotation))
	checa(ambos_os_lados_ok, "saque e arma na mão direita nas quatro direções")
	checa(golpes_ok, "golpe básico e golpes de classe avançam sem trocar de direção")
	eq.equipar("escudo_leve", "guerreiro")
	m.set_act(jogador, "idle", 0.0)
	var guarda_animada := true
	for vista in [0.0, PI, PI * 0.5, -PI * 0.5]:
		jogador.face = m.yaw + vista
		ctrl.block = false
		m.animate(jogador, 1.0)
		var boneco = jogador.doll
		var nas_costas: Vector2 = boneco.camadas["escudo"].position
		ctrl.block = true
		m.animate(jogador, 0.15)
		var no_caminho: Vector2 = boneco.camadas["escudo"].position
		m.animate(jogador, 0.15)
		guarda_animada = guarda_animada and nas_costas != no_caminho and no_caminho != boneco.camadas["escudo"].position
		var braco_esquerdo_ativo: bool = boneco.pose_pixellab == "escudo" or boneco.braco_esquerdo.visible
		guarda_animada = guarda_animada and braco_esquerdo_ativo and boneco.mao_principal.visible and boneco.mao_apoio == null
	checa(guarda_animada, "escudo percorre o arco com o braço esquerdo nas quatro direções")
	ctrl.cancel_guard()
	eq.equipar("varinha_arcana", "guerreiro")
	ctrl.guardar_arma()
	m.set_act(jogador, "idle", 0.0)
	m.animate(jogador, 0.0)
	var no_cinto: Vector2 = jogador.doll.varinha.position
	m.set_act(jogador, "cast", 0.5)
	m.animate(jogador, 0.2)
	checa(jogador.doll.varinha.visible and jogador.doll.varinha.position != no_cinto and (jogador.doll.pose_pixellab == "varinha" or jogador.doll.braco_esquerdo.visible), "varinha sai do cinto e vai à mão esquerda ao conjurar")
	var duas_maos_ok := true
	# A passada antiga usa frente ou costas para as entradas a 45 graus.
	var vistas_esperadas := ["down", "down", "right", "up", "up", "up", "left", "down"]
	for id in ["shirogane", "montante", "pique", "alabarda", "bordao", "cajado_arcano", "tacape", "machado_guerra", "gadanho", "alfange", "grimorio_arcano"]:
		eq.equipar(id, "guerreiro")
		ctrl.weapon_drawn = true
		var corpos := {}
		for octante in 8:
			jogador.face = m.yaw + octante * PI / 4.0
			m.set_act(jogador, "atk", 0.48)
			for restante in [0.42, 0.24, 0.16, 0.05]:
				jogador.act_t = restante
				m.animate(jogador, 0.0)
				var boneco = jogador.doll
				var arma_sprite: Sprite2D = boneco.camadas["arma"]
				duas_maos_ok = duas_maos_ok and boneco.usa_vista_combate and boneco.vista_combate == vistas_esperadas[octante]
				corpos[boneco.camadas["corpo"].texture.get_instance_id()] = true
				var alvo_direito: Vector2 = arma_sprite.transform * boneco.mao_principal.position
				var alvo_esquerdo: Vector2 = arma_sprite.transform * boneco.mao_apoio.position
				duas_maos_ok = duas_maos_ok and boneco.mao_principal.visible and boneco.mao_apoio.visible
				duas_maos_ok = duas_maos_ok and boneco.braco_direito.visible and boneco.braco_esquerdo.visible
				duas_maos_ok = duas_maos_ok and boneco.braco_direito.get_child(2).position == alvo_direito.round()
				duas_maos_ok = duas_maos_ok and boneco.braco_esquerdo.get_child(2).position == alvo_esquerdo.round()
		duas_maos_ok = duas_maos_ok and corpos.size() == 8
	checa(duas_maos_ok, "as duas mãos acompanham o golpe nas quatro vistas, inclusive com entrada diagonal")
	eq.equipar("shirogane", "guerreiro")
	ctrl.weapon_drawn = true
	ctrl.attack = {"id": "basico", "arma": true, "rec": 0.24}
	var rastro_presente := true
	for octante in 8:
		jogador.face = m.yaw + octante * PI / 4.0
		var face_anterior: float = jogador.face
		m.move_actor(jogador, Vector2(1, 0), 0.0, 0.1)
		rastro_presente = rastro_presente and is_equal_approx(face_anterior, jogador.face)
		m.set_act(jogador, "atk", 0.48)
		jogador.act_t = 0.24
		m.animate(jogador, 0.0)
		var boneco = jogador.doll
		var arma_sprite: Sprite2D = boneco.camadas["arma"]
		var rastro: Polygon2D = boneco.rastro_lamina
		var de_costas := octante in [3, 4, 5]
		var camada_esperada: int = boneco.Z_ARMA_ATRAS - 1 if de_costas else boneco.Z_ARMA_NA_MAO
		rastro_presente = rastro_presente and boneco.golpe_norte == (octante == 4)
		rastro_presente = rastro_presente and rastro != null and rastro.visible and arma_sprite.z_index == camada_esperada
		if rastro != null:
			rastro_presente = rastro_presente and rastro.z_index == camada_esperada - 1
			rastro_presente = rastro_presente and rastro.polygon[-1].is_equal_approx(arma_sprite.transform * boneco.ponta_lamina)
	var espelho_ok := true
	for id in ["espada_curta", "shirogane", "pique", "machado_guerra"]:
		eq.equipar(id, "guerreiro")
		# O golpe básico da espada curta sem escudo é a tira autoral. Com
		# escudo, as duas vistas usam o Paper Doll e seus punhos são comparáveis.
		if id == "espada_curta":
			eq.equipar("escudo_leve", "guerreiro")
		for par in [[0, 4], [1, 3], [7, 5]]:
			for restante in [0.47, 0.38, 0.24, 0.12, 0.02]:
				var amostras := []
				for octante in par:
					jogador.face = m.yaw + float(octante) * PI / 4.0
					m.set_act(jogador, "atk", 0.48)
					jogador.act_t = restante
					m.animate(jogador, 0.0)
					var boneco = jogador.doll
					var arma: Sprite2D = boneco.camadas["arma"]
					var costas: bool = octante == par[1]
					var guarda: Array = boneco._guarda_direcional("up" if costas else "down", false)
					var punho := arma.position
					if boneco.empunhadura_dupla:
						punho = arma.transform * (boneco.mao_apoio.position * 0.5)
						var apoio: Vector2 = arma.transform * boneco.mao_apoio.position
						espelho_ok = espelho_ok and boneco.braco_esquerdo.get_child(2).position == apoio.round()
					var camada_corpo: int = boneco.camadas["corpo"].z_index
					if costas:
						espelho_ok = espelho_ok and arma.z_index < camada_corpo and boneco.mao_principal.z_index < camada_corpo
						espelho_ok = espelho_ok and boneco.camadas["corpo"].texture == boneco.Vistas.quadro("up", boneco.base_pesada)
					if octante == 4:
						for braco in [boneco.braco_direito, boneco.braco_esquerdo]:
							var antebraco: Vector2 = braco.get_child(1).position
							var mao: Vector2 = braco.get_child(2).position
							var cotovelo := antebraco * 2.0 - mao
							espelho_ok = espelho_ok and braco.z_index < camada_corpo and absf(cotovelo.x - 59.0) < 8.0
					amostras.append([punho - guarda[0], arma.rotation_degrees - float(guarda[1]), boneco.fase_golpe])
				var frente: Vector2 = amostras[0][0]
				var costas: Vector2 = amostras[1][0]
				espelho_ok = espelho_ok and costas.distance_to(Vector2(frente.x, -frente.y)) < 0.001
				espelho_ok = espelho_ok and absf(wrapf(amostras[0][1] + amostras[1][1], -180.0, 180.0)) < 0.001
				espelho_ok = espelho_ok and is_equal_approx(amostras[0][2], amostras[1][2])
	checa(espelho_ok, "golpes para cima espelham a trilha inferior e os braços se recolhem no norte")
	eq.equipar("shirogane", "guerreiro")
	ctrl.attack.clear()
	jogador.swing = 0.0
	m.set_act(jogador, "idle", 0.0)
	m.animate(jogador, 0.0)
	checa(rastro_presente and not jogador.doll.rastro_lamina.visible, "rastro toca a ponta nas quatro vistas e some ao sair da pose de ataque")
	var guarda_frontal_ok := true
	var movimento_anterior: float = jogador.mv
	var passo_anterior: float = jogador.walk
	jogador.mv = 1.0
	var centros: Array[Vector2] = []
	for direcao in [0.0, PI]:
		jogador.face = m.yaw + direcao
		for passo in [0.0, 0.85]:
			jogador.walk = passo
			m.animate(jogador, 0.0)
			var boneco = jogador.doll
			var arma: Sprite2D = boneco.camadas["arma"]
			var centro := arma.position.lerp(arma.transform * boneco.mao_apoio.position, 0.5)
			centros.append(centro)
			guarda_frontal_ok = guarda_frontal_ok and boneco.mao_principal.visible and boneco.mao_apoio.visible
			if direcao == 0.0:
				guarda_frontal_ok = guarda_frontal_ok and arma.z_index > boneco.camadas["corpo"].z_index
				guarda_frontal_ok = guarda_frontal_ok and boneco.braco_direito.z_index > 0 and boneco.braco_esquerdo.z_index > 0
			else:
				guarda_frontal_ok = guarda_frontal_ok and arma.z_index < 0 and boneco.mao_principal.z_index < 0 and boneco.mao_apoio.z_index < 0
	guarda_frontal_ok = guarda_frontal_ok and centros[0].distance_to(centros[1]) > 1.0
	for i in 2:
		guarda_frontal_ok = guarda_frontal_ok and centros[i].is_equal_approx(Vector2(118.0 - centros[i + 2].x, centros[i + 2].y))
	checa(guarda_frontal_ok, "guarda de duas mãos visível de frente e passada espelhada de costas")
	jogador.mv = movimento_anterior
	jogador.walk = passo_anterior
	ctrl.cancel_guard()
	ctrl.guardar_arma()
	eq.equipado = itens
	eq.inventario = mochila
	jogador.face = face
	m.set_act(jogador, "idle", 0.0)


## Confere a arte e a arma que chegam ao Sprite3D pela animação normal do jogo.
func testar_animacao_nativa() -> void:
	var p: Actor = m.player
	var ctrl = m.rpg
	var eq: RpgEquipamento = ctrl.rules.equipamento
	var anterior := eq.serialize()
	var face := p.face
	var poses: Dictionary = p.lib["frames"]
	var apertar := InputEventMouseButton.new()
	apertar.button_index = MOUSE_BUTTON_RIGHT
	apertar.pressed = true
	for id in eq.ITENS:
		if eq.ITENS[id]["slot"] not in ["uma_mao", "duas_maos"]:
			continue
		checa(eq.trocar(eq.ITENS[id]["slot"], id, "guerreiro").is_empty(), "equipa " + id)
		ctrl.cancel_guard()
		ctrl.attack.clear()
		ctrl.parry_retry_at = -1.0
		ctrl.handle_input(apertar)
		if id == "grimorio_arcano":
			checa(ctrl.parry_until < 0, "grimório não abre parry")
			continue
		checa(ctrl.parry_until > m.clock, "comando de parry com " + id)
		p.face = m.yaw
		for i in poses.down.parry.size():
			var q: Dictionary = poses.down.parry[i]
			m.set_act(p, "parry", 0.5)
			p.act_t = 0.5 * (1.0 - (i + 0.1) / poses.down.parry.size())
			m.animate(p, 0.0)
			var arma: Sprite2D = p.doll.camadas.arma
			checa(p.doll.camadas.corpo.texture == q.tex and q.tex.get_size() == Vector2(128, 128)
				and arma.visible and arma.global_position.is_equal_approx(q.punho_aparar)
				and p.doll.rosto_guarda.z_index > arma.z_index and p.doll.luva_aparar.visible,
				"%s acompanha a luva do parry %d" % [id, i + 1])
	eq.equipar("shirogane", "guerreiro")
	ctrl.weapon_drawn = true
	for vista in [["down", 0.0], ["side", PI / 2], ["up", PI], ["side", -PI / 2]]:
		p.face = m.yaw + float(vista[1])
		m.set_act(p, "hit", 0.5)
		m.animate(p, 0.0)
		var ds: Dictionary = poses[vista[0]]
		var q: Dictionary = ds.get("hit", ds.idle)[0]
		checa(p.doll.camadas.corpo.texture == q.tex, "pose ou idle da direção " + str(vista))
		m.set_act(p, "atk", 0.5)
		p.act_t = 0.25
		m.animate(p, 0.0)
		var d: RpgPaperDoll = p.doll
		checa(d.rastro_lamina != null and d.rastro_lamina.visible and
			d.rastro_lamina.polygon[-1].is_equal_approx(d.camadas.arma.transform * d.ponta_lamina),
			"rastro termina na lâmina " + str(vista))
		m.set_act(p, "", 0)
		m.animate(p, 0.0)
		checa(d.rastro_lamina != null and not d.rastro_lamina.visible and d.camadas.corpo.texture == ds.idle[0].tex,
			"idle limpo " + str(vista))
	p.face = face
	ctrl.cancel_guard()
	ctrl.guardar_arma()
	eq.inventario = anterior.inventario
	eq.equipado = anterior.equipado
	m.set_act(p, "", 0)


func testar_inventarios_npc() -> void:
	var params := {"sprite":"fig_aiko", "npc_id":"teste_a", "inventario":["espada_curta", "escudo_leve"]}
	var a: Actor = m.spawn(params, Vector3.ZERO)
	var outro := params.duplicate(true)
	outro["npc_id"] = "teste_b"
	var b: Actor = m.spawn(outro, Vector3.ZERO)
	var eq_jogador: RpgEquipamento = m.rpg.rules.equipamento
	var jogador_antes := eq_jogador.serialize()
	checa(a.trocar_equipamento("uma_mao", "espada_curta").is_empty()
		and a.trocar_equipamento("escudo", "escudo_leve").is_empty(), "NPC equipa arma e escudo")
	checa(b.equipamento_npc.equipado.is_empty() and jogador_antes == eq_jogador.serialize(), "inventários independentes com o mesmo sprite")
	m.animate(a, 0.0)
	checa(a.doll != null and a.doll.id_arma == "espada_curta" and a.doll.visual_escudo != null, "composição usa os itens do próprio NPC")
	# Simula uma nova arte entregue para esse mesmo NPC, com um punho próprio.
	var corpo: Texture2D = m.player.lib.frames.down.idle[0].tex
	var ponto := Vector2(37, 84)
	var quadros := {"down": {"idle": [{"tex": corpo, "foot": 52.0, "acao_arte": "idle",
		"encaixes": {"mao": ponto, "porte": Vector2(60, 70), "queixo": 60}}]}}
	var sid_teste := "npc_teste_128"
	m.sprite_lib[sid_teste] = {"frames": quadros, "ph": 100.0}
	m.restyle(a, {"sprite": sid_teste})
	a.face = m.yaw
	m.show_weapon(a, true)
	m.set_act(a, "parry", 0.3)
	m.animate(a, 0.0)
	var arma: Sprite2D = a.doll.camadas.arma
	checa(arma.visible and arma.global_position.is_equal_approx(ponto) and a.doll.camadas.corpo.texture == corpo,
		"NPC sem classe de corpo usa o seu punho e idle 128 no parry")
	m.show_weapon(a, false)
	m.set_act(a, "", 0.0)
	m.animate(a, 0.0)
	checa(arma.visible and arma.global_position.is_equal_approx(Vector2(60, 70)), "NPC usa o seu ponto de transporte")
	m.sprite_lib.erase(sid_teste)
	var dados: Dictionary = m.salvar_inventarios_npc()
	m.inventarios_npc.erase("teste_a")
	m.dados_npc_salvos["teste_a"] = dados["teste_a"]
	var volta: Actor = m.spawn(params, Vector3.ZERO)
	checa(volta.equipamento_npc.serialize() == a.equipamento_npc.serialize()
		and not volta.equipamento_npc.possui("shirogane"), "NPC recupera exatamente a sua mochila e seus slots")
	for ator in [a, b, volta]:
		m.actors.erase(ator)
		ator.queue_free()
	for id in ["teste_a", "teste_b"]:
		m.inventarios_npc.erase(id)
		m.dados_npc_salvos.erase(id)


func run(main: GameRuntime) -> void:
	m = main
	OS.add_logger(erros)
	push_error("Teste do contador de erros (esperado)")
	checa(erros.lista.size() == 1, "contador de erros ativo")
	erros.lista.clear()
	Engine.time_scale = 4.0
	await get_tree().process_frame
	var r = m.rpg.rules

	# ---------- regras da ficha ----------
	checa(r.db["classes"].size() == 14, "14 classes do livro")
	checa(r.habs.size() >= 40, "habilidades carregadas")
	checa(is_equal_approx(r.pv_max(), 23.0), "PV nível 1 (Guerreiro 20 + CON 3)")
	checa(is_equal_approx(r.pm_max(), 3.0), "PM nível 1 (Guerreiro 3)")
	checa("ataque_especial" in r.hotbar, "atalho inicial")
	checa(Rules.xp_para(20) == 190000, "tabela de XP do T20")
	r.add_xp(1000)
	checa(r.niveis_pendentes == 1, "nível pendente com 1000 XP")
	checa(r.subir_nivel("arcanista"), "subir nível em Arcanista")
	checa(is_equal_approx(r.pv_max(), 28.0), "PV +2 +CON ao subir em Arcanista")
	checa(is_equal_approx(r.pm_max(), 9.0), "PM 3 + 6")
	checa(r.aprendida("seta_infalivel") and r.aprendida("raio_arcano"), "Seta Infalível e Raio Arcano liberados")
	checa(not r.subir_nivel("arcanista"), "sem nível pendente não sobe")

	# Cada classe sobe até o 5º nível de classe e libera as habilidades da tabela.
	var classes_ok := true
	for c in r.db["classes"]:
		var f = Rules.new()
		f.add_xp(Rules.xp_para(6))
		for i in 5:
			f.subir_nivel(c["id"])
		if f.pv_max() <= 0.0 or f.pm_max() <= 0.0:
			classes_ok = false
		for h in c["habs"]:
			if int(h["nivel"]) <= 5 and not f.aprendida(h["id"]):
				classes_ok = false
	checa(classes_ok, "todas as classes sobem e liberam habilidades")
	var dados_ok := true
	for id in r.habs:
		var h: Dictionary = r.habs[id]
		for campo in ["nome", "tipo", "custo", "recarga", "nivel"]:
			if not h.has(campo):
				dados_ok = false
		if h.get("tipo", "") in TIPOS_DE_DANO and not h.has("dados") and not h.get("arma", false):
			dados_ok = false
	checa(dados_ok, "dados das habilidades completos")

	# Atributo extra a cada 4 níveis.
	var g = Rules.new()
	kit(g)
	g.add_xp(Rules.xp_para(4))
	for i in 3:
		g.subir_nivel("guerreiro")
	checa(g.pontos_attr == 1, "ponto de atributo no 4º nível")
	var pv_antes: float = g.pv_max()
	checa(g.aumentar_attr("con") and g.pv_max() > pv_antes, "CON aumenta os PV")

	# ---------- salvamento ----------
	g.equipamento.trocar("uma_mao", "espada_longa", "guerreiro")
	g.hotbar = ["golpe_devastador", "", "ataque_especial", ""]
	var copia = Rules.new()
	copia.restore(g.serialize())
	checa(copia.nivel == g.nivel and copia.niveis_classe == g.niveis_classe and copia.attrs == g.attrs, "salvamento: nível, classes e atributos")
	checa(copia.hotbar == g.hotbar, "salvamento: atalhos")
	checa(copia.arma()["estilo"] == "espada_longa", "salvamento: equipamento")
	var vazio = Rules.new()
	vazio.restore({})
	checa(vazio.nivel == 1 and vazio.hotbar.has("ataque_especial"), "salvamento vazio volta ao início")

	# ---------- equipamento ----------
	var eq = Rules.new()
	kit(eq)
	checa(eq.equipamento.trocar("duas_maos", "montante", "guerreiro") == "" and eq.arma()["estilo"] == "montante", "Guerreiro empunha montante")
	checa(not eq.equipamento.equipado.has("uma_mao"), "arma de duas mãos libera a outra mão")
	checa(eq.equipamento.trocar("peitoral", "brunea", "arcanista") != "", "Arcanista sem proficiência em armadura pesada")
	checa(eq.equipamento.trocar("pes", "inexistente", "guerreiro") != "", "item inválido recusado")
	var novo = Rules.new()
	checa(novo.equipamento.inventario.is_empty() and novo.equipamento.equipado.get("duas_maos", "") == "shirogane" and novo.equipamento.equipado.get("peitoral", "") == "uniforme", "história começa só com Shirogane e Uniforme")
	checa(m.rpg.coletar("escudo_leve") and m.rpg.rules.equipamento.possui("escudo_leve") and not m.rpg.coletar("escudo_leve"), "coletar item no cenário (uma vez só)")
	await testar_gerenciador_de_equipamento()
	testar_itens_do_livro()
	testar_foco_arcano()

	# ---------- arena: golpe básico e habilidades ----------
	m.rpg.start_arena()
	await get_tree().process_frame
	testar_tiras_do_tatsuya()
	if m.player.lib["frames"]["down"]["idle"][0]["tex"].get_size() == Vector2(128, 128):
		testar_animacao_nativa()
	else:
		testar_animacao_direcional()
	testar_inventarios_npc()
	m.rpg.next_wave()
	await get_tree().process_frame
	checa(m.enemies.size() == 3, "encontro com 3 pragas")
	var bag_arena = m.rpg.rules.equipamento
	var todos := true
	for id in Rules.Equipment.ITENS:
		if not bag_arena.possui(id):
			todos = false
	checa(bag_arena.livre and todos, "arena: todos os itens liberados")
	checa(not bag_arena.bloqueia(Rules.Equipment.ITENS["montante"], "arcanista") and bag_arena.espaco_livre() > 100, "arena: sem limite de proficiência nem de mochila")
	checa(not m.rpg.rules.sobrecarregado(), "arena: carga conta só o que está vestido")
	r = m.rpg.rules
	var e = m.enemies[0]
	var hp0: float = e.hp
	m.rpg.ferir(e, {})
	checa(e.hp < hp0, "golpe básico causa dano")

	posicionar()
	var antes := soma_pv()
	m.atk_cd = 0.0
	checa(m.rpg.start_attack(), "ataque básico começa")
	await espera(0.8)
	checa(soma_pv() < antes, "ataque básico acerta pela entrada normal")

	var arma_anterior: String = bag_arena.equipado["duas_maos"]
	checa(bag_arena.equipar("grimorio_arcano", "guerreiro")["erro"] == "", "arena equipa o grimório")
	m.rpg.guardar_arma()
	posicionar()
	antes = soma_pv()
	m.atk_cd = 0.0
	checa(m.rpg.start_attack() and not m.rpg.attack["arma"], "grimório golpeia sem sacar espada")
	await espera(0.8)
	checa(soma_pv() < antes and r.arma()["dados"] == Rules.Equipment.DESARMADO["dados"], "ataque básico do grimório causa dano de soco")
	bag_arena.equipar(arma_anterior, "guerreiro")

	var com_falha := []
	var ids: Array = r.habs.keys()
	ids.sort()
	for id in ids:
		var h: Dictionary = r.habs[id]
		posicionar()
		m.hp = 1.0
		r.hp = 1.0
		r.buffs.clear()
		r.mana = 999.0
		antes = soma_pv()
		m.rpg.executar(id)
		await espera(0.7)
		var tipo: String = h["tipo"]
		var funcionou := true
		if tipo in TIPOS_DE_DANO:
			funcionou = soma_pv() < antes
		elif tipo == "buff":
			funcionou = r.buffs.has(id)
		elif tipo == "cura":
			funcionou = m.hp > 1.0
		elif tipo == "marca":
			funcionou = false
			for x in vivos():
				if x.params["st"].has("marcado"):
					funcionou = true
		if not funcionou:
			com_falha.append(id)
	checa(com_falha.is_empty(), "todas as habilidades funcionam %s" % str(com_falha))
	r.buffs.clear()
	r.escudo = 0.0
	m.hp = r.pv_max()

	# Usar pelo atalho: gasta PM, entra em recarga e acerta.
	posicionar()
	r.cooldowns.clear()
	r.mana = r.pm_max()
	var pm_antes: float = r.mana
	antes = soma_pv()
	m.rpg.attack.clear()
	m.rpg.usar("ataque_especial")
	await espera(1.0)
	checa(r.mana < pm_antes + 0.5 and r.cooldowns.has("ataque_especial"), "atalho gasta PM e entra em recarga")
	checa(soma_pv() < antes, "atalho acerta o alvo")
	r.mana = 0.0
	r.cooldowns.clear()
	m.rpg.attack.clear()
	m.rpg.usar("ataque_especial")
	checa(m.rpg.attack.is_empty(), "sem PM a habilidade não sai")

	# ---------- aparar e bloquear ----------
	posicionar()
	var fonte = vivos()[0]
	fonte.params["st"].clear()
	m.rpg.parry_until = m.clock + 0.3
	checa(m.rpg.receive(10.0, fonte) == 0.0, "aparar anula o dano")
	checa(fonte.params["st"].has("atordoado"), "aparar atordoa o atacante")
	m.rpg.cancelar_contra_ataque()
	m.rpg.cancel_guard()
	m.rpg.attack.clear()
	var itens_antes: Dictionary = bag_arena.equipado.duplicate()
	var mochila_antes: Array = bag_arena.inventario.duplicate()
	var apertar := InputEventMouseButton.new()
	apertar.button_index = MOUSE_BUTTON_RIGHT
	apertar.pressed = true
	m.rpg.parry_retry_at = -1.0
	m.rpg.handle_input(apertar)
	checa(not m.rpg.block and m.rpg.parry_until > m.clock, "sem escudo, botão de defesa só apara com a arma")
	m.rpg.cancel_guard()
	bag_arena.equipar("espada_curta", "guerreiro")
	bag_arena.equipar("varinha_arcana", "guerreiro")
	m.rpg.handle_input(apertar)
	checa(not m.rpg.block, "varinha na mão esquerda não habilita bloqueio")
	m.rpg.cancel_guard()
	var frente_guarda: Vector2 = m.rpg.frente()
	var pos_frontal: Vector3 = m.player.position + Vector3(frente_guarda.x, 0.0, frente_guarda.y)
	for escudo_id in ["escudo_leve", "escudo_pesado"]:
		bag_arena.equipar(escudo_id, "guerreiro")
		fonte.position = pos_frontal
		var aberto: float = m.rpg.receive(20.0, fonte)
		m.rpg.parry_retry_at = -1.0
		m.rpg.handle_input(apertar)
		checa(m.rpg.parry_until > m.clock and m.rpg.receive(20.0, fonte) == 0.0, escudo_id + " apara ao apertar")
		var bloqueado: float = m.rpg.receive(20.0, fonte)
		checa(m.rpg.block and m.rpg.parry_until < 0.0 and bloqueado < aberto and m.rpg.recuo_escudo() > 0.0,
			"%s reduz dano frontal com o botão de defesa e anima o recuo" % escudo_id)
		fonte.position = m.player.position - Vector3(frente_guarda.x, 0.0, frente_guarda.y)
		checa(m.rpg.receive(20.0, fonte) == aberto, "%s não bloqueia ataques por trás" % escudo_id)
		var soltar := apertar.duplicate() as InputEventMouseButton
		soltar.pressed = false
		m.rpg.handle_input(soltar)
		checa(not m.rpg.block, "soltar defesa baixa o escudo")
		fonte.position = pos_frontal
		m.rpg.parry_retry_at = -1.0
		m.rpg.handle_input(apertar)
		var relogio: float = m.clock
		m.clock = m.rpg.parry_until + 0.01
		var apos_janela: float = m.rpg.receive(20.0, fonte)
		checa(m.rpg.block and apos_janela > 0.0 and apos_janela < aberto, escudo_id + " mantém bloqueio após expirar a janela")
		m.rpg.handle_input(soltar)
		m.clock = relogio
		m.rpg.cancel_guard()
	bag_arena.equipado = itens_antes
	bag_arena.inventario = mochila_antes
	m.rpg.guardar_arma()
	m.rpg.parry_streak = 0

	# ---------- IA dos inimigos: três ondas soltas ----------
	var ia_ok := true
	for onda in 3:
		await nova_onda()
		posicionar(false)
		for x in vivos():
			x.state = "chase"
			x.st_t = 0.0
			x.position = Vector3(x.position.x, 0, -2.0)
		m.hp = 99999.0
		r.hp = m.hp
		m.iframe = 0.0
		await espera(6.0)
		if m.hp >= 99999.0:
			ia_ok = false
		for inimigo in vivos():
			if inimigo.params["rpg"]["tipo"] == "oni_infero":
				testar_combo_oni(inimigo)
	checa(ia_ok, "pragas, praga robusta e Oni atacam o jogador")
	# Aparar seguido contra ataques reais abre o contra-ataque sem travar.
	await nova_onda()
	posicionar(false)
	for x in vivos():
		x.state = "chase"
	m.hp = 99999.0
	var fim: float = m.clock + 6.0
	var quadros := 0
	while m.clock < fim and quadros < 4000:
		m.rpg.parry_until = m.clock + 0.3
		m.iframe = 0.0
		await get_tree().process_frame
		quadros += 1
	m.rpg.parry_until = -1.0
	m.rpg.cancelar_contra_ataque()
	await get_tree().process_frame
	checa(m.rpg.counter_window <= 0.0 and m.rpg.counter_windup <= 0.0, "contra-ataque encerra limpo")
	for x in vivos():
		m.hurt_enemy(x, 99999.0, Vector2.ZERO)
	checa(m.rpg.rules.xp > 0, "inimigos dão XP")
	m.hp = r.pv_max()

	# ---------- menus ----------
	var pm = m.rpg.pause_menu
	pm.show_pause()
	await get_tree().process_frame
	checa(get_tree().paused and pm.root.visible, "pausa abre e congela o jogo")
	pm.show_controls()
	await get_tree().process_frame
	checa(pm.bind_buttons.size() == m.rpg.bindings.ACTIONS.size(), "tela de controles lista todas as ações")
	pm.show_sheet(true)
	await get_tree().process_frame
	checa(m.rpg.menu.visible, "ficha abre pela pausa")
	r.add_xp(Rules.xp_para(r.nivel + 1) - r.xp)
	var nivel_antes: int = r.nivel
	m.rpg.select_class("clerigo")
	m.rpg.level_selected()
	checa(r.nivel == nivel_antes + 1 and r.niveis_classe.has("clerigo"), "subir nível pela ficha")
	m.rpg.toggle_equipment()
	await get_tree().process_frame
	var icones: Array = m.rpg.gear_rows.find_children("Icone", "TextureRect", true, false)
	var icones_ok := icones.size() == Rules.Equipment.SLOTS.size()
	for ic in icones:
		if ic.texture == null:
			icones_ok = false
	checa(icones_ok, "ficha mostra o ícone de cada espaço (item ou vazio)")
	var arquivos_ok := true
	for id in Rules.Equipment.ITENS:
		if m.rpg.icone_equipamento(id, "") == null:
			arquivos_ok = false
	for slot in Rules.Equipment.SLOTS:
		if m.rpg.icone_equipamento("", slot) == null:
			arquivos_ok = false
	checa(arquivos_ok, "todo item e todo espaço vazio têm ícone")
	if DisplayServer.get_name() != "headless":
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://testes/ficha_equipamento.png"))
	m.rpg.toggle_equipment()
	pm.close_sheet()
	pm.close()
	await get_tree().process_frame
	checa(not get_tree().paused and not pm.root.visible, "menus fecham e o jogo continua")
	var rotulos_ok := true
	for id in m.rpg.bindings.ACTIONS:
		if m.rpg.bindings.label_for(id).is_empty():
			rotulos_ok = false
	checa(rotulos_ok, "toda ação tem tecla com nome")

	# ---------- Paper Doll ----------
	await testar_paper_doll()
	testar_catalogo_animado()

	# ---------- sprites ----------
	for id in ["tatsuya", "hajimi", "klein", "joseph", "hidetaka", "hiroshi", "rato_abissal", "praga", "fig_aiko"]:
		var lib: Dictionary = m.load_sprites(id)
		checa(not lib.is_empty() and lib.has("frames"), "sprites carregam: " + id)

	Engine.time_scale = 1.0
	await get_tree().process_frame
	checa(erros.lista.is_empty(), "nenhum erro de script durante o teste")
	var res := {"ok": ok, "falhas": falhas, "erros": erros.lista.slice(0, 20)}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://testes"))
	var f := FileAccess.open("res://testes/integracao.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(res, "  "))
		f.close()
	print("RPG TESTES: ", ok, " ok, falhas: ", falhas)
	OS.remove_logger(erros)
	get_tree().quit(0 if falhas.is_empty() else 1)
