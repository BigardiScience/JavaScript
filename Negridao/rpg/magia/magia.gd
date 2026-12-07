class_name RpgMagia extends RefCounted
## Magia arcana de Tormenta20 (classe base). Cada magia herda desta classe e define o
## que o livro diz (círculo, escola, custo, dano, resistência, aprimoramento) e como ela
## aparece em jogo (carga, voo, impacto e tremor de câmera, em estilo anime exagerado).
##
## Regras do livro aplicadas aqui:
## - Custo por círculo: 1º = 1 PM, 2º = 3, 3º = 6, 4º = 10, 5º = 15.
## - Aprimoramentos cumulativos ("aumenta"): pagar o custo de novo acumula o efeito.
## - Limite de gasto: o total de PM de uma magia não passa do nível do conjurador.
## - Resistência: CD = 10 + metade do nível + atributo-chave do caminho.

const CUSTO_POR_CIRCULO := {1: 1, 2: 3, 3: 6, 4: 10, 5: 15}


## Fornece o identificador persistido nas regras.
func id() -> String:
	return ""


## Fornece o nome exibido da definição.
func nome() -> String:
	return ""


## Indica o círculo necessário à conjuração.
func circulo() -> int:
	return 1


## Abjuração, Adivinhação, Convocação, Encantamento, Evocação, Ilusão, Necromancia, Transmutação.
func escola() -> String:
	return "Evocação"


## Tipo de dano (fogo, frio, eletricidade, ácido, essência...). Vazio = não causa dano.
func elemento() -> String:
	return ""


## Define a cor dos efeitos visuais.
func cor() -> Color:
	return Color(0.7, 0.85, 1.0)


## Retorna a expressão de dados de dano.
func dados_de_dano() -> String:
	return ""


## Resistência do alvo: "" (nenhuma), "reflexos_metade", "fortitude_anula"...
func resistencia() -> String:
	return ""


## Aprimoramento cumulativo: {"custo": PM, "dados": dados extras por aplicação}. Vazio = nenhum.
func aprimoramento() -> Dictionary:
	return {}


## Tempo de conjuração até o efeito (preparo, recuperação).
func tempos() -> Vector2:
	return Vector2(0.30, 0.30)


## Tremor de câmera no efeito (duração, amplitude). Zero = nenhum.
func tremor() -> Vector2:
	return Vector2.ZERO


## Retorna o custo em PM antes dos aprimoramentos.
func custo_base() -> int:
	return int(CUSTO_POR_CIRCULO.get(circulo(), 1))


## Custo total com `aprimoramentos` aplicações do aprimoramento.
func custo(aprimoramentos: int = 0) -> int:
	return custo_base() + int(aprimoramento().get("custo", 0)) * maxi(0, aprimoramentos)


## Quantas aplicações de aprimoramento cabem no limite de gasto (nível) e na mana.
func aprimoramentos_possiveis(nivel: int, mana: float) -> int:
	var passo: int = int(aprimoramento().get("custo", 0))
	if passo <= 0:
		return 0
	var teto: int = mini(nivel, int(mana))
	return maxi(0, (teto - custo_base()) / passo)


## Dados de dano com os aprimoramentos (ex.: Bola de Fogo 6d6 + 2d6 por +2 PM).
func dados_totais(aprimoramentos: int) -> String:
	var base: String = dados_de_dano()
	if base.is_empty():
		return ""
	var partes: PackedStringArray = base.split("d")
	var qtd: int = int(partes[0])
	var extra: String = str(aprimoramento().get("dados", ""))
	if not extra.is_empty() and extra.split("d")[1] == partes[1]:
		qtd += int(extra.split("d")[0]) * aprimoramentos
	return "%dd%s" % [qtd, partes[1]]


## Efeitos visuais da carga (círculo mágico, partículas). `ctrl` é o controller do RPG.
func efeitos_carga(ctrl: Node) -> void:
	ctrl.alerta(ctrl.m.player.position, 1.3, cor(), tempos().x)
	ctrl.particulas(ctrl.m.player.position + Vector3(0, 0.2, 0), cor(), 18, {"vida": tempos().x + 0.2, "vel": Vector2(0.5, 1.8), "gravidade": 2.5, "espalhar": 0.9, "tamanho": 0.06})


## Efeito da magia. `contexto` traz nivel, cd, aprimoramentos e atributo.
func executar(_ctrl: Node, _contexto: Dictionary) -> void:
	pass


## Aplica dano com a resistência do livro (Reflexos reduz à metade etc.).
func causar_dano(ctrl: Node, alvo: Actor, contexto: Dictionary, fator: float = 1.0) -> void:
	var dados: String = dados_totais(int(contexto.get("aprimoramentos", 0)))
	if dados.is_empty() or alvo == null or alvo.dead:
		return
	var dano: float = float(ctrl.rules.rolar(dados)) * fator
	if resistencia() == "reflexos_metade" and ctrl.resiste(alvo, int(contexto["cd"])):
		dano *= 0.5
	ctrl.ferir_magia(alvo, maxf(1.0, round(dano)), elemento(), cor())


## Aplica o tremor da magia à câmera.
func sacudir(ctrl: Node) -> void:
	var t: Vector2 = tremor()
	if t != Vector2.ZERO:
		ctrl.m.shake(t.x, t.y)
