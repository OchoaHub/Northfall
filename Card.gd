extends Control

const AFFORDABLE_MODULATE: Color = Color(1.0, 1.0, 1.0, 1.0)
const UNAFFORDABLE_MODULATE: Color = Color(0.45, 0.45, 0.52, 0.75)

@export var unit_scene: PackedScene
@export var card_name: String = "Knight"
@export var elixir_cost: int = 3
@export var unit_health: int = 120
@export var unit_damage: int = 18
@export var unit_speed: float = 140.0
@export var unit_attack_range: float = 36.0
@export var unit_attack_cooldown: float = 0.9
@export var unit_visual_scale: float = 1.0
@export var card_tint: Color = Color(1.0, 1.0, 1.0, 1.0)

@onready var icon_rect: TextureRect = $TextureRect
@onready var name_label: Label = $NameLabel
@onready var cost_label: Label = $CostLabel

var dragging: bool = false
var grab_offset: Vector2 = Vector2.ZERO
var home_position: Vector2 = Vector2.ZERO
var home_z_index: int = 0
var _is_affordable: bool = true

func _ready() -> void:
	home_position = position
	home_z_index = z_index
	name_label.text = card_name
	cost_label.text = str(elixir_cost)
	icon_rect.modulate = card_tint

func set_affordable(affordable: bool) -> void:
	_is_affordable = affordable
	modulate = AFFORDABLE_MODULATE if affordable else UNAFFORDABLE_MODULATE
	if not affordable and dragging:
		_end_drag()

func get_unit_stats() -> Dictionary:
	return {
		"unit_name": card_name,
		"max_health": unit_health,
		"damage": unit_damage,
		"speed": unit_speed,
		"attack_range": unit_attack_range,
		"attack_cooldown": unit_attack_cooldown,
		"visual_scale": unit_visual_scale,
	}

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _is_affordable and unit_scene != null:
			_begin_drag()

func _input(event: InputEvent) -> void:
	if not dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_attempt_drop()
		_end_drag()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			global_position = get_global_mouse_position() - grab_offset
		else:
			_end_drag()

func _begin_drag() -> void:
	dragging = true
	grab_offset = get_global_mouse_position() - global_position
	z_index = 100

func _end_drag() -> void:
	dragging = false
	z_index = home_z_index
	position = home_position

func _attempt_drop() -> void:
	var arena := get_tree().get_first_node_in_group("arena")
	if arena == null or not arena.has_method("try_play_card"):
		return
	arena.try_play_card(self, get_global_mouse_position())
