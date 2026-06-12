class_name MatchManager
extends RefCounted

#Настройки раундов: количество карт в каждом раунде
var rounds_config: Array[int] = [1, 1, 2, 3, 4, 4, 3, 2, 1, 1]
var current_round_index: int = 0
var cards_to_deal: int = 1

var total_players: int = 2
var trump_suit: int = -1       #Козырь раунда (0: Hearts, 1: Diamonds, 2: Clubs, 3: Spades)
var sub_trump_suit: int = -1   #Подкозырь текущего круга (задаётся первой картой)

var player_bids: Dictionary = {}  #Cтавка
var player_wins: Dictionary = {}  #Cколько реально съел
var table_cards: Array[Dictionary] = [] #Карты на столе

func _init(players_count: int):
	total_players = players_count
	reset_match()

# Сброс перед совершенно новой игрой
func reset_match():
	current_round_index = 0
	cards_to_deal = rounds_config[0]
	player_bids.clear()
	player_wins.clear()
	table_cards.clear()

# Старт нового раунда
func start_next_round():
	cards_to_deal = rounds_config[current_round_index]
	table_cards.clear()
	player_bids.clear()
	
	for i in range(total_players):
		player_wins[i] = 0
		
	#Cлучайный козырь
	trump_suit = randi() % 4
	sub_trump_suit = -1

#Проверка
func is_bid_allowed(player_id: int, proposed_bid: int) -> bool:
	if proposed_bid > cards_to_deal or proposed_bid < 0:
		return false
		
	if player_id != total_players - 1:
		return true
		
	var total_other_bids = 0
	for id in player_bids.keys():
		if id != player_id:
			if player_bids[id] != -1:
				total_other_bids += player_bids[id]
			
	if total_other_bids + proposed_bid == cards_to_deal:
		return false
		
	return true

func set_player_bid(player_id: int, bid: int) -> bool:
	if is_bid_allowed(player_id, bid):
		player_bids[player_id] = bid
		return true
	return false

func play_card_on_table(player_id: int, card_suit: int, card_rank: int):
	if table_cards.is_empty():
		sub_trump_suit = card_suit
		
	table_cards.append({
		"player_id": player_id,
		"suit": card_suit,
		"rank": card_rank
	})

#Определение победителя круга
func evaluate_trick() -> int:
	if table_cards.is_empty():
		return -1
		
	var winning_card = table_cards[0]
	
	for i in range(1, table_cards.size()):
		var current_card = table_cards[i]
		
		if winning_card["suit"] == trump_suit and current_card["suit"] != trump_suit:
			continue
		if current_card["suit"] == trump_suit and winning_card["suit"] != trump_suit:
			winning_card = current_card
			continue
		if current_card["suit"] == trump_suit and winning_card["suit"] == trump_suit:
			if current_card["rank"] > winning_card["rank"]:
				winning_card = current_card
			continue
			
		if current_card["suit"] == sub_trump_suit:
			if winning_card["suit"] != sub_trump_suit:
				winning_card = current_card
			elif current_card["rank"] > winning_card["rank"]:
				winning_card = current_card
				
	var winner_id = winning_card["player_id"]
	player_wins[winner_id] += 1
	table_cards.clear()        
	sub_trump_suit = -1
	
	return winner_id

#Подсчёт очков в конце раунда
func calculate_round_scores() -> Dictionary:
	var round_gains = {}
	
	for id in range(Globals.player_count):
		var bid = player_bids[id]      
		var tricks = player_wins[id]  
		var points = 0
		
		if tricks == bid:
			if bid == 0:
				points = 5     
			else:
				points = bid * 10
				
		elif tricks < bid:
			points = (bid - tricks) * -10
			
		elif tricks > bid:
			points = tricks
			
		Globals.total_scores[id] += points
		round_gains[id] = points
		
	current_round_index += 1
	
	return round_gains
