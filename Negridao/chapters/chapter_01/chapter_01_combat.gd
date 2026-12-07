class_name Chapter01Combat extends Node
## Encontro com as pragas e desfecho da missão.
var cast: Chapter01Cast

## Encena o confronto no túnel.
func pragas() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.objective("")
	Game.runtime.followers = []
	for a in [cast.hajimi, cast.klein, cast.hiroshi]:
		a.state = "scripted"
	Game.runtime.walk_to(cast.klein, Game.tile(13.6, 0.4), 4.0)
	Game.runtime.walk_to(cast.hiroshi, Game.tile(12.6, 0.8), 4.0)
	await Game.runtime.walk_to(cast.hajimi, Game.tile(14.2, -1.8), 5.0)
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.hajimi, Game.runtime.player.position)
	await Game.lines([
		Game.say.bind("Hajimi", "(sussurrando) Parem e fiquem quietos. Tem pragas após essa esquina."),
		Game.narrate.bind("A Negridão não afetou apenas seres humanos. Até os animais tiveram mutações. Aquelas pragas eram ratos cinzentos com mais de cinco metros, olhos vermelhos e dentes afiados."),
	])
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(Game.runtime.player, Game.tile(12.4, -3.2), 2.0)
	if not cast.active(generation):
		return
	await Game.runtime.wait(0.6)
	if not cast.active(generation):
		return
	await Game.narrate("Ultrapassei o Hajimi para bisbilhotar. Eram quatro pragas: duas se alimentavam de insetos que rastejavam em fuga pelas paredes, e aparentemente a outra estava farejando a nós.")
	if not cast.active(generation):
		return
	cast.rats[0].face = PI / 2
	await Game.runtime.walk_to(Game.runtime.player, Game.tile(13.2, -1.6), 2.5)
	if not cast.active(generation):
		return
	Game.runtime.face_to(Game.runtime.player, cast.hajimi.position)
	await Game.lines([
		Game.say.bind("Tatsuya", "Tem algum plano?"),
		Game.say.bind("Klein", "Vou acabar com eles capitão, são apenas pestes."),
	])
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.klein, Game.tile(10.5, -5.2), 4.0)
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.klein, cast.rats[0].position)
	cast.klein.pose = "fists"
	await Game.say("Klein", "Belial, seu inútil!")
	if not cast.active(generation):
		return
	cast.klein.flash = 3.0
	Game.runtime.flash_light(cast.klein.position + Vector3(0, 1.2, 0), Color(1, .1, .1), 5.0, 2.5)
	Game.runtime.float_text(cast.klein.position + Vector3(0, 2.6, 0), "BELIAL", Color(1, .2, .2))
	await Game.narrate("O corpo de Klein ficou envolto por uma energia vermelho carmesim, e seus punhos soltavam faíscas.")
	if not cast.active(generation):
		return
	cast.rats[0].mv = 1.0
	await Game.runtime.walk_to(cast.rats[0], cast.klein.position + Vector3(-1.2, 0, 0), 9.0)
	if not cast.active(generation):
		return
	cast.rats[0].mv = 0.0
	await Game.lines([
		Game.narrate.bind("Uma das pragas salta em velocidade por cima de Klein, mas ele se abaixa e desfere um golpe por baixo dela, acertando seu estômago. O chão de madeira grita de pavor."),
		Game.say.bind("Klein", "Kabommmm!"),
	])
	if not cast.active(generation):
		return
	Game.runtime.flash_light(cast.klein.position + Vector3(-0.8, 1, 0), Color(1, .5, .1), 10.0, 0.8)
	Game.runtime.shake(0.6, 0.35)
	Game.runtime.float_text(cast.rats[0].position + Vector3(0, 2.5, 0), "KABOOM!", Color(1, .6, .2))
	Chapter01Effects.kill_rat(cast.rats[0])
	Chapter01Effects.blood(cast.rats[0].position)
	await Game.narrate("Uma explosão vinda de seus pulsos divide a praga ao meio. As entranhas caem na água, e o sangue jorra na direção de Klein, deixando sua visão prejudicada.")
	if not cast.active(generation):
		return
	cast.klein.flash = 1.5
	cast.klein.pose = ""
	await Game.runtime.walk_to(cast.rats[1], cast.klein.position + Vector3(-1.4, 0, -1.2), 8.0)
	if not cast.active(generation):
		return
	Chapter01Effects.show_axe(cast.hajimi, true)
	await Game.say("Hajimi", "Klein, se abaixa, inútil de merda!")
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.hajimi, cast.rats[1].position + Vector3(1.6, 0, 0.8), 9.0)
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.hajimi, cast.rats[1].position)
	cast.hajimi.swing = 1.0
	await Game.runtime.wait(0.15)
	if not cast.active(generation):
		return
	cast.rats[1].flash = 0.8
	Game.runtime.float_text(cast.rats[1].position + Vector3(0, 2.4, 0), "!", Color(1, .3, .3))
	Chapter01Effects.blood(cast.rats[1].position + Vector3(0, 0, 1.0))
	Chapter01Effects.kill_rat(cast.rats[1])
	Game.runtime.shake(0.3, 0.2)
	await Game.narrate("Outra praga salta por cima de Klein com seus talhantes conjuntos de dentes, mas seu trajeto é impedido pelo gume do machado de Hajimi, que arranca sua cabeça.")
	if not cast.active(generation):
		return
	# Tatsuya saca a espada e se concentra
	Game.runtime.restyle(Game.runtime.player, Chapter01Cast.p_tatsuya(3))
	Game.runtime.show_weapon(Game.runtime.player, true)
	Game.runtime.player.pose = "eyes_closed"
	await Game.narrate("Sem hesitar, retirei minha espada do apoio das minhas costas e a segurei firme nas mãos, fechando os olhos e me concentrando com o intuito de detectar algo.")
	if not cast.active(generation):
		return
	await Game.runtime.tint(true, Color(.25, .1, .5))
	if not cast.active(generation):
		return
	for r in [cast.rats[2], cast.rats[3]]:
		r.flash = 1.2
		r.state = "idle"
		Game.runtime.face_to(r, Game.runtime.player.position)
		Game.runtime.float_text(r.position + Vector3(0, 2.6, 0), "!", Color(1, 1, 1))
	await Game.think("Duas. Uma perto do canal, outra vindo pela parede do fundo... e elas já nos sentiram.")
	if not cast.active(generation):
		return
	await Game.runtime.tint(false)
	if not cast.active(generation):
		return
	Game.runtime.player.pose = ""
	Game.runtime.rpg.init_enemy(cast.rats[3], "praga_robusta")
	var extra1 = Game.runtime.spawn_rat(cast.rats[2].position + Vector3(0.9, 0, 0), PI)
	var extra2 = Game.runtime.spawn_rat(cast.rats[3].position + Vector3(-0.9, 0, 0), PI)
	await Game.narrate("As habilidades da ficha gastam PM. Bloqueie no momento certo para aparar. Veja e altere as teclas em Esc → Controles.")
	if not cast.active(generation):
		return
	Game.runtime.start_combat([cast.rats[2], cast.rats[3], extra1, extra2], [cast.hajimi])
	Game.runtime.float_text(cast.rats[3].position + Vector3(0, 3.2, 0), "Praga Robusta!", Color(1, .4, .3))
	Game.runtime.end()
	# FIX: derrota mantém o retry original; mudança de cena cancela o encontro.
	while true:
		var outcome: int = await Game.runtime.combat_result
		if not cast.active(generation):
			return
		if outcome == GameRuntime.Encounter.CANCELLED:
			return
		if outcome == GameRuntime.Encounter.WON:
			break
	# FIX: devolve à equipe as rotinas de acompanhamento.
	for ally: Actor in [cast.hajimi, cast.klein, cast.hiroshi]:
		if is_instance_valid(ally):
			ally.state = "idle"
	Game.runtime.followers = [cast.hajimi, cast.klein, cast.hiroshi]
	Game.runtime.begin()
	await Game.runtime.wait(1.2)
	if not cast.active(generation):
		return
	await final_capitulo()


## Exibe o encerramento do capítulo.
func final_capitulo() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.begin()
	Game.runtime.show_weapon(Game.runtime.player, false)
	Game.runtime.ui.hud_box.visible = false
	await Game.narrate("As pragas caem. O cheiro de sangue se mistura com o do esgoto.")
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.hajimi, Game.runtime.player.position)
	await Game.say("Hajimi", "Limpem as armas. Ainda temos um longo caminho até a superfície.")
	if not cast.active(generation):
		return
	await Game.runtime.fade_out(1.2)
	if not cast.active(generation):
		return
	var n: int = Flags.get_flag(cast.ID, "sucata", 0)
	await Game.runtime.card("Fim do Capítulo 1", "Sucata para o Joseph: %d/3" % n, 2.5)
	if not cast.active(generation):
		return
	await Game.runtime.card("Continua...", "Capítulo 2 em breve", 2.0)
	if not cast.active(generation):
		return
	Game.runtime.end()
	Game.runtime.show_title()
