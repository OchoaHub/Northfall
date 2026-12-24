class_name Elixir
extends Node

signal changed(amount: float)

const MAX_AMOUNT: float = 10.0

@export var starting_amount: float = 5.0
@export var regen_per_second: float = 0.8

var amount: float = 0.0

func _ready() -> void:
	amount = starting_amount

func _process(delta: float) -> void:
	if amount < MAX_AMOUNT:
		_set_amount(amount + regen_per_second * delta)

func can_afford(cost: int) -> bool:
	return amount >= float(cost)

func spend(cost: int) -> void:
	_set_amount(amount - float(cost))

func _set_amount(value: float) -> void:
	amount = clampf(value, 0.0, MAX_AMOUNT)
	changed.emit(amount)
