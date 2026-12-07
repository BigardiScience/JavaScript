class_name Chapter01Recepcao extends Chapter01Dialogue
## Interações e roteiro para a recepção do hotel.

## Inicia a recepção do hotel e registra os eventos do cenário.
func start() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.begin()
	await Game.runtime.fade_in(0.6)
	if not cast.active(generation):
		return
	await Game.narrate("Hotel Chinzanso. Antes da Negridão, um belo hotel lotado de clientes ansiosos por um quarto. Hoje, seus tons avermelhados perderam a cor, e a recepção está lotada de alas médicas, com enfermeiras e enfermeiros ansiosos para que seus pacientes não morram.")
	if not cast.active(generation):
		return
	Game.runtime.objective("Atravesse a recepção", Game.tile(9, 3.5))
	Game.runtime.trigger_add(Rect2(3, 0, 3, 13), _liz_chega)
	Game.runtime.end()


func _liz_chega() -> void:
	var generation := Game.runtime.level_gen
	await Game.runtime.walk_to(cast.liz, Game.runtime.player.position + Vector3(1.0, 0, 0.3), 3.0)
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.liz, Game.runtime.player.position)
	Game.runtime.face_to(Game.runtime.player, cast.liz.position)
	await Game.lines([
		Game.narrate.bind("Eu ainda estava com sono, caminhando o mais rápido possível entre as macas, até que alguém toca meu ombro."),
		Game.say.bind("Liz", "Bom dia, Tatsuya. Siga-me, que sua equipe está te esperando junto com seu capitão."),
		Game.narrate.bind("Liz era responsável por cuidar de todo o hotel, das partes administrativas até manter a ordem geral no local."),
		Game.say.bind("Liz", "Pelo visto, o Hajimi acordou com o cu virado hoje."),
		Game.say.bind("Tatsuya", "Bom dia. É bem anormal te ver falando esses palavrões, se continuar assim vão acabar te depenando hahahaha"),
		Game.say.bind("Liz", "Vá pro inferno! Essa semana está sendo muito corrida, os remédios estão acabando e as compressas de Calêndula que vocês coletaram semana passada já acabaram."),
		Game.say.bind("Liz", "Informei o Hajimi ontem à noite sobre isso, e ele respondeu que iam sair pra procurar hoje, e desde que ele acordou, ele tá insuportável."),
	])
	if not cast.active(generation):
		return
	Game.runtime.objective("Siga a Liz até a sala de reunião", cast.liz)
	_liz_anda()


func _liz_anda() -> void:
	var generation := Game.runtime.level_gen
	await Game.runtime.walk_to(cast.liz, Game.tile(9, 3.6), 2.2)
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.liz, Game.tile(13, 3.4), 2.2)
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.liz, Game.tile(13, 0.6), 2.2)
	if not cast.active(generation):
		return
	if is_instance_valid(cast.liz):
		cast.liz.face = PI
		# FIX: habilita Sadie somente quando Liz chega ao destino.
		Game.runtime.trigger_add(Rect2(11.5, -1, 4, 3.6), _sadie)


func _sadie() -> void:
	var generation := Game.runtime.level_gen
	# FIX: o registro do gatilho na chegada elimina a espera por polling.
	if not is_instance_valid(cast.liz):
		return
	await Game.runtime.walk_to(Game.runtime.player, cast.liz.position + Vector3(0, 0, 1.1), 3.0)
	if not cast.active(generation):
		return
	await Game.say("Tatsuya", "Que se dane, só quero resolver isso logo. Mas se isso servir como tranquilização... eu trago o dobro de antes, eu prome... Ai!")
	if not cast.active(generation):
		return
	Game.runtime.shake(0.2, 0.1)
	await Game.narrate("Liz parou bruscamente e acabei esbarrando nela. Mas não era só por termos chegado na sala de reunião.")
	if not cast.active(generation):
		return
	Game.runtime.face_to(cast.liz, Game.runtime.player.position)
	await Game.lines([
		Game.narrate.bind("A feição de Liz endureceu. Seus olhos verdes perderam o brilho, e seus lábios se contorceram de rancor."),
		Game.say.bind("Liz", "Semana passada você prometeu trazer um ursinho pra Sadie, você deu esperança pra ela, ela realmente ficou esperando que você traria aquela merda, e você não trouxe! Ela morreu esperando por você!"),
		Game.narrate.bind("Nesse momento, eu me senti a pior pessoa do mundo. Não tinha nada a dizer, afinal, ela estava certa."),
		Game.narrate.bind("A única coisa que sentia no direito de fazer era ficar cabisbaixo e encarar a realidade: neste mundo não existem heróis, apenas sobreviventes. Sadie era a sua irmãzinha."),
	])
	if not cast.active(generation):
		return
	await Game.runtime.walk_to(cast.liz, Game.tile(13, -0.6), 2.0)
	if not cast.active(generation):
		return
	cast.liz.visible = false
	await Game.narrate("Ouvi apenas a batida da porta atrás de mim. Liz já se fora.")
	if not cast.active(generation):
		return
	Game.runtime.objective("Entre na sala de reunião", Game.tile(13, -0.4))
	Game.runtime.interact_add(Game.tile(13, 0.2), "Entrar na sala de reunião", _entra_reuniao, true, 1.4)


func _entra_reuniao() -> void:
	var generation := Game.runtime.level_gen
	await Game.runtime.fade_out(0.4)
	if not cast.active(generation):
		return
	await Game.runtime.goto("reuniao")
