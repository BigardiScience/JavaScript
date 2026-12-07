class_name Chapter01Sonho extends Chapter01Dialogue
## Interações e roteiro para o sonho.

## Inicia o sonho e registra os eventos do cenário.
func start() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.begin()
	await Game.runtime.fade_in(1.5)
	if not cast.active(generation):
		return
	await Game.runtime.card("Capítulo 1", "Parte I: Distopia", 2.0)
	if not cast.active(generation):
		return
	await Game.lines([
		Game.say.bind("Tatsuya", "Está tão... escuro... não consigo ver meu corpo, eu... estou onde?!"),
		Game.narrate.bind("Inesperadamente, em meio à escuridão, surgiu uma luz branca em minha frente que acabou iluminando toda a penumbra."),
	])
	if not cast.active(generation):
		return
	Game.runtime.objective("Siga a luz", Game.tile(5, 1.5))
	Game.runtime.trigger_add(Rect2(0, 7, 11, 2), _sonho_sussurro)
	Game.runtime.trigger_add(Rect2(0, 0, 11, 4.5), _sonho_fim)
	Game.runtime.end()


func _sonho_sussurro() -> void:
	await Game.say("???", "...Tatsu...")


func _sonho_fim() -> void:
	var generation := Game.runtime.level_gen
	Game.runtime.objective("")
	await Game.lines([
		Game.say.bind("Voz feminina", "Tatsu! Venha até sua mãe, querido."),
		Game.say.bind("Tatsuya", "Mãe?! Como diabos você..."),
		Game.say.bind("Voz feminina", "Apenas me encontre, estarei te esperando no..."),
	])
	if not cast.active(generation):
		return
	await Game.runtime.fade_out(0.25, Color.WHITE)
	if not cast.active(generation):
		return
	await Game.say("???", "Acorde, garoto, levanta esse rabo da cama!")
	if not cast.active(generation):
		return
	await Game.runtime.fade_out(0.4)
	if not cast.active(generation):
		return
	await Game.runtime.goto("quarto")
