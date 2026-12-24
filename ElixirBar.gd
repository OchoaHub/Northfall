class_name ElixirBar
extends Control

const FILL_SPEED: float = 12.0

@onready var bar: ProgressBar = $Bar
@onready var ticks: Control = $Bar/Ticks
@onready var amount_label: Label = $AmountLabel

var _target_amount: float = 0.0

func _ready() -> void:
	bar.max_value = Elixir.MAX_AMOUNT
	ticks.draw.connect(_draw_ticks)

func _process(delta: float) -> void:
	bar.value = lerpf(bar.value, _target_amount, 1.0 - exp(-FILL_SPEED * delta))

func show_amount(amount: float) -> void:
	_target_amount = amount
	amount_label.text = "%d / %d" % [floori(amount), int(Elixir.MAX_AMOUNT)]

func _draw_ticks() -> void:
	var step: float = ticks.size.x / Elixir.MAX_AMOUNT
	for index in range(1, int(Elixir.MAX_AMOUNT)):
		var x: float = step * index
		ticks.draw_line(Vector2(x, 3.0), Vector2(x, ticks.size.y - 3.0), Color(0.05, 0.03, 0.09, 0.55), 2.0)
