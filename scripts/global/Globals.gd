extends Node

# Количество игроков, настраиваемое в меню (от 2 до 4)
var player_count: int = 2

# Общие очки за всю игру (хранятся здесь, чтобы не стираться между раундами)
var total_scores: Dictionary = {0: 0, 1: 0, 2: 0, 3: 0}

func reset_scores():
	for i in range(4):
		total_scores[i] = 0
