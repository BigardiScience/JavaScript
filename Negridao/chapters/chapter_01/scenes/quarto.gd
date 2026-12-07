class_name Chapter01Quarto extends Chapter01Dialogue
## Interações e roteiro para o quarto e o corredor do hotel.

## Inicia o quarto e o corredor do hotel e registra os eventos do cenário.
func start() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.begin()
	cast.gloves_node = Game.runtime.spawn_cells(cast.gloves_mesh, 0.25)
	await Game.runtime.fade_in(0.8)
	if not cast.active(generation):
		return
	await Game.say("Tatsuya", "Que? C-c-capitão Hajimi? O que...")
	if not cast.active(generation):
		return
	Game.runtime.player.pose = ""
	Game.runtime.player.position = Game.tile(4, 2.4)
	Game.runtime.player.feet = 0.0
	Game.runtime.face_to(Game.runtime.player, cast.hajimi.position)
	await Game.lines([
		Game.think.bind("Hajimi, meu capitão. Um homem de meia-idade, cabelos castanhos e uma intimidadora cicatriz que vai da sobrancelha direita até o canto da boca. Ele é uma pessoa boa, mas é muito temperamental."),
		Game.say.bind("Hajimi", "Se arrume e me encontre lá fora em dois minutos. Não me faça perder a paciência contigo outra vez."),
	])
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.hajimi, Game.tile(0.4, 6), 3.5)
	if not cast.active(generation):
		return
	Game.runtime.open_door("quarto")
	await Game.runtime.walk_to(cast.hajimi, Game.tile(-1.5, 6), 3.5)
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.hajimi, Game.tile(-4, 5), 3.5)
	if not cast.active(generation):
		return
	cast.hajimi.visible = false
	Game.runtime.close_door("quarto")
	await Game.say("Tatsuya", "Ahhh... Aparentemente, hoje vai ser um dia de merda. Poderia ter dado pelo menos um \"bom dia Tatsuya! Que bom ver que você ainda está vivo!\"")
	if not cast.active(generation):
		return
	Game.runtime.objective("Vista o uniforme Kaihō (cômoda)", Game.tile(9.5, 1.2))
	# quarto
	Game.runtime.interact_add(Game.tile(9.5, 1.2), "Mexer na cômoda", _comoda, false, 1.5)
	Game.runtime.interact_add(Game.tile(6.2, 0.6), "Olhar pela janela", _janela, false, 1.4)
	Game.runtime.interact_add(Game.tile(2.2, 4.4), "Cama", Game.think.bind("Cama box de casal, colchão King Star azul. Jaz aqui faz séculos... e ainda é a melhor coisa deste quarto."), false, 1.3)
	Game.runtime.interact_add(Game.tile(11.2, 1.6), "Canto da cômoda", Game.think.bind("Baratas e ratos: os visitantes indesejáveis que moram junto com minhas lindas roupas. Pelo menos o chão eu sempre mantive limpo."), false, 1.0)
	Game.runtime.interact_add(Game.tile(10.6, 0.9), "Porta-retrato", _foto, false, 1.0)
	Game.runtime.interact_add(Game.tile(1.1, 7.6), "Estante", _estante, false, 1.3)
	Game.runtime.interact_add(Game.tile(0.6, 4.6), "Calendário", Game.think.bind("Ano 2050. Faz dez anos que o Berço foi erguido. Eu risco os dias, mas sinceramente já perdi a conta de pra quê."), false, 1.1)
	Game.runtime.interact_add(Game.tile(10, 6.2), "Rádio", _radio, false, 1.4)
	Game.runtime.interact_add(Game.tile(9.3, 7.4), "Lixeira", Game.think.bind("Três copos de lámen instantâneo. Café da manhã, almoço e jantar de ontem."), false, 1.0)
	Game.runtime.interact_add(Game.tile(4.2, 1.2), "Planta", Game.think.bind("Nem a planta aguentou. Também, sol de verdade é luxo hoje em dia."), false, 1.0)
	Game.runtime.interact_add(Game.tile(0.5, 0.9), "Despertador", Game.think.bind("O despertador tocou? Tocou. Eu ouvi? Claramente não."), false, 0.9)
	# banheiro
	Game.runtime.interact_add(Game.tile(15, 1.2), "Espelho", _espelho, false, 1.3)
	Game.runtime.interact_add(Game.tile(16.6, 1.5), "Vaso", Game.think.bind("Agora não. O capitão disse dois minutos."), false, 1.0)
	Game.runtime.interact_add(Game.tile(18.2, 2.6), "Chuveiro", Game.think.bind("Água fria de novo. A caldeira do hotel morreu junto com metade de Tokyo."), false, 1.2)
	# corredor
	Game.runtime.interact_add(Game.tile(-0.6, 6), "Porta do quarto", _quarto_porta, false, 1.2)
	Game.runtime.interact_add(Game.tile(-4, 4.6), "Máquina de bebidas", _maquina, false, 1.3)
	Game.runtime.interact_add(Game.tile(-4, 7.5), "Janela do corredor", Game.think.bind("Lá longe, a barreira de Aether brilha em volta do Berço. É ela que segura as criaturas do lado de fora... por enquanto."), false, 1.4)
	Game.runtime.interact_add(Game.tile(-4, -3.4), "Quarto 301", _vizinho.bind(0), false, 1.1)
	Game.runtime.interact_add(Game.tile(-4, 1.6), "Quarto 302", _vizinho.bind(1), false, 1.1)
	Game.runtime.interact_add(Game.tile(-4, 10.1), "Quarto 304", _vizinho.bind(2), false, 1.1)
	Game.runtime.interact_add(Game.tile(-3.5, -6), "Elevador", _elevador, false, 1.4)
	Game.runtime.end()


