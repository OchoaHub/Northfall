class_name SpellEffect
extends Node2D

const RING_COLOR: Color = Color(0.32, 0.85, 1.0, 0.95)
const CORE_COLOR: Color = Color(1.0, 0.93, 0.45, 0.95)
const DURATION: float = 0.52

var _radius: float = 105.0
var _elapsed: float = 0.0
var _sprite: AnimatedSprite2D = null

static func cast(layer: Node, game_manager: Node, card: CardData, center: Vector2, team: int) -> SpellEffect:
	var effect: SpellEffect = SpellEffect.new()
	effect.position = center
	effect.z_index = 25
	effect._radius = card.spell_radius
	layer.add_child(effect)
	effect._spawn_vfx(card)
	effect._apply_damage(game_manager, card, center, team)
	return effect

func _spawn_vfx(card: CardData) -> void:
	if card.sprite_frames == null or not card.sprite_frames.has_animation(&"impact"):
		return
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = card.sprite_frames
	var visual_scale: float = maxf(_radius / 68.0, 1.0)
	_sprite.scale = Vector2.ONE * visual_scale
	_sprite.offset = Vector2(0.0, -54.0)
	add_child(_sprite)
	_sprite.play(&"impact")

func _apply_damage(game_manager: Node, card: CardData, center: Vector2, team: int) -> void:
	for enemy in game_manager.get_enemies_in_radius(center, team, card.spell_radius):
		var dealt: int = card.tower_damage() if enemy is Tower else card.damage
		enemy.take_damage(dealt)

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= DURATION:
		queue_free()

func _draw() -> void:
	var t: float = clampf(_elapsed / DURATION, 0.0, 1.0)
	var fade: float = 1.0 - t
	var wave_radius: float = lerpf(_radius * 0.25, _radius, minf(t * 2.2, 1.0))
	draw_circle(Vector2.ZERO, _radius, Color(RING_COLOR, 0.16 * fade))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 56, Color(RING_COLOR, 0.65 * fade), 3.0, true)
	draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 56, Color(CORE_COLOR, 0.85 * fade), 4.0 * fade + 1.0, true)
