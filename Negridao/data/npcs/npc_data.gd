class_name NPCData extends Resource
## Dados editáveis de um figurante. As ações são validadas recursivamente.

@export var nome: String
@export var sprite: String
## FIX: prov é a arte provisória consultada por load_sprites se a folha dedicada faltar.
@export var prov: String
@export_group("Equipamento individual")
@export var classe_equipamento: String
@export var mochila_inicial: Array[String]
@export var equipado_inicial: Dictionary[String, String]
@export_group("")
@export var latidos: Array[String]
@export var conversa: Array
@export var de_novo: Array

## Verifica os dados tanto da primeira conversa como das visitas seguintes.
func valid() -> bool:
	return not nome.is_empty() and not sprite.is_empty() and DialogueAction.valid(conversa) and DialogueAction.valid(de_novo)