func _comoda() -> void:
	var generation := Game.runtime.level_gen
	if not Flags.get_flag(cast.ID, "uniforme"):
		await Game.runtime.fade_out(0.3)
		if not cast.active(generation):
			return
		Game.runtime.restyle(Game.runtime.player, Chapter01Cast.p_tatsuya(1))
		Flags.set_flag(cast.ID, "uniforme", true)
		await Game.runtime.fade_in(0.3)
		if not cast.active(generation):
			return
		await Game.lines([
			Game.think.bind("Uniforme de Kaihō. Seria totalmente branco, se não fosse pelas mangas e a gola azul-turquesa."),
			Game.think.bind("Em cima da cômoda, o par de luvas pretas. Foi ali que eu as deixei ontem, antes de dormir como pedra."),
		])
		if not cast.active(generation):
			return
		Game.runtime.objective("Pegue as luvas pretas (cômoda)", Game.tile(9.5, 1.2))
	elif not Flags.get_flag(cast.ID, "luvas"):
		# FIX: uma única concessão no RPG; mochila cheia permite tentar novamente.
		if not Game.runtime.rpg.rules.equipamento.possui("luvas_aderentes") and not Game.runtime.rpg.coletar("luvas_aderentes"):
			return
		if is_instance_valid(cast.gloves_node):
			cast.gloves_node.queue_free()
		Game.runtime.restyle(Game.runtime.player, Chapter01Cast.p_tatsuya(2))
		Flags.set_flag(cast.ID, "luvas", true)
		Game.runtime.float_text(Game.runtime.player.position + Vector3(0, 2.6, 0), "Luvas pretas", Color(.8, .9, 1))
		await Game.think("As luvas que o Joseph me deu. Perfeitas.")
		if not cast.active(generation):
			return
		Game.runtime.objective("Vá até o elevador no fim do corredor", Game.tile(-3.5, -6))
	else:
		await Game.think("Nada mais aqui além das baratas.")


func _janela() -> void:
	var generation := Game.runtime.level_gen
	await Game.think("A nova Tokyo 2050. Uma das poucas cidades humanas que ainda têm sobreviventes.")
	if not cast.active(generation):
		return
	if not Flags.get_flag(cast.ID, "viu_janela", false):
		Flags.set_flag(cast.ID, "viu_janela", true)
		await Game.think("O sol está mais fraco a cada ano. Dizem que é a Negridão comendo a luz aos poucos. Eu prefiro não pensar muito nisso antes do café.")


func _foto() -> void:
	await Game.lines([
		Game.think.bind("Uma foto velha da minha mãe. É a única coisa que eu trouxe daquela casa."),
		Game.think.bind("...Chega. Hoje não."),
	])


func _estante() -> void:
	var generation := Game.runtime.level_gen
	var c: int = await Game.choose("Estante de livros", ["Pegar o \"Manual do Kaihō\"", "Pegar o mangá de capa rasgada", "Deixar pra lá"])
	if not cast.active(generation):
		return
	match c:
		0:
			await Game.lines([
				Game.think.bind("\"Somente aqueles que passaram na Consumação Espiritual podem entrar na unidade. Pelotões de no máximo 4 Kaihōs, com um líder registrado.\""),
				Game.think.bind("O nosso líder é o Hajimi, claro. Ninguém teve coragem de discordar."),
			])
			if not cast.active(generation):
				return
		1:
			await Game.lines([
				Game.think.bind("Um herói que salva o mundo sozinho com uma espada brilhante. Que ridículo."),
				Game.think.bind("...Eu releio esse toda semana."),
			])


