class_name RootSnareVisual
extends Node2D

const ROOT_DARK: Color = Color(0.28, 0.19, 0.10, 0.95)
const ROOT_LIGHT: Color = Color(0.46, 0.32, 0.16, 0.95)
const RUNE_GLOW: Color = Color(0.22, 0.92, 0.62, 0.85)

var _radius: float = 20.0
var _pulse: float = 0.0

func configure(radius: float) -> void:
	_radius = radius
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta * 6.0
	queue_redraw()

func _draw() -> void:
	var glow_alpha: float = 0.45 + 0.3 * sin(_pulse)
	var rx: float = _radius * 1.18
	var ry: float = _radius * 0.58
	var ring_points: PackedVector2Array = _ellipse_points(rx, ry, 28)
	draw_colored_polygon(ring_points, Color(RUNE_GLOW, 0.22 * glow_alpha))
	var outline: PackedVector2Array = ring_points.duplicate()
	outline.append(ring_points[0])
	draw_polyline(outline, Color(RUNE_GLOW, glow_alpha), 2.2, true)
	for idx in 6:
		var angle: float = TAU * float(idx) / 6.0
		var base: Vector2 = Vector2(cos(angle) * rx * 0.95, sin(angle) * ry * 0.95)
		var mid: Vector2 = Vector2(cos(angle + 0.22) * rx * 0.55, sin(angle + 0.22) * ry * 0.55 - 8.0)
		var tip: Vector2 = Vector2(cos(angle - 0.12) * rx * 0.22, sin(angle - 0.12) * ry * 0.22 - 15.0)
		draw_line(base, mid, ROOT_DARK, 4.2, true)
		draw_line(mid, tip, ROOT_LIGHT, 2.8, true)

func _ellipse_points(rx: float, ry: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in segments:
		var angle: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(angle) * rx, sin(angle) * ry))
	return pts
