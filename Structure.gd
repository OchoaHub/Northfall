class_name Structure
extends StaticBody2D

const DEATH_HOLD_TIME: float = 0.2
const DEATH_FADE_TIME: float = 0.4
const ROOT_BEAM_DURATION: float = 0.32
const ROOT_BEAM_COLOR: Color = Color(0.24, 0.92, 0.62, 0.85)
const ROOT_WOOD_COLOR: Color = Color(0.36, 0.24, 0.12, 0.92)

@export var card: CardData
@export var team: int = Team.PLAYER

@onready var entity: Entity = Entity.new()
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var team_ring: TeamRing = $TeamRing
@onready var visual: HitFeedback = $Visual
@onready var animated_sprite: AnimatedSprite2D = $Visual/AnimatedSprite
@onready var health_bar: HealthBar = $HealthBar
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")

var _root_timer: float = 0.0
var _decay_accumulator: float = 0.0
var _dying: bool = false
var _suppress_hit_flash: bool = false
var _beam_target: Vector2 = Vector2.ZERO
var _beam_timer: float = 0.0

func configure(assigned_card: CardData, assigned_team: int) -> void:
	card = assigned_card
	team = assigned_team

func _ready() -> void:
	add_to_group("structures")
	add_child(entity)
	entity.auto_free_owner = false
	entity.died.connect(_on_died, CONNECT_ONE_SHOT)
	entity.setup(self, card.max_health, team)
	entity.health_changed.connect(_on_health_changed)
	_root_timer = card.root_interval * 0.35
	_apply_visuals()
	game_manager.register_combatant(self)

func _exit_tree() -> void:
	game_manager.unregister_combatant(self)

func _physics_process(delta: float) -> void:
	if _dying:
		return
	if _beam_timer > 0.0:
		_beam_timer = maxf(_beam_timer - delta, 0.0)
		queue_redraw()
	_process_lifetime_decay(delta)
	if _dying:
		return
	_process_root_cast(delta)

func take_damage(amount: int) -> void:
	entity.take_damage(amount)

func get_entity() -> Entity:
	return entity

func get_body_radius() -> float:
	return card.body_radius()

func _process_lifetime_decay(delta: float) -> void:
	if card.structure_lifetime <= 0.0:
		return
	_decay_accumulator += (float(card.max_health) / card.structure_lifetime) * delta
	var whole_damage: int = int(floor(_decay_accumulator))
	if whole_damage >= 1:
		_decay_accumulator -= float(whole_damage)
		_suppress_hit_flash = true
		entity.take_damage(whole_damage)
		_suppress_hit_flash = false

func _process_root_cast(delta: float) -> void:
	if card.root_interval <= 0.0 or card.root_range <= 0.0:
		return
	_root_timer -= delta
	if _root_timer > 0.0:
		return
	var victim: Unit = game_manager.find_nearest_ground_troop_in_range(global_position, team, card.root_range)
	if victim == null:
		_root_timer = 0.2
		return
	_root_timer = card.root_interval
	victim.apply_root(card.root_duration)
	_beam_target = to_local(victim.global_position)
	_beam_timer = ROOT_BEAM_DURATION
	queue_redraw()
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"cast"):
		animated_sprite.play(&"cast")
		if not animated_sprite.animation_finished.is_connected(_return_to_idle):
			animated_sprite.animation_finished.connect(_return_to_idle, CONNECT_ONE_SHOT)

func _return_to_idle() -> void:
	if _dying:
		return
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"idle"):
		animated_sprite.play(&"idle")

func _apply_visuals() -> void:
	animated_sprite.sprite_frames = card.sprite_frames
	animated_sprite.scale = Vector2.ONE * card.animated_scale
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"idle"):
		animated_sprite.play(&"idle")
	team_ring.visible = true
	team_ring.configure(team, get_body_radius())
	health_bar.position.y = -78.0 - health_bar.size.y
	health_bar.set_team(team)
	health_bar.show_health(entity.health, entity.max_health)
	health_bar.visible = true

func _on_health_changed(current: int, maximum: int) -> void:
	health_bar.show_health(current, maximum)
	health_bar.visible = true
	if not _suppress_hit_flash:
		visual.play()

func _on_died() -> void:
	_dying = true
	set_physics_process(false)
	game_manager.unregister_combatant(self)
	collision_shape.set_deferred("disabled", true)
	health_bar.visible = false
	_beam_timer = 0.0
	queue_redraw()
	z_index = -1
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"death"):
		animated_sprite.play(&"death")
		animated_sprite.animation_finished.connect(_fade_out_ruins, CONNECT_ONE_SHOT)
	else:
		_fade_out_ruins()

func _fade_out_ruins() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(DEATH_HOLD_TIME)
	tween.tween_property(self, "modulate:a", 0.0, DEATH_FADE_TIME)
	tween.tween_callback(queue_free)

func _draw() -> void:
	if _beam_timer <= 0.0:
		return
	var alpha: float = clampf(_beam_timer / ROOT_BEAM_DURATION, 0.0, 1.0)
	var mid: Vector2 = _beam_target * 0.5 + _beam_target.orthogonal().normalized() * 10.0
	draw_line(Vector2.ZERO, mid, Color(ROOT_WOOD_COLOR, alpha), 5.0, true)
	draw_line(mid, _beam_target, Color(ROOT_WOOD_COLOR, alpha), 4.0, true)
	draw_line(Vector2.ZERO, mid, Color(ROOT_BEAM_COLOR, alpha), 2.2, true)
	draw_line(mid, _beam_target, Color(ROOT_BEAM_COLOR, alpha), 2.0, true)
