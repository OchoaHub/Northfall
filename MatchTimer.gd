class_name MatchTimer
extends Panel

signal expired

const NORMAL_TEXT_COLOR: Color = Color(0.95, 0.97, 1.0)
const URGENT_TEXT_COLOR: Color = Color(1.0, 0.36, 0.32)
const NORMAL_BORDER_COLOR: Color = Color(0.79, 0.6, 0.24)
const URGENT_BORDER_COLOR: Color = Color(0.95, 0.32, 0.28)
const PULSE_AMPLITUDE: float = 0.05
const PULSE_FREQUENCY: float = 2.0

@export var duration_seconds: float = 180.0
@export var urgent_threshold: float = 30.0

@onready var time_label: Label = $TimeLabel

var time_left: float = 0.0
var _panel_style: StyleBoxFlat = null
var _is_urgent: bool = false

func _ready() -> void:
	pivot_offset = size * 0.5
	_panel_style = (get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	add_theme_stylebox_override("panel", _panel_style)
	reset()

func reset() -> void:
	time_left = duration_seconds
	_is_urgent = false
	scale = Vector2.ONE
	_apply_style(false)
	_update_display()
	set_process(true)

func _process(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	_update_display()
	var urgent: bool = time_left > 0.0 and time_left <= urgent_threshold
	if urgent != _is_urgent:
		_is_urgent = urgent
		_apply_style(urgent)
	if urgent:
		scale = Vector2.ONE * (1.0 + PULSE_AMPLITUDE * absf(sin(time_left * PI * PULSE_FREQUENCY)))
	else:
		scale = Vector2.ONE
	if time_left <= 0.0:
		set_process(false)
		expired.emit()

func _update_display() -> void:
	var total_seconds: int = ceili(time_left)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	time_label.text = "%d:%02d" % [minutes, seconds]

func _apply_style(urgent: bool) -> void:
	time_label.add_theme_color_override("font_color", URGENT_TEXT_COLOR if urgent else NORMAL_TEXT_COLOR)
	_panel_style.border_color = URGENT_BORDER_COLOR if urgent else NORMAL_BORDER_COLOR
