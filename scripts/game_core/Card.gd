extends Area2D
class_name Card

signal card_dropped_on_table(card_node: Card)

enum Suit { HEARTS, DIAMONDS, CLUBS, SPADES }
enum Rank { SIX, SEVEN, EIGHT, NINE, TEN, JACK, QUEEN, KING, ACE }

var suit: Suit
var rank: Rank
var is_player_card: bool = false
var initial_position: Vector2
var start_z_index: int = 0
var dropzone: Area2D = null

var back_texture: Texture2D = load("res://assets/cards/card_back.png")
var main_texture: Texture2D

# Флаги для Drag-and-Drop
var is_dragging := false
var drag_offset := Vector2.ZERO
static var active_card: Card = null

@onready var sprite: Sprite2D = $Sprite2D

func setup(new_suit: Suit, new_rank: Rank, is_player: bool):
	suit = new_suit
	rank = new_rank
	is_player_card = is_player

func _ready() -> void:
	load_card_texture()

func load_card_texture():
	var suit_name = Suit.keys()[suit].to_lower()
	var rank_name = Rank.keys()[rank].to_lower()
	var texture_path = "res://assets/cards/card_%s_%s.png" % [suit_name, rank_name]
	
	main_texture = load(texture_path)
	update_visuals()

func update_visuals():
	if is_player_card:
		sprite.texture = main_texture
	else:
		sprite.texture = back_texture

func flip_face_up():
	sprite.texture = main_texture

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and is_player_card:
		if event.pressed:
			if active_card != null: return
			is_dragging = true
			drag_offset = global_position - get_global_mouse_position()
			z_index = 1000
			active_card = self

func _unhandled_input(event: InputEvent):
	if is_dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		stop_drag()

func _process(_delta: float) -> void:
	if is_dragging:
		global_position = get_global_mouse_position() + drag_offset

func stop_drag():
	is_dragging = false
	z_index = start_z_index
	active_card = null
	
	if dropzone and dropzone.get("mouse_inside") == true:
		card_dropped_on_table.emit(self)
	else:
		# Если мимо дропзоны — возвращаем карту обратно в руку
		global_position = initial_position
