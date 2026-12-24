class_name UnitMotion
extends Node2D

const STRIDES_PER_SECOND: float = 2.6
const SETTLE_SPEED: float = 8.0
const LUNGE_OUT_TIME: float = 0.07
const LUNGE_BACK_TIME: float = 0.18

@onready var figure: Sprite2D = $Figure

var is_walking: bool = false
var speed_scale: float = 1.0

var _bob_height: float = 0.0
var _tilt: float = 0.0
var _lunge_distance: float = 0.0
var _phase: float = 0.0
var _walk_weight: float = 0.0
var _rest_position: Vector2 = Vector2.ZERO
var _lunge_tween: Tween = null

func _ready() -> void:
	_rest_position = figure.position

func setup(card: CardData, starting_phase: float, walk_speed_scale: float) -> void:
	_bob_height = card.walk_bob_height
	_tilt = deg_to_rad(card.walk_tilt_degrees)
	_lunge_distance = card.lunge_distance
	_phase = starting_phase
	speed_scale = walk_speed_scale

func _process(delta: float) -> void:
	_walk_weight = move_toward(_walk_weight, 1.0 if is_walking else 0.0, SETTLE_SPEED * delta)
	_phase = fposmod(_phase + TAU * STRIDES_PER_SECOND * speed_scale * delta, TAU)
	figure.position = _rest_position + Vector2.UP * absf(sin(_phase)) * _bob_height * _walk_weight
	figure.rotation = sin(_phase) * _tilt * _walk_weight

func lunge(direction: Vector2) -> void:
	if _lunge_distance <= 0.0:
		return
	if _lunge_tween != null:
		_lunge_tween.kill()
	_lunge_tween = create_tween()
	_lunge_tween.tween_property(self, "position", direction * _lunge_distance, LUNGE_OUT_TIME).set_ease(Tween.EASE_OUT)
	_lunge_tween.tween_property(self, "position", Vector2.ZERO, LUNGE_BACK_TIME).set_trans(Tween.TRANS_SINE)