func _radio() -> void:
	var generation := Game.runtime.level_gen
	if Flags.get_flag(cast.ID, "radio", false):
		await Game.think("Só chiado agora. A bateria acabou de novo.")
		if not cast.active(generation):
			return
		return
	Flags.set_flag(cast.ID, "radio", true)
	await Game.lines([
		Game.say.bind("Rádio", "...bom dia, Berço! São sete da manhã e a barreira de Aether segue estável em todo o perímetro."),
		Game.say.bind("Rádio", "O comandante Akira Zengakuren lembra: somente Kaihōs registrados no SEK podem cruzar os limites da cidade."),
		Game.say.bind("Rádio", "E atenção: há relatos de pragas nos dutos da zona leste. Moradores, vedem ralos e... *chhhhh*"),
		Game.think.bind("Pragas nos dutos. Que ótimo jeito de começar o dia."),
	])


func _espelho() -> void:
	await Game.lines([
		Game.think.bind("Cabelo branco com mechas azul-claras, olhos azuis, pele branca. Chamo atenção aonde vou."),
		Game.think.bind("Mas tudo bem. O Klein chama muito mais atenção quando se trata de ser anormal."),
	])


func _quarto_porta() -> void:
	var generation := Game.runtime.level_gen
	if Game.runtime.is_open("quarto"):
		Game.runtime.close_door("quarto")
		return
	if not Flags.get_flag(cast.ID, "uniforme"):
		await Game.think("Sair de pijama? O capitão me mata.")
		if not cast.active(generation):
			return
		return
	if not Flags.get_flag(cast.ID, "luvas"):
		await Game.think("Esqueci as luvas em cima da cômoda.")
		if not cast.active(generation):
			return
		return
	Game.runtime.open_door("quarto")


func _maquina() -> void:
	var generation := Game.runtime.level_gen
	if Flags.get_flag(cast.ID, "maquina", false):
		await Game.think("Já tirei o que dava dessa máquina.")
		if not cast.active(generation):
			return
		return
	await Game.think("\"Fora de serviço\". Está assim desde antes de eu chegar aqui.")
	if not cast.active(generation):
		return
	var c: int = await Game.choose("O que você faz?", ["Dar um chute de leve", "Deixar quieta"])
	if not cast.active(generation):
		return
	if c == 0:
		Flags.set_flag(cast.ID, "maquina", true)
		Game.runtime.shake(0.25, 0.12)
		await Game.runtime.wait(0.3)
		if not cast.active(generation):
			return
		Game.runtime.give("Chá gelado")
		Game.runtime.float_text(Game.runtime.player.position + Vector3(0, 2.6, 0), "Chá gelado", Color(.7, 1, .8))
		await Game.think("Uma lata de chá gelado. Tecnologia de ponta.")


func _vizinho(i: int) -> void:
	var generation := Game.runtime.level_gen
	match i:
		0:
			await Game.say("Voz abafada", "Se for cobrança, não tem ninguém em casa!")
			if not cast.active(generation):
				return
		1:
			await Game.think("Ninguém atende no 302 faz semanas. Prefiro não pensar no motivo.")
			if not cast.active(generation):
				return
		2:
			await Game.lines([
				Game.say.bind("Voz de criança", "Moço Kaihō! Você vai matar monstro hoje?"),
				Game.say.bind("Tatsuya", "Vou sim. Volta a dormir, baixinho."),
			])


func _elevador() -> void:
	var generation := Game.runtime.level_gen
	if not Flags.get_flag(cast.ID, "uniforme") or not Flags.get_flag(cast.ID, "luvas"):
		await Game.think("Antes eu preciso me arrumar. Uniforme e luvas.")
		if not cast.active(generation):
			return
		return
	await Game.think("Aperto o botão. O elevador range como se estivesse com dor.")
	if not cast.active(generation):
		return
	Game.runtime.open_door("elev_e")
	Game.runtime.open_door("elev_d")
	await Game.runtime.wait(0.8)
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(Game.runtime.player, Game.tile(-3.5, -8), 3.0)
	if not cast.active(generation):
		return
	Game.runtime.close_door("elev_e")
	Game.runtime.close_door("elev_d")
	await Game.runtime.wait(0.6)
	if not cast.active(generation):
		return
	await Game.narrate("Com urgência, desço pelo elevador até chegar à recepção do hotel.")
	if not cast.active(generation):
		return
	await Game.runtime.fade_out(0.5)
	if not cast.active(generation):
		return
	await Game.runtime.goto("recepcao")
