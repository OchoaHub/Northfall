class_name River
extends Node2D

@export var bank_top: float = 478.0
@export var bank_bottom: float = 602.0
@export var bridge_half_width: float = 30.0

@onready var bridges: Array[Node2D] = [$LeftBridge, $RightBridge]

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
