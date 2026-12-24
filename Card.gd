class_name Card
extends Control

signal dragged(card: Card, pointer: Vector2)
signal dropped(card: Card, pointer: Vector2)
signal drag_ended

const AFFORDABLE_MODULATE: Color = Color.WHITE
const UNAFFORDABLE_MODULATE: Color = Color(0.42, 0.44, 0.52)
const COST_COLOR: Color = Color.WHITE
const UNAFFORDABLE_COST_COLOR: Color = Color(1.0, 0.55, 0.5)
const DRAG_Z_INDEX: int = 10

@onready var face: Control = $Face
@onready var body: Panel = $Face/Body
@onready var icon_rect: TextureRect = $Face/Body/Icon
@onready var name_label: Label = $Face/Body/NameLabel
@onready var squad_label: Label = $Face/SquadLabel
@onready var cost_label: Label = $Face/CostBadge/CostLabel

var data: CardData = null
var dragging: bool = false
var grab_offset: Vector2 = Vector2.ZERO
var home_position: Vector2 = Vector2.ZERO
var _is_affordable: bool = true

func _ready() -> void:
	home_position = position

func assign(card_data: CardData) -> void:
	data = card_data
	icon_rect.texture = data.icon
	name_label.text = data.card_name
	cost_label.text = str(data.elixir_cost)
	squad_label.text = "x%d" % data.squad_size()
	squad_label.visible = data.squad_size() > 1
	tooltip_text = " · ".join([data.role, data.target_type].filter(func(text: String) -> bool: return not text.is_empty()))
	icon_rect.scale = Vector2.ONE * 0.4
	create_tween().tween_property(icon_rect, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_affordable(affordable: bool) -> void:
	_is_affordable = affordable
	body.modulate = AFFORDABLE_MODULATE if affordable else UNAFFORDABLE_MODULATE
	cost_label.self_modulate = COST_COLOR if affordable else UNAFFORDABLE_COST_COLOR

func set_face_visible(is_face_visible: bool) -> void:
	face.visible = is_face_visible

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _is_affordable:
			_begin_drag()

func _input(event: InputEvent) -> void:
	if not dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		dropped.emit(self, get_global_mouse_position())
		_end_drag()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			global_position = get_global_mouse_position() - grab_offset
			dragged.emit(self, get_global_mouse_position())
		else:
			_end_drag()

func _begin_drag() -> void:
	dragging = true
	grab_offset = get_global_mouse_position() - global_position
	z_index = DRAG_Z_INDEX
	dragged.emit(self, get_global_mouse_position())

func _end_drag() -> void:
	dragging = false
	z_index = 0
	position = home_position
	set_face_visible(true)
	drag_ended.emit()
