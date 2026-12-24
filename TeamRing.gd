class_name TeamRing
extends Node2D

const PLAYER_RING: Color = Color(0.24, 0.72, 1.0, 0.95)
const ENEMY_RING: Color = Color(0.95, 0.25, 0.25, 0.95)
const SHADOW_COLOR: Color = Color(0.05, 0.09, 0.14, 0.30)

var _ring_color: Color = PLAYER_RING
var _radius_x: float = 17.0
var _radius_y: float = 8.0

func configure(team: int, radius: float) -> void:
	_ring_color = PLAYER_RING if team == Team.PLAYER else ENEMY_RING
	_radius_x = radius
	_radius_y = radius * 0.46
	queue_redraw()

func _draw() -> void:
	var shadow_points: PackedVector2Array = _ellipse_points(_radius_x * 1.12, _radius_y * 1.15, Vector2(0.0, 2.0))
	draw_colored_polygon(shadow_points, SHADOW_COLOR)
	var fill_points: PackedVector2Array = _ellipse_points(_radius_x, _radius_y, Vector2.ZERO)
	draw_colored_polygon(fill_points, Color(_ring_color, 0.26))
	var outline: PackedVector2Array = fill_points.duplicate()
	outline.append(fill_points[0])
	draw_polyline(outline, _ring_color, 2.4, true)

func _ellipse_points(rx: float, ry: float, center: Vector2, segments: int = 32) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in segments:
		var angle: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return pts
