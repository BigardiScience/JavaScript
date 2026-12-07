class_name Chapter01Rua extends Chapter01Dialogue
## Interações e roteiro para a rua em frente ao hotel.

## Inicia a rua em frente ao hotel e registra os eventos do cenário.
func start() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.begin()
	await Game.runtime.fade_in(0.5)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.narrate.bind("As ruas estavam lotadas de pessoas lutando pela própria sobrevivência: trocando pertences por comida, algumas até vendendo itens tecnológicos por dinheiro bruto."),
		Game.narrate.bind("Deveria estar escuro, mas a barreira, além de nos proteger do mundo exterior, também simula o céu antigo, azul e bem iluminado durante o dia."),
	])
	if not cast.active(generation):
		return
	Game.runtime.objective("Espere o capitão encostado na cerca de acácia", Game.tile(16.5, 3.3))
	Game.runtime.interact_add(Game.tile(16.5, 3.3), "Encostar na cerca e esperar", _cerca, true, 1.5)
	Game.runtime.end()


func _cerca() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.objective("")
	await Game.runtime.walk_to(Game.runtime.player, Game.tile(16.5, 3.2), 3.0)
	if not cast.active(generation):
		return
	Game.runtime.player.face = PI
	Game.runtime.player.pose = "eyes_closed"
	await Game.lines([
		Game.narrate.bind("Me apoiei nas cercas feitas de acácia, que combinavam com os pilares e paredes vermelhas ao redor. Aproveitei da calmaria que este lugar me passava e fechei os olhos."),
		Game.say.bind("???", "Ei de cabelo branco!"),
	])
	if not cast.active(generation):
		return
	Game.runtime.player.pose = ""
	cast.joseph.visible = true
	await Game.runtime.walk_to(cast.joseph, Game.tile(18.2, 4.6), 2.6)
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.joseph, Game.runtime.player.position)
	Game.runtime.face_to(Game.runtime.player, cast.joseph.position)
	await Game.lines([
		Game.narrate.bind("Joseph, um comerciante bastante intimidador. Cabelos e barba grisalhos, casaco marrom e uns malditos um metro e oitenta de altura."),
		Game.say.bind("Tatsuya", "Joseph, já nos conhecemos bem o bastante pra pelo menos saber meu nome."),
		Game.think.bind("Tudo bem que minha aparência chama atenção: cabelo com mechas azuis claras, olhos azuis e um traje azul-turquesa e branco. Mas o Klein chama muito mais atenção quando se trata de ser anormal."),
		Game.say.bind("Joseph", "Minha memória já está empoeirada, jovem."),
		Game.say.bind("Tatsuya", "Pare de arranjar desculpas, vovô."),
		Game.say.bind("Joseph", "Vovô? Bela maneira de tentar me ofender. Haha! De qualquer maneira, fiquei sabendo que sairia hoje pra fora da cidade."),
		Game.say.bind("Tatsuya", "Sim, só estou esperando o capitão Hajimi resolver algumas coisas, e depois disso já vazaremos daqui em busca de suprimentos médicos."),
		Game.say.bind("Joseph", "Ótimo, garoto. Assim você pode utilizar essas luvas que te dei ontem, e aproveitando a ocasião... traga algo interessante para seu velho amigo como forma de pagamento por essas luvas."),
		Game.say.bind("Tatsuya", "Fica tranquilo, caso eu achar alguma sucata eu trago pra ti."),
		Game.think.bind("Joseph é uma das poucas pessoas com quem me familiarizei aqui. Por ser comerciante, sabe de muita coisa e sempre quer algo em troca. É isso que o torna mais humano."),
		Game.say.bind("Joseph", "Boa sorte, jovem."),
	])
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.joseph, Game.tile(24, 11), 2.4)
	if not cast.active(generation):
		return
	cast.joseph.visible = false
	await Game.narrate("No mesmo instante, ouço as portas de vidro atrás de mim se abrirem.")
	if not cast.active(generation):
		return
	for a in [cast.hajimi, cast.klein, cast.hiroshi]:
		a.visible = true
	Game.runtime.walk_to(cast.hajimi, Game.tile(14.2, 2.4), 3.0)
	Game.runtime.walk_to(cast.hiroshi, Game.tile(15.0, 1.8), 3.0)
	await Game.runtime.walk_to(cast.klein, Game.tile(15.2, 2.8), 3.5)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.say.bind("Hajimi", "Anda logo porra!"),
		Game.narrate.bind("Hajimi empurrava o Klein. Hiroshi vinha atrás dos dois, apenas segurando o riso."),
	])
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.hajimi, Game.runtime.player.position)
	await Game.say("Hajimi", "Você também Tatsuya, precisamos ir ao esgoto logo, liguei para o Hidetaka e ele está esperando!")
	if not cast.active(generation):
		return
	Game.runtime.followers = [cast.hajimi, cast.klein, cast.hiroshi]
	Game.runtime.objective("Desça pelo bueiro\n(Opcional) Ache sucata para o Joseph", Game.tile(20, 10))
	Game.runtime.interact_add(Game.tile(19.5, 9.5), "Descer pelo bueiro", _bueiro, true, 1.4)


func _bueiro() -> void:
	var generation := Game.runtime.level_gen
	await Game.narrate("Descemos pelo primeiro bueiro que apareceu na nossa frente.")
	if not cast.active(generation):
		return
	await Game.runtime.fade_out(0.6)
	if not cast.active(generation):
		return
	await Game.runtime.card("Parte II", "Podridão", 1.8)
	if not cast.active(generation):
		return
	await Game.runtime.goto("esgoto")
