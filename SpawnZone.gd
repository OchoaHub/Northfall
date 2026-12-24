class_name SpawnZone
extends Node2D

const VALID_COLOR: Color = Color(0.2, 0.85, 0.5)
const INVALID_COLOR: Color = Color(0.92, 0.2, 0.2)
const GHOST_SIZE: Vector2 = Vector2(64.0, 64.0)
const RING_RADIUS: float = 34.0

@export var valid_area: Rect2 = Rect2(40.0, 610.0, 720.0, 400.0)
@export var forbidden_area: Rect2 = Rect2(0.0, 0.0, 800.0, 602.0)

var _card: CardData = null
var _pointer: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0

func _ready() -> void:
	clear()

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()

func contains(point: Vector2) -> bool:
	return valid_area.has_point(point)

func preview(card: CardData, pointer: Vector2) -> void:
	_card = card
	_pointer = pointer
	visible = true
	set_process(true)
	queue_redraw()

func clear() -> void:
	_card = null
	visible = false
	set_process(false)

func _draw() -> void:
	if _card == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 6.0)
	draw_rect(valid_area, Color(VALID_COLOR, 0.14 + 0.08 * pulse))
	draw_rect(valid_area, Color(VALID_COLOR, 0.65 + 0.35 * pulse), false, 5.0)
	draw_rect(forbidden_area, Color(INVALID_COLOR, 0.2))
	if _pointer.y < valid_area.end.y + RING_RADIUS:
		_draw_ghost()

func _draw_ghost() -> void:
	var is_valid: bool = contains(_pointer)
	var color: Color = VALID_COLOR if is_valid else INVALID_COLOR
	draw_circle(_pointer, RING_RADIUS, Color(color, 0.35))
	draw_texture_rect(_card.icon, Rect2(_pointer - GHOST_SIZE * 0.5, GHOST_SIZE), false, Color(1.0, 1.0, 1.0, 0.85))
	draw_arc(_pointer, RING_RADIUS, 0.0, TAU, 48, color, 5.0, true)
	if is_valid:
		return
	var diagonal: Vector2 = Vector2.ONE.normalized() * RING_RADIUS
	draw_line(_pointer - diagonal, _pointer + diagonal, color, 6.0, true)
	var font: Font = ThemeDB.fallback_font
	var text_position: Vector2 = _pointer + Vector2(-100.0, -RING_RADIUS - 12.0)
	draw_string_outline(font, text_position, "INVALID ZONE", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 20, 8, Color(0.1, 0.03, 0.05))
	draw_string(font, text_position, "INVALID ZONE", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 20, Color.WHITE)
