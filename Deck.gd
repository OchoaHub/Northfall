class_name Deck
extends RefCounted

var _queue: Array[CardData] = []

func _init(cards: Array[CardData]) -> void:
	_queue = cards.duplicate()
	_queue.shuffle()

func peek_next() -> CardData:
	return _queue.front()

func draw() -> CardData:
	return _queue.pop_front()

func recycle(card: CardData) -> void:
	_queue.push_back(card)
