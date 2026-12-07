class_name Chapter01Esgoto extends Chapter01Dialogue
## Interações e roteiro para os túneis do esgoto.

var combat: Chapter01Combat

## Inicia os túneis do esgoto e registra os eventos do cenário.
func start() -> void:
	var generation := Game.runtime.level_gen
	Flags.set_flag(cast.ID, "sucata", 0)
	Game.runtime.interact_add(Game.tile(36.2, 31.4), "Caixa de suprimentos Kaihō", abrir_caixa.bind(["elmo_kaiho", "calcas_viagem", "botas_campo"], "Suprimentos da Kaihō. Ninguém vai sentir falta de um elmo e de um par de botas."), false, 1.6)
	Game.runtime.interact_add(Game.tile(35.2, 32.4), "Estojo de focos arcanos", abrir_caixa.bind(["grimorio_arcano", "cajado_arcano"], "Um grimório e um cajado entre os suprimentos da Kaihō."), false, 1.3)
	Game.runtime.interact_add(Game.tile(14.2, 5.2), "Armário de manutenção", abrir_caixa.bind(["escudo_leve", "espada_longa"], "Um escudo de patrulha e uma espada longa esquecidos pela equipe de manutenção."), false, 1.6)
	Game.runtime.begin()
	await Game.runtime.fade_in(0.6)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.narrate.bind("Eram exatamente 10:00 da manhã. Meus olhos queimavam pelo forte odor que reinava naquele lugar, nada de muito diferente, já que era a porra de um esgoto."),
		Game.narrate.bind("Lá embaixo não chega luz nenhuma. Acendo a lanterna presa ao uniforme. (F liga/desliga a lanterna; J ou clique ataca a qualquer momento.)"),
		Game.narrate.bind("Durante o caminho encontramos vários Kaihōs. Alguns optavam por morar nos esgotos, para facilitar o trabalho de sair pra procurar suprimentos quando necessário."),
	])
	if not cast.active(generation):
		return
	Game.runtime.followers = [cast.hajimi, cast.klein, cast.hiroshi]
	update_objective_esgoto("Encontre o Hidetaka no portão", cast.hidetaka)
	Game.runtime.interact_add(Game.tile(37, 32), "Pegar sucata (placa de circuito)", _sucata.bind("Placa de circuito"), true, 1.2)
	Game.runtime.interact_add(Game.tile(25, 20), "Pegar sucata (motor pequeno)", _sucata.bind("Motor pequeno"), true, 1.2)
	Game.runtime.interact_add(Game.tile(4.5, 14), "Pegar sucata (engrenagem de cobre)", _sucata.bind("Engrenagem de cobre"), true, 1.2)
	Game.runtime.interact_add(Vector3(34.0, 0, 21.6), "Falar com o Hidetaka", _hidetaka, true, 1.8)
	Game.runtime.trigger_add(Rect2(4, 4, 14.5, 12), _tratamento)
	Game.runtime.trigger_add(Rect2(12, -2.4, 3, 1.0), combat.pragas)
	Game.runtime.end()


## Conduz update objective esgoto.
func update_objective_esgoto(text: String, target: Variant) -> void:
	cast.objective_text = text
	cast.objective_target = target
	Game.runtime.objective(text + "\n(Opcional) Sucata para o Joseph: %d/3" % Flags.get_flag(cast.ID, "sucata"), target)


func _sucata(nome: String) -> void:
	var generation := Game.runtime.level_gen
	Flags.set_flag(cast.ID, "sucata", int(Flags.get_flag(cast.ID, "sucata", 0)) + 1)
	Game.runtime.give("Sucata")
	Game.runtime.float_text(Game.runtime.player.position + Vector3(0, 2.6, 0), nome, Color(1, .85, .4))
	await Game.think("%s. O Joseph vai gostar disso." % nome)
	if not cast.active(generation):
		return
	update_objective_esgoto(cast.objective_text, cast.objective_target)


