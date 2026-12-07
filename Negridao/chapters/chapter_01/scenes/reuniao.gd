class_name Chapter01Reuniao extends Chapter01Dialogue
## Interações e roteiro para a reunião da equipe.

## Inicia a reunião da equipe e registra os eventos do cenário.
func start() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.begin()
	await Game.runtime.fade_in(0.5)
	if not cast.active(generation):
		return
	await Game.narrate("Entrei em silêncio. Hajimi, Klein e Hiroshi estavam sentados ao redor de uma mesa de madeira oval, com três canecas cheias de café.")
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(Game.runtime.player, Game.tile(4.5, 6.7), 3.0)
	if not cast.active(generation):
		return
	Game.runtime.player.position = Vector3(4.9, 0, 6.4)
	Game.runtime.player.pose = "sit"
	Game.runtime.player.feet = 0.5
	Game.runtime.player.face = PI
	await Game.lines([
		Game.say.bind("Hajimi", "Como todos sabem, estamos passando por um momento precário. Nosso estoque de Calêndula está se esgotando rapidamente e várias pessoas já morreram por conta disso. Vamos precisar sair da cidade pra procurá-las."),
		Game.say.bind("Klein", "Finalmente vamos sair desse lugar! Eu não aguentava mais ficar aqui olhando esses fodidos morrerem."),
	])
	if not cast.active(generation):
		return
	Game.runtime.player.pose = ""
	Game.runtime.player.feet = 0.0
	Game.runtime.player.position = Vector3(4.9, 0, 6.1)
	await Game.say("Tatsuya", "Eles morreram protegendo essa cidade!")
	if not cast.active(generation):
		return
	cast.klein.pose = ""
	cast.klein.position = Vector3(4.9, 0, 3.6)
	cast.klein.feet = 1.0
	cast.klein.face = 0.0
	Game.runtime.shake(0.25, 0.12)
	await Game.lines([
		Game.narrate.bind("Com um olhar de desprezo, Klein saltou da cadeira, fazendo-a se chocar contra a parede, e subiu na mesa, aproximando seu rosto do meu."),
		Game.say.bind("Klein", "Ahn? Quem é você pra dizer algo sobre proteger alguém, sua merdinha?"),
		Game.say.bind("Hajimi", "Saia de cima da mesa Klein, ou irei quebrar essas suas duas pernas."),
		Game.say.bind("Klein", "Ora ora Capitão, a culpa é desse imbecil que não sabe manter a boca fechada."),
	])
	if not cast.active(generation):
		return
	cast.klein.position = Vector3(4.9, 0, 1.6)
	cast.klein.pose = "sit"
	cast.klein.feet = 0.5
	await Game.lines([
		Game.say.bind("Hiroshi", "Haha pelo amor! Quanta infantilidade na presença do capitão."),
		Game.narrate.bind("Sua aparência séria e seus cabelos negros lhe davam um ar de maturidade, mas poucos conheciam sua verdadeira paixão: ver o circo pegar fogo."),
		Game.say.bind("Tatsuya", "Não enche!"),
	])
	if not cast.active(generation):
		return
	Game.runtime.player.position = Vector3(4.9, 0, 6.4)
	Game.runtime.player.pose = "sit"
	Game.runtime.player.feet = 0.5
	# o capitão estala os dedos
	cast.hajimi.pose = ""
	cast.hajimi.feet = 0.0
	await Game.runtime.walk_to(cast.hajimi, Vector3(2.0, 0, 4.0), 2.0)
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.hajimi, Vector3(5, 0, 4))
	cast.hajimi.pose = "point"
	Game.runtime.float_text(cast.hajimi.position + Vector3(0, 2.4, 0), "*estalo*", Color.WHITE)
	Game.runtime.open_door("parede")
	Game.runtime.flash_light(Vector3(5, 2, 0.5), Color(.3, .9, 1), 3.0, 1.5)
	await Game.runtime.wait(1.0)
	if not cast.active(generation):
		return
	cast.hajimi.pose = ""
	await Game.say("Hajimi", "Coloquem estes óculos. Preparem-se para entrar em modo de simulação.")
	if not cast.active(generation):
		return
	await Game.runtime.tint(true)
	if not cast.active(generation):
		return
	var holo = Game.runtime.spawn_cells(Chapter01Effects.hologram(), 0.12, true)
	if is_instance_valid(holo):
		holo.position = Vector3(5.0 - 22 * 0.12, 1.2, 4.0 - 13 * 0.12)
	await Game.lines([
		Game.narrate.bind("É como se o tempo tivesse ficado lento. Uma coloração azul domina todo o ambiente, e no meio da mesa surge um mapa de Tokyo em realidade aumentada: ruas, percursos de trem e pontos de referência."),
		Game.say.bind("Hajimi", "Como todos vocês podem ver, estamos no centro de Tokyo. Precisamos atravessar pela bifurcação que protege nossa cidade."),
		Game.say.bind("Hiroshi", "Então o capitão pensa em utilizar a passagem pelos esgotos pra atravessar, certo?"),
		Game.say.bind("Hajimi", "É, isso mesmo. Como vocês devem saber, os esgotos são até então a única maneira de acesso ao mundo exterior."),
		Game.say.bind("Tatsuya", "A única que temos permissão de passar. Afinal, seria mais fácil se desativássemos a barreira."),
		Game.say.bind("Klein", "Desativar a barreira? Você por acaso é burro?"),
		Game.narrate.bind("Klein pousa os dois pés em cima da mesa."),
		Game.say.bind("Hajimi", "Retire seus pés de cima da mesa agora Klein."),
		Game.say.bind("Klein", "Mas capitão, essas cadeiras velhas não tem nem apoio pros pés."),
	])
	if not cast.active(generation):
		return
	if is_instance_valid(holo):
		holo.queue_free()
	await Game.runtime.tint(false)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.say.bind("Hajimi", "Então por agora é isso, utilizaremos a entrada dos esgotos pra chegar lá fora. Tatsuya e Hiroshi me esperem na frente do hotel, e Klein... temos coisas a conversar."),
		Game.think.bind("Acredito que nessa hora ele quis dizer \"Tatsuya e Hiroshi, se retirem da sala para que eu possa espancá-lo até que todo o sangue do corpo dele se misture com seu cabelo\"."),
	])
	if not cast.active(generation):
		return
	Game.runtime.player.pose = ""
	Game.runtime.player.feet = 0.0
	cast.hiroshi.pose = ""
	cast.hiroshi.feet = 0.0
	Game.runtime.walk_to(cast.hiroshi, Game.tile(0.3, 6.2), 3.0)
	await Game.runtime.walk_to(Game.runtime.player, Game.tile(0.6, 6.8), 3.0)
	if not cast.active(generation):
		return
	Game.runtime.face_to(Game.runtime.player, cast.hiroshi.position)
	await Game.say("Hiroshi", "(cochichando, de olho na fechadura) Essa eu não perco por nada.")
	if not cast.active(generation):
		return
	var c: int = await Game.choose("O que você faz?", ["Espiar pela fechadura junto com o Hiroshi", "Deixar pra lá e ir pra frente do hotel"])
	if not cast.active(generation):
		return
	if c == 0:
		await Game.narrate("Pela fechadura só dá pra ver o capitão segurando o Klein pela gola da jaqueta. Nenhum dos dois diz nada.")
		if not cast.active(generation):
			return
		Game.runtime.shake(0.3, 0.15)
		await Game.lines([
			Game.narrate.bind("*TUM*"),
			Game.say.bind("Hiroshi", "Hahaha... valeu cada segundo."),
			Game.think.bind("Melhor eu sair daqui antes que sobre pra mim."),
		])
		if not cast.active(generation):
			return
	else:
		await Game.think("Eu poderia me juntar a ele, mas não queria confusão. Apenas suspirei e fui para a fachada do hotel.")
		if not cast.active(generation):
			return
	await Game.runtime.fade_out(0.5)
	if not cast.active(generation):
		return
	await Game.runtime.goto("rua")
