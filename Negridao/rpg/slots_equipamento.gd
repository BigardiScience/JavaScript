class_name RpgSlotsEquipamento extends RefCounted
## IDs persistentes de slots, nomes da ficha e camadas do Paper Doll.
## Um novo ID em NOMES é aceito pela mochila, pela ficha, pelos NPCs e pelo save.
const NOMES := {
	"elmo": "Elmo",
	"peitoral": "Peitoral",
	"luvas": "Luvas",
	"calcas": "Calças",
	"pes": "Pés",
	"uma_mao": "Mão direita",
	"duas_maos": "Arma de duas mãos",
	"escudo": "Mão esquerda",
}

## As duas mãos principais compartilham uma única camada de arma. Qualquer
## outro slot usa o próprio ID como nome de camada.
const CAMADAS_COMPARTILHADAS := {"uma_mao": "arma", "duas_maos": "arma"}

## Índices maiores cobrem os menores. O compositor controla a arma conforme
## a direção e eleva rosto, cabelo e elmo durante a guarda.
const ORDEM_CAMADAS := {
	"corpo": 0,
	"cabelo": 1,
	"calcas": 2,
	"pes": 3,
	"peitoral": 4,
	"luvas": 5,
	"escudo": 6,
	"elmo": 7,
}

static func camada(slot: String) -> String:
	return CAMADAS_COMPARTILHADAS.get(slot, slot)
