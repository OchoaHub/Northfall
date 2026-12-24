class_name Hand
extends Control

signal card_dragged(card: Card, pointer: Vector2)
signal card_dropped(card: Card, pointer: Vector2)
signal drag_ended

@export var deck_cards: Array[CardData] = []

@onready var cards: Array[Card] = [$Card1, $Card2, $Card3, $Card4]
@onready var tooltip: CardTooltip = $CardTooltip
@onready var next_icon: TextureRect = $NextSlot/Icon
@onready var next_cost_label: Label = $NextSlot/CostBadge/CostLabel

var _deck: Deck = null

func _ready() -> void:
	_deck = Deck.new(deck_cards)
	for card in cards:
		card.dragged.connect(_on_card_dragged)
		card.dropped.connect(card_dropped.emit)
		card.drag_ended.connect(drag_ended.emit)
		card.mouse_entered.connect(_on_card_hovered.bind(card))
		card.mouse_exited.connect(tooltip.dismiss)
		card.assign(_deck.draw())
	_show_next()

func cycle(card: Card) -> void:
	var played: CardData = card.data
	card.assign(_deck.draw())
	_deck.recycle(played)
	_show_next()

func cancel_drag() -> void:
	tooltip.dismiss()
	for card in cards:
		card.cancel_drag()

func show_affordable(elixir: Elixir) -> void:
	for card in cards:
		card.set_affordable(elixir.can_afford(card.data.elixir_cost))

func _show_next() -> void:
	var next: CardData = _deck.peek_next()
	next_icon.texture = next.icon
	next_cost_label.text = str(next.elixir_cost)

func _on_card_hovered(card: Card) -> void:
	if not cards.any(func(other: Card) -> bool: return other.dragging):
		tooltip.request(card.data, Vector2(card.get_global_rect().get_center().x, global_position.y))

func _on_card_dragged(card: Card, pointer: Vector2) -> void:
	tooltip.dismiss()
	card.set_face_visible(get_global_rect().has_point(pointer))
	card_dragged.emit(card, pointer)
