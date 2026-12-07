class_name GameState extends Node
## Ponto de acesso ao motor da cena ativa e à interface de direção narrativa.

var runtime: GameRuntime

## Liga a cena principal enquanto ela está na árvore.
func attach(scene: GameRuntime) -> void:
	assert(is_instance_valid(scene))
	runtime = scene

## Desliga apenas a cena que registrou a ligação.
func detach(scene: GameRuntime) -> void:
	if runtime == scene:
		runtime = null

## Verifica se a continuação ainda pertence ao nível em exibição.
func active(generation: int) -> bool:
	return is_instance_valid(runtime) and runtime.is_inside_tree() and runtime.level_gen == generation

## Exibe uma fala e aguarda o avanço do jogador.
func say(speaker: String, text: String) -> void:
	await runtime.say(speaker, text)

## Exibe um pensamento de Tatsuya.
func think(text: String) -> void:
	await runtime.think(text)

## Exibe a voz do narrador.
func narrate(text: String) -> void:
	await runtime.narrate(text)

## Apresenta as opções na ordem narrativa.
func choose(question: String, options: Array) -> int:
	return await runtime.choose(question, options)

## Traduz coordenadas de ladrilho (x, z) e altura para espaço do mundo.
func tile(x: float, z: float, height: float = 0.0) -> Vector3:
	# FIX: at sempre recebeu x, z, altura; conserva o deslocamento de meio bloco.
	return runtime.at(x, z, height)

## Encadeia falas e interrompe a sequência se o jogador trocar de nível.
func lines(sequence: Array[Callable]) -> void:
	var generation := runtime.level_gen
	for line: Callable in sequence:
		if not active(generation) or not line.is_valid():
			return
		await line.call()
