extends Node
#class_name Deck

@export var card_scene: PackedScene
var cards: Array[Card] = []

func initialize_deck():
	for suit in Card.Suit.size():
		for rank in Card.Rank.size():
			var card: Card = card_scene.instantiate()
			var position = Vector2(35 + suit * 100, 35 + rank * 100)
			
			card.setup(suit, rank, false) 
			
			cards.append(card)
			card.position = position

func shuffle():
	cards.shuffle()

func draw_card() -> Card:
	if cards.is_empty():
		return null
	return cards.pop_back()