func _hidetaka() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.followers = []
	cast.hidetaka.pose = ""
	cast.hidetaka.feet = 0.0
	cast.hidetaka.position = Vector3(33.8, 0, 21.2)
	Game.runtime.face_to(cast.hidetaka, Game.runtime.player.position)
	await Game.lines([
		Game.say.bind("Hidetaka", "Até que enfim chegaram!"),
		Game.narrate.bind("Cuidar dos esgotos era responsabilidade do Hidetaka, principalmente controlar a entrada e a saída de pessoas da cidade. Apenas Kaihōs tinham permissão de sair de Tokyo."),
	])
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.hajimi, cast.klein.position)
	await Game.lines([
		Game.say.bind("Hajimi", "Desculpe pela demora, tivemos um imprevisto no meio do caminho."),
		Game.say.bind("Klein", "Bom, registre nossas digitais que estamos com pressa."),
		Game.narrate.bind("Hidetaka tirou do bolso do short um relógio de ponto biométrico portátil, uma das novas tecnologias para facilitar o transporte de informação."),
	])
	if not cast.active(generation):
		return
	for a in [cast.klein, cast.hajimi, cast.hiroshi]:
		await Game.runtime.walk_to(a, cast.hidetaka.position + Vector3(-0.9, 0, 0.6), 3.0)
		if not cast.active(generation):
			return
		Game.runtime.float_text(a.position + Vector3(0, 2.4, 0), "bip", Color(.5, 1, .6))
		await Game.runtime.wait(0.5)
		if not cast.active(generation):
			return
		await Game.runtime.walk_to(a, a.position + Vector3(-1.0, 0, 1.2), 3.0)
		if not cast.active(generation):
			return
	# FIX: registra a interação antes de publicar o objetivo biométrico.
	Game.runtime.interact_add(cast.hidetaka.position + Vector3(0, 0, 0.6), "Registrar sua digital", _digital, true, 1.8)
	update_objective_esgoto("Registre sua digital com o Hidetaka", cast.hidetaka)


func _digital() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.face_to(Game.runtime.player, cast.hidetaka.position)
	Game.runtime.float_text(Game.runtime.player.position + Vector3(0, 2.4, 0), "bip", Color(.5, 1, .6))
	await Game.runtime.wait(0.4)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.think.bind("Na orelha direita do Hidetaka tem um fone acoplado..."),
		Game.think.bind("Relevei."),
		Game.say.bind("Hajimi", "Pronto?"),
		Game.say.bind("Hidetaka", "S-sim."),
		Game.narrate.bind("Gaguejou Hidetaka, guardando o aparelho e destrancando o portão. Ele sempre ficava tenso perto do Hajimi."),
	])
	if not cast.active(generation):
		return
	Game.runtime.open_door("portao")
	Game.runtime.shake(0.4, 0.08)
	await Game.runtime.wait(0.9)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.say.bind("Hidetaka", "Tomem cuidado lá f-fora."),
		Game.say.bind("Hajimi", "Não é a primeira vez que saímos, Hidetaka."),
		Game.think.bind("Eles realmente não se davam bem."),
	])
	if not cast.active(generation):
		return
	Game.runtime.followers = [cast.hajimi, cast.klein, cast.hiroshi]
	Game.runtime.trail.clear()
	update_objective_esgoto("Siga pelos túneis com o GPS", Game.tile(19, 14))


func _tratamento() -> void:
	var generation := Game.runtime.level_gen
	await Game.lines([
		Game.narrate.bind("Quanto mais andávamos, mais estreito o túnel ficava. Chegamos ao que parecia uma zona de tratamento de água."),
		Game.narrate.bind("À esquerda, uma ponte de madeira dá acesso a máquinas enferrujadas, paradas há décadas. À frente, o chão é de madeira, e nas paredes vários canos se ligam à água lá embaixo."),
	])
	if not cast.active(generation):
		return
	update_objective_esgoto("Siga em frente e dobre a esquina", Game.tile(13, -1))

## Entrega o conteúdo da caixa.
func abrir_caixa(itens: Array, fala: String) -> void:
	# FIX: a caixa só abre com inventário inicializado; cada item entra antes do diálogo.
	if not is_instance_valid(Game.runtime) or not is_instance_valid(Game.runtime.rpg) or Game.runtime.rpg.rules == null:
		push_warning("Inventário indisponível para abrir a caixa.")
		return
	var achou := false
	for id in itens:
		if not Game.runtime.rpg.rules.equipamento.possui(id):
			achou = true
			Game.runtime.rpg.coletar(id)
	if not achou:
		await Game.think("Já está vazia.")
		return
	await Game.think(fala)
