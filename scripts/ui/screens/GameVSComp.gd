extends Node2D

@onready var deck: Node = $Deck
@onready var screen_score: Label = $Score
@onready var player_dropzone: DropZone = $Player_DropZone
@onready var enemy_dropzone: DropZone = $Enemy_DropZone

@export var hand_scene: PackedScene = preload("res://scenes/Hand.tscn")
var match_manager: MatchManager
var hands: Array = [] 
var player_hand: Node 

var current_turn_player_id: int = 0
var dealer_player_id: int = 0
var cards_played_this_trick: int = 0

var is_bidding_time: bool = true 

func _ready() -> void:
	print("Игровой стол запущен! Игроков: ", Globals.player_count)
	match_manager = MatchManager.new(Globals.player_count)
	dealer_player_id = randi() % Globals.player_count
	deck.initialize_deck()
	start_new_round()

func start_new_round():
	is_bidding_time = true
	
	match_manager.start_next_round()
	
	var suits_names = ["Черви", "Бубны", "Крести", "Пики"]
	screen_score.text = "Козырь: %s\nСчёт:\n" % suits_names[match_manager.trump_suit]
	for id in range(Globals.player_count):
		screen_score.text += "Игрок %d: %d очков\n" % [id, Globals.total_scores[id]]
	
	deck.shuffle()
	
	for h in hands:
		if is_instance_valid(h):
			if "hand_cards" in h:
				for card in h.hand_cards:
					if is_instance_valid(card):
						card.queue_free()
				h.hand_cards.clear()
			
			for child in h.get_children():
				child.queue_free()
				
			h.queue_free()
	hands.clear()
	
	for child in get_children():
		if child.has_meta("played_on_table") or child.has_method("update_visuals"):
			child.queue_free()
			
	await get_tree().process_frame
	
	for i in range(Globals.player_count):
		var new_hand = hand_scene.instantiate()
		add_child(new_hand)
		hands.append(new_hand)
		
		if i == 0:
			player_hand = new_hand
			player_hand.hand_position = Vector2(400, 550)
			player_hand.is_player_hand = true
			
			for c in range(match_manager.cards_to_deal):
				var card = deck.draw_card()
				if card:
					card.is_player_card = true
					player_hand.add_card(card, c, true, player_dropzone)
					if card.has_method("update_visuals"):
						card.update_visuals()
		else:
			new_hand.hand_position = Vector2(400, 100 + (i - 1) * 150)
			new_hand.is_player_hand = false
			
			for c in range(match_manager.cards_to_deal):
				var card = deck.draw_card()
				if card:
					card.is_player_card = false
					new_hand.add_card(card, c, false, enemy_dropzone)
					if card.has_method("update_visuals"):
						card.update_visuals()
				
	run_bidding_phase()

func run_bidding_phase():
	print("--- Начало фазы ставок ---")
	
	for id in range(Globals.player_count):
		match_manager.player_bids[id] = -1 
		
	var current_bidder = (dealer_player_id + 1) % Globals.player_count
	
	for step in range(Globals.player_count):
		if current_bidder == 0:
			create_bid_ui_buttons()
			return 
		else:
			var bot_bid = randi() % (match_manager.cards_to_deal + 1)
			var is_last_bidder = (step == Globals.player_count - 1)
			
			var current_total_bids = 0
			for id in range(Globals.player_count):
				if match_manager.player_bids[id] != -1:
					current_total_bids += match_manager.player_bids[id]
			
			while (not match_manager.is_bid_allowed(current_bidder, bot_bid)) or (is_last_bidder and (current_total_bids + bot_bid == match_manager.cards_to_deal)):
				bot_bid = randi() % (match_manager.cards_to_deal + 1)
				
			match_manager.set_player_bid(current_bidder, bot_bid)
			print("Бот ", current_bidder, " поставил: ", bot_bid)
			
		current_bidder = (current_bidder + 1) % Globals.player_count

	start_card_playing()

func create_bid_ui_buttons():
	if has_node("BiddingUI"):
		get_node("BiddingUI").queue_free()
		
	var hbox = HBoxContainer.new()
	hbox.name = "BiddingUI"
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.position = Vector2(700, 460)
	add_child(hbox)
	
	var total_previous_bids = 0
	for i in range(1, Globals.player_count):
		if match_manager.player_bids[i] != -1:
			total_previous_bids += match_manager.player_bids[i]
	
	for amount in range(match_manager.cards_to_deal + 1):
		var btn = Button.new()
		btn.text = "Ставка: %d" % amount
		btn.custom_minimum_size = Vector2(100, 50)
		
		var is_last_bidder = (dealer_player_id == 0)
		var is_forbidden_sum = (total_previous_bids + amount == match_manager.cards_to_deal)
		
		if not match_manager.is_bid_allowed(0, amount) or (is_last_bidder and is_forbidden_sum):
			btn.disabled = true
			btn.text += " (Блок)"
			btn.modulate = Color(0.6, 0.6, 0.6, 0.7)
			
		btn.pressed.connect(func(): _on_player_bid_selected(amount))
		hbox.add_child(btn)

