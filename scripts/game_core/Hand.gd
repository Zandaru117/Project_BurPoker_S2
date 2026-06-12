extends Node

var hand_cards: Array = []
var is_player_hand: bool = false
var hand_position: Vector2 = Vector2.ZERO

func add_card(card: Node, index: int, is_player: bool, zone: Area2D):
	hand_cards.append(card)
	
	add_child(card)
	
	card.position = Vector2(hand_position.x + 60 * index, hand_position.y)
	card.initial_position = card.position
	card.is_player_card = is_player
	card.dropzone = zone
	
	card.start_z_index = index
	card.z_index = index
	
	if is_player and get_parent().has_method("_on_player_card_played"):
		# Проверяем, не подключен ли сигнал уже, чтобы избежать дублирования
		if not card.card_dropped_on_table.is_connected(get_parent()._on_player_card_played):
			card.card_dropped_on_table.connect(get_parent()._on_player_card_played)

func remove_card(card: Node):
	hand_cards.erase(card)
	for i in range(hand_cards.size()):
		if is_instance_valid(hand_cards[i]):
			hand_cards[i].start_z_index = i
			hand_cards[i].z_index = i

func clear_hand():
	for card in hand_cards:
		if is_instance_valid(card):
			card.queue_free()
	hand_cards.clear()
