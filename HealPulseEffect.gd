class_name HealPulseEffect
extends Node2D

const GOLD_RING: Color = Color(1.0, 0.86, 0.28, 0.95)
const GOLD_FILL: Color = Color(1.0, 0.92, 0.48, 0.24)
const DURATION: float = 0.65

var _radius: float = 100.0
var _elapsed: float = 0.0

static func trigger(layer: Node, center: Vector2, radius: float) -> HealPulseEffect:
	var effect: HealPulseEffect = HealPulseEffect.new()
	effect.position = center
	effect.z_index = 20
	effect._radius = radius
	layer.add_child(effect)
	return effect

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= DURATION:
		queue_free()

func _draw() -> void:
	var t: float = clampf(_elapsed / DURATION, 0.0, 1.0)
	var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
	var current_radius: float = lerpf(16.0, _radius, ease_out)
	var fade: float = 1.0 - t
	draw_circle(Vector2.ZERO, current_radius, Color(GOLD_FILL, GOLD_FILL.a * fade))
	draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 48, Color(GOLD_RING, fade), 4.0 * fade + 1.5, true)
	draw_arc(Vector2.ZERO, current_radius * 0.72, 0.0, TAU, 40, Color(1.0, 0.98, 0.8, 0.65 * fade), 2.0, true)
	for idx in 8:
		var angle: float = TAU * float(idx) / 8.0 + t * 0.8
		var sparkle_pos: Vector2 = Vector2(cos(angle), sin(angle)) * (current_radius * 0.85) + Vector2(0.0, -14.0 * t)
		draw_circle(sparkle_pos, 3.5 * fade + 1.0, Color(1.0, 0.95, 0.62, fade))
