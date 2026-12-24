class_name ValhallaGlow
extends Node2D

const GOLD_CORE: Color = Color(1.0, 0.88, 0.36, 0.95)
const GOLD_OUTER: Color = Color(1.0, 0.72, 0.16, 0.75)

var _radius: float = 24.0
var _elapsed: float = 0.0

func configure(radius: float) -> void:
	_radius = radius
	_elapsed = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	queue_redraw()

func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 12.0)
	var rx: float = _radius * (1.1 + 0.12 * pulse)
	var ry: float = _radius * 0.56 * (1.1 + 0.12 * pulse)
	var pts: PackedVector2Array = _ellipse_points(rx, ry, 32)
	draw_colored_polygon(pts, Color(GOLD_CORE, 0.28 + 0.14 * pulse))
	var outline: PackedVector2Array = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(GOLD_CORE, 0.9), 3.0, true)
	draw_arc(Vector2(0.0, -18.0), _radius * (0.8 + 0.25 * pulse), 0.0, TAU, 32, Color(GOLD_OUTER, 0.55 + 0.3 * pulse), 2.4, true)
	for idx in 6:
		var angle: float = _elapsed * 3.0 + TAU * float(idx) / 6.0
		var p: Vector2 = Vector2(cos(angle) * rx * 0.85, sin(angle) * ry * 0.85 - 12.0 - 12.0 * pulse)
		draw_circle(p, 2.8, GOLD_CORE)

func _ellipse_points(rx: float, ry: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in segments:
		var angle: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(angle) * rx, sin(angle) * ry))
	return pts
