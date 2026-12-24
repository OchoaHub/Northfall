class_name River
extends Node2D

const BANK_EPSILON: float = 0.5
const BRIDGE_MARGIN: float = 2.0

@onready var arena_grid: ArenaGrid = get_tree().get_first_node_in_group("arena_grid")
@onready var water_sprite: Sprite2D = $Water
@onready var left_bridge: Sprite2D = $LeftBridge
@onready var right_bridge: Sprite2D = $RightBridge
@onready var bridges: Array[Node2D] = [$LeftBridge, $RightBridge]

var bank_top: float = 493.5
var bank_bottom: float = 554.5
var bridge_half_width: float = 28.0

func _ready() -> void:
	_align_to_grid()

func _align_to_grid() -> void:
	var board: Rect2 = arena_grid.board_rect()
	var river_top: float = ArenaGrid.BOARD_ORIGIN.y + ArenaGrid.RIVER_ROW_START * ArenaGrid.TILE_SIZE
	var river_bottom: float = ArenaGrid.BOARD_ORIGIN.y + (ArenaGrid.RIVER_ROW_END + 1) * ArenaGrid.TILE_SIZE
	var river_height: float = river_bottom - river_top
	var river_center_y: float = (river_top + river_bottom) * 0.5
	bank_top = river_top - BANK_EPSILON
	bank_bottom = river_bottom + BANK_EPSILON
	bridge_half_width = ArenaGrid.TILE_SIZE - BRIDGE_MARGIN

	var water_size: Vector2 = water_sprite.texture.get_size()
	water_sprite.position = Vector2(board.get_center().x, river_center_y)
	water_sprite.scale = Vector2(board.size.x / water_size.x, (river_height * 1.18) / water_size.y)

	var left_rect: Rect2 = arena_grid.footprint_world_rect(ArenaGrid.LEFT_BRIDGE_RECT)
	var right_rect: Rect2 = arena_grid.footprint_world_rect(ArenaGrid.RIGHT_BRIDGE_RECT)
	var bridge_size: Vector2 = left_bridge.texture.get_size()
	var bridge_scale: Vector2 = Vector2((left_rect.size.x + 6.0) / bridge_size.x, (left_rect.size.y + 16.0) / bridge_size.y)
	left_bridge.position = left_rect.get_center()
	left_bridge.scale = bridge_scale
	right_bridge.position = right_rect.get_center()
	right_bridge.scale = bridge_scale

func next_waypoint(from: Vector2, destination: Vector2) -> Vector2:
	var from_bank: int = _bank_of(from.y)
	var destination_bank: int = _bank_of(destination.y)
	if from_bank == destination_bank and from_bank != 0:
		return destination
	if from_bank == 0:
		return _leave_bridge(from, destination, destination_bank)
	var bridge_x: float = _nearest_bridge_x(destination.x if destination_bank == 0 else from.x)
	var lane_x: float = _clamp_to_bridge(from.x, bridge_x)
	if not is_equal_approx(lane_x, from.x):
		return Vector2(lane_x, _edge_of(from_bank))
	return Vector2(lane_x, _edge_of(-from_bank))

func constrain(previous: Vector2, next: Vector2) -> Vector2:
	if not is_water(next):
		return next
	var previous_bank: int = _bank_of(previous.y)
	if previous_bank == 0:
		return Vector2(_clamp_to_bridge(next.x, _nearest_bridge_x(previous.x)), next.y)
	return Vector2(next.x, _edge_of(previous_bank))

func is_water(point: Vector2) -> bool:
	if _bank_of(point.y) != 0:
		return false
	return absf(point.x - _nearest_bridge_x(point.x)) > bridge_half_width + 0.01

func _leave_bridge(from: Vector2, destination: Vector2, destination_bank: int) -> Vector2:
	var bridge_x: float = _nearest_bridge_x(from.x)
	if destination_bank != 0:
		return Vector2(from.x, _edge_of(destination_bank))
	if is_equal_approx(bridge_x, _nearest_bridge_x(destination.x)):
		return destination
	var middle: float = (bank_top + bank_bottom) * 0.5
	return Vector2(from.x, _edge_of(-1 if from.y < middle else 1))

func _bank_of(y: float) -> int:
	if y <= bank_top:
		return -1
	if y >= bank_bottom:
		return 1
	return 0

func _edge_of(bank: int) -> float:
	return bank_top if bank < 0 else bank_bottom

func _clamp_to_bridge(x: float, bridge_x: float) -> float:
	return clampf(x, bridge_x - bridge_half_width, bridge_x + bridge_half_width)

func _nearest_bridge_x(x: float) -> float:
	var nearest_x: float = bridges[0].global_position.x
	for bridge in bridges:
		if absf(bridge.global_position.x - x) < absf(nearest_x - x):
			nearest_x = bridge.global_position.x
	return nearest_x
