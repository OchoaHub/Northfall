class_name EnemySpawner
extends Node

signal spawn_requested(card: CardData, spawn_position: Vector2)

const LANES: Array[float] = [200.0, 600.0]
const LANE_SPREAD: float = 50.0
const SPAWN_TOP: float = 340.0
const SPAWN_BOTTOM: float = 440.0

@export var cards: Array[CardData] = []
@export var valid_area: Rect2 = Rect2(40.0, 60.0, 720.0, 400.0)
@export var initial_delay: float = 2.5
@export var interval: float = 4.0

var _time_left: float = 0.0

func _ready() -> void:
	_time_left = initial_delay

func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = interval
		spawn_requested.emit(cards.pick_random(), _pick_position())

func _pick_position() -> Vector2:
	var x: float = LANES.pick_random() + randf_range(-LANE_SPREAD, LANE_SPREAD)
	return Vector2(x, randf_range(SPAWN_TOP, SPAWN_BOTTOM))