func _on_player_bid_selected(chosen_bid: int):
	var success = match_manager.set_player_bid(0, chosen_bid)
	if not success: return
	
	print("Вы сделали ставку: ", chosen_bid)
	
	var bidding_ui = get_node_or_null("BiddingUI")
	if bidding_ui:
		bidding_ui.queue_free()
		
	var current_bidder = 1
	while match_manager.player_bids[current_bidder] == -1:
		var current_total_bids = 0
		for id in range(Globals.player_count):
			if match_manager.player_bids[id] != -1:
				current_total_bids += match_manager.player_bids[id]
				
		var bot_bid = randi() % (match_manager.cards_to_deal + 1)
		var is_last_bidder = (current_bidder == dealer_player_id)
		
		while (not match_manager.is_bid_allowed(current_bidder, bot_bid)) or (is_last_bidder and (current_total_bids + bot_bid == match_manager.cards_to_deal)):
			bot_bid = randi() % (match_manager.cards_to_deal + 1)
			
		match_manager.set_player_bid(current_bidder, bot_bid)
		print("Бот ", current_bidder, " поставил (после игрока): ", bot_bid)
		current_bidder = (current_bidder + 1) % Globals.player_count
	
	is_bidding_time = false
	start_card_playing()

func start_card_playing():
	current_turn_player_id = (dealer_player_id + 1) % Globals.player_count
	cards_played_this_trick = 0
	check_next_turn()

func check_next_turn():
	if cards_played_this_trick == Globals.player_count:
		evaluate_trick_end()
		return
		
	if current_turn_player_id == 0:
		print("Ваш ход! Перетащите карту в зону.")
	else:
		var timer = get_tree().create_timer(1.0)
		await timer.timeout
		bot_make_turn(current_turn_player_id)

func bot_make_turn(bot_id: int):
	var bot_hand = hands[bot_id]
	if bot_hand.hand_cards.is_empty(): return
	
	var chosen_card: Card = bot_hand.hand_cards[0]
	
	if not match_manager.table_cards.is_empty():
		var required_suit = match_manager.sub_trump_suit
		var has_required_suit = false
		var has_trump = false
		var trump_card: Card = null
		
		for card in bot_hand.hand_cards:
			if card.suit == required_suit:
				chosen_card = card
				has_required_suit = true
				break
			if card.suit == match_manager.trump_suit:
				has_trump = true
				trump_card = card
				
		if not has_required_suit and has_trump:
			chosen_card = trump_card
			
	chosen_card.global_position = enemy_dropzone.global_position
	chosen_card.flip_face_up()
	chosen_card.set_meta("played_on_table", true)
	
	match_manager.play_card_on_table(bot_id, chosen_card.suit, chosen_card.rank)
	bot_hand.remove_card(chosen_card)
	
	cards_played_this_trick += 1
	current_turn_player_id = (current_turn_player_id + 1) % Globals.player_count
	check_next_turn()

func _on_player_card_played(card: Card):
	if is_bidding_time:
		print("Нельзя ходить! Сначала выберите вашу ставку.")
		card.global_position = card.initial_position
		return

	if not match_manager.table_cards.is_empty():
		var required_suit = match_manager.sub_trump_suit
		var has_required_suit = false
		var has_trump = false
		for c in player_hand.hand_cards:
			if c.suit == required_suit: has_required_suit = true
			if c.suit == match_manager.trump_suit: has_trump = true
			
		if has_required_suit and card.suit != required_suit:
			print("Нельзя так ходить! Вы обязаны ходить в масть подкозыря.")
			card.global_position = card.initial_position
			return
		elif not has_required_suit and has_trump and card.suit != match_manager.trump_suit:
			print("Масти подкозыря нет! Вы обязаны ходить козырем.")
			card.global_position = card.initial_position
			return

	card.global_position = player_dropzone.global_position
	card.set_meta("played_on_table", true)
	
	match_manager.play_card_on_table(0, card.suit, card.rank)
	player_hand.remove_card(card)
	
	cards_played_this_trick += 1
	current_turn_player_id = (current_turn_player_id + 1) % Globals.player_count
	check_next_turn()

func evaluate_trick_end():
	var timer = get_tree().create_timer(1.5)
	await timer.timeout
	
	var winner_id = match_manager.evaluate_trick()
	print("Круг завершен! Победитель круга: Игрок ", winner_id)
	
	for child in get_children():
		if child.has_meta("played_on_table"):
			child.queue_free()
			
	current_turn_player_id = winner_id
	cards_played_this_trick = 0
	
	if player_hand.hand_cards.is_empty():
		end_current_round()
	else:
		check_next_turn()

func end_current_round():
	print("--- Раунд окончен! Подсчет очков ---")
	var gains = match_manager.calculate_round_scores()
	
	for id in gains:
		print("Игрок %d получил: %d за раунд (Всего: %d)" % [id, gains[id], Globals.total_scores[id]])
		
	dealer_player_id = (dealer_player_id + 1) % Globals.player_count
	
	if match_manager.current_round_index >= match_manager.rounds_config.size():
		print("ИГРА ПОЛНОСТЬЮ ЗАВЕРШЕНА!")
		screen_score.text = "ИГРА ОКОНЧЕНА!\nПобедитель определен в консоли."
	else:
		start_new_round()

func _on_back_to_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
