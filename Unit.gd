class_name Unit
extends CharacterBody2D

const PLAYER_TOKEN: Texture2D = preload("res://assets/sprites/units/token_player.svg")
const ENEMY_TOKEN: Texture2D = preload("res://assets/sprites/units/token_enemy.svg")
const ENGAGEMENT_LEASH: float = 40.0
const SEPARATION_SPEED: float = 130.0
const MIN_PACE_VARIATION: float = 0.05
const MAX_PACE_VARIATION: float = 0.1
const STEER_MARGIN: float = 4.0
const DEATH_HOLD_TIME: float = 0.18
const DEATH_FADE_TIME: float = 0.35
const FLYING_ELEVATION: float = -24.0
const HEAL_FLASH_COLOR: Color = Color(1.0, 0.96, 0.58, 1.0)

@export var card: CardData
@export var team: int = Team.PLAYER

@onready var entity: Entity = Entity.new()
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var team_ring: TeamRing = $TeamRing
@onready var visual: HitFeedback = $Visual
@onready var motion: UnitMotion = $Visual/Art
@onready var token: Sprite2D = $Visual/Art/Token
@onready var figure: Sprite2D = $Visual/Art/Figure
@onready var animated_sprite: AnimatedSprite2D = $Visual/Art/AnimatedSprite
@onready var health_bar: HealthBar = $HealthBar
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")
@onready var projectile_layer: Node = get_tree().get_first_node_in_group("projectile_layer")
@onready var river: River = get_tree().get_first_node_in_group("river")
@onready var arena_grid: ArenaGrid = get_tree().get_first_node_in_group("arena_grid")

var target: Node2D = null
var attack_timer: float = 0.0
var squad_member: int = 0
var pace: float = 1.0
var _uses_animation: bool = false
var _dying: bool = false
var _reviving: bool = false
var _has_revived: bool = false
var _root_timer: float = 0.0
var _root_visual: RootSnareVisual = null
var _valhalla_glow: ValhallaGlow = null

func configure(assigned_card: CardData, assigned_team: int, assigned_member: int = 0) -> void:
	card = assigned_card
	team = assigned_team
	squad_member = assigned_member

func _ready() -> void:
	_uses_animation = card.sprite_frames != null
	add_child(entity)
	if _uses_animation and card.sprite_frames.has_animation(&"death"):
		entity.auto_free_owner = false
		entity.died.connect(_on_entity_died)
	elif card.revive_health_ratio > 0.0 or card.death_heal_radius > 0.0:
		entity.auto_free_owner = false
		entity.died.connect(_on_entity_died)
	entity.setup(self, card.max_health, team)
	entity.health_changed.connect(_on_health_changed)
	_apply_visuals()
	_vary_motion()
	game_manager.register_combatant(self)

func _exit_tree() -> void:
	game_manager.unregister_combatant(self)

func _physics_process(delta: float) -> void:
	if _dying or _reviving:
		return
	if _root_timer > 0.0:
		_root_timer = maxf(_root_timer - delta, 0.0)
		if _root_timer <= 0.0 and _root_visual != null:
			_root_visual.visible = false
	attack_timer = maxf(attack_timer - delta, 0.0)
	if not _is_engaged():
		target = game_manager.find_nearest_enemy(global_position, team, can_target_air())
	var is_rooted: bool = _root_timer > 0.0
	velocity = Vector2.ZERO if is_rooted else _separation_velocity()
	var can_attack: bool = target != null and _is_in_attack_range(target)
	motion.is_walking = target != null and not can_attack and not is_rooted
	if motion.is_walking:
		velocity += _heading_to(target) * card.speed * pace
	elif can_attack:
		_attack(target)
	if not is_rooted:
		_move()
	if _uses_animation:
		_sync_animation()

func is_flying_unit() -> bool:
	return card != null and card.is_flying

func can_target_air() -> bool:
	return card != null and card.targets_air

func is_rooted() -> bool:
	return _root_timer > 0.0

func apply_root(duration: float) -> void:
	if _dying or _reviving or is_flying_unit():
		return
	_root_timer = maxf(_root_timer, duration)
	if _root_visual == null:
		_root_visual = RootSnareVisual.new()
		_root_visual.position = Vector2(0.0, 4.0)
		_root_visual.z_index = 1
		add_child(_root_visual)
		_root_visual.configure(get_body_radius())
	_root_visual.visible = true

func receive_heal(amount: int) -> int:
	if _dying or _reviving:
		return 0
	var healed: int = entity.heal(amount)
	if healed > 0:
		var tween: Tween = create_tween()
		visual.modulate = HEAL_FLASH_COLOR
		tween.tween_property(visual, "modulate", Color.WHITE, 0.35)
	return healed

func take_damage(amount: int) -> void:
	if _reviving or _dying:
		return
	entity.take_damage(amount)

func get_entity() -> Entity:
	return entity

func get_body_radius() -> float:
	return card.body_radius()

func _is_engaged() -> bool:
	if not is_instance_valid(target) or not target.get_entity().is_alive():
		return false
	if target.has_method("is_flying_unit") and target.is_flying_unit() and not can_target_air():
		return false
	return _distance_beyond_reach(target) <= ENGAGEMENT_LEASH

func _is_in_attack_range(candidate: Node2D) -> bool:
	return _distance_beyond_reach(candidate) <= 0.0

func _distance_beyond_reach(candidate: Node2D) -> float:
	var reach: float = card.attack_range + get_body_radius() + candidate.get_body_radius()
	return global_position.distance_to(candidate.global_position) - reach

func _attack(victim: Node2D) -> void:
	if attack_timer > 0.0:
		return
	attack_timer = card.attack_cooldown
	if _uses_animation:
		if absf(victim.global_position.x - global_position.x) > 2.0:
			animated_sprite.flip_h = victim.global_position.x < global_position.x
		animated_sprite.frame = 0
		animated_sprite.play(&"attack")
	else:
		motion.lunge(global_position.direction_to(victim.global_position))
	if card.projectile_art == null:
		victim.take_damage(card.damage)
	else:
		Projectile.launch(projectile_layer, card.projectile_art, global_position + Vector2(0.0, -18.0), victim, card.damage)

func _sync_animation() -> void:
	if animated_sprite.animation == &"attack" and animated_sprite.is_playing():
		return
	if motion.is_walking or is_flying_unit():
		if absf(velocity.x) > 8.0:
			animated_sprite.flip_h = velocity.x < 0.0
		if animated_sprite.animation != &"walk" or not animated_sprite.is_playing():
			animated_sprite.play(&"walk")
	else:
		if animated_sprite.animation != &"walk":
			animated_sprite.animation = &"walk"
		animated_sprite.pause()
		animated_sprite.frame = 0

func _heading_to(destination: Node2D) -> Vector2:
	if is_flying_unit():
		return global_position.direction_to(destination.global_position)
	var waypoint: Vector2 = river.next_waypoint(global_position, destination.global_position)
	var direction: Vector2 = global_position.direction_to(waypoint)
	for tower in get_tree().get_nodes_in_group("towers"):
		if tower != destination and tower.get_entity().is_alive():
			direction = _steer_around(direction, tower)
	for structure in get_tree().get_nodes_in_group("structures"):
		if structure != destination and structure.get_entity().is_alive():
			direction = _steer_around(direction, structure)
	return direction

func _steer_around(direction: Vector2, obstacle: Node2D) -> Vector2:
	var offset: Vector2 = global_position - obstacle.global_position
	var clearance: float = get_body_radius() + obstacle.get_body_radius() + STEER_MARGIN
	if offset.length() > clearance or direction.dot(offset) >= 0.0:
		return direction
	var outward: Vector2 = offset.normalized()
	var tangent: Vector2 = outward.orthogonal()
	if tangent.dot(direction) < 0.0:
		tangent = -tangent
	return (tangent + outward * 0.25).normalized()

func _separation_velocity() -> Vector2:
	var push: Vector2 = Vector2.ZERO
	for ally in game_manager.get_allies_of(team):
		if ally == self or not ally is Unit:
			continue
		if ally.is_flying_unit() != is_flying_unit():
			continue
		var offset: Vector2 = global_position - ally.global_position
		var spacing: float = get_body_radius() + ally.get_body_radius()
		if offset.is_zero_approx():
			push += Vector2.RIGHT.rotated(float(get_instance_id() % 628) * 0.01)
		elif offset.length() < spacing:
			push += offset.normalized() * (1.0 - offset.length() / spacing)
	return push.limit_length() * SEPARATION_SPEED

func _move() -> void:
	var previous: Vector2 = global_position
	move_and_slide()
	var constrained: Vector2 = global_position if is_flying_unit() else river.constrain(previous, global_position)
	global_position = arena_grid.clamp_to_board(constrained, get_body_radius() * 0.45)

func _vary_motion() -> void:
	var phase: float = TAU * squad_member / card.squad_size()
	if card.squad_size() > 1:
		var variation: float = randf_range(MIN_PACE_VARIATION, MAX_PACE_VARIATION)
		pace = 1.0 + (variation if squad_member % 2 == 0 else -variation)
		phase += randf_range(-0.5, 0.5)
	if _uses_animation:
		motion.set_process(false)
		animated_sprite.speed_scale = pace
		animated_sprite.play(&"walk")
		var frame_count: int = animated_sprite.sprite_frames.get_frame_count(&"walk")
		if frame_count > 1:
			animated_sprite.set_frame_and_progress(squad_member % frame_count, randf())
	else:
		motion.setup(card, phase, pace)

func _apply_visuals() -> void:
	if _uses_animation:
		token.visible = false
		figure.visible = false
		animated_sprite.visible = true
		animated_sprite.sprite_frames = card.sprite_frames
		animated_sprite.scale = Vector2.ONE * card.animated_scale
		animated_sprite.position.y = FLYING_ELEVATION if is_flying_unit() else 6.0
		motion.scale = Vector2.ONE
		team_ring.visible = true
		team_ring.configure(team, get_body_radius())
		health_bar.position.y = (-84.0 if is_flying_unit() else -62.0) - health_bar.size.y
	else:
		token.texture = PLAYER_TOKEN if team == Team.PLAYER else ENEMY_TOKEN
		figure.texture = card.icon_for(team)
		motion.scale = Vector2.ONE * card.visual_scale
		health_bar.position.y = -44.0 * card.visual_scale - health_bar.size.y
	if is_flying_unit():
		z_index = 6
	health_bar.set_team(team)
	health_bar.show_health(entity.health, entity.max_health)
	health_bar.visible = false

func _on_health_changed(current: int, maximum: int) -> void:
	health_bar.show_health(current, maximum)
	health_bar.visible = current < maximum
	if not _reviving:
		visual.play()

func _on_entity_died() -> void:
	if card.revive_health_ratio > 0.0 and not _has_revived:
		_begin_revive()
		return
	_trigger_death_heal()
	_begin_final_death()

func _begin_revive() -> void:
	_has_revived = true
	_reviving = true
	_root_timer = 0.0
	if _root_visual != null:
		_root_visual.visible = false
	target = null
	velocity = Vector2.ZERO
	game_manager.unregister_combatant(self)
	collision_shape.set_deferred("disabled", true)
	health_bar.visible = false
	if _valhalla_glow == null:
		_valhalla_glow = ValhallaGlow.new()
		_valhalla_glow.position = Vector2(0.0, 4.0)
		add_child(_valhalla_glow)
		_valhalla_glow.configure(get_body_radius())
	_valhalla_glow.visible = true
	if _uses_animation and card.sprite_frames.has_animation(&"death"):
		animated_sprite.speed_scale = 1.4
		animated_sprite.play(&"death")
	var timer: SceneTreeTimer = get_tree().create_timer(card.revive_delay, false)
	timer.timeout.connect(_complete_revive, CONNECT_ONE_SHOT)

func _complete_revive() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_reviving = false
	if _valhalla_glow != null:
		_valhalla_glow.visible = false
	var revived_health: int = maxi(1, int(round(float(card.max_health) * card.revive_health_ratio)))
	entity.revive(revived_health)
	collision_shape.set_deferred("disabled", false)
	game_manager.register_combatant(self)
	if _uses_animation:
		animated_sprite.speed_scale = pace
		if card.sprite_frames.has_animation(&"revive"):
			animated_sprite.play(&"revive")
		else:
			animated_sprite.play(&"walk")
	visual.modulate = HEAL_FLASH_COLOR
	var tween: Tween = create_tween()
	tween.tween_property(visual, "modulate", Color.WHITE, 0.4)

func _trigger_death_heal() -> void:
	if card.death_heal_radius <= 0.0 or card.death_heal_amount <= 0:
		return
	if projectile_layer != null:
		HealPulseEffect.trigger(projectile_layer, global_position, card.death_heal_radius)
	for ally in game_manager.get_ally_units_in_radius(global_position, team, card.death_heal_radius, self):
		ally.receive_heal(card.death_heal_amount)

func _begin_final_death() -> void:
	_dying = true
	_root_timer = 0.0
	if _root_visual != null:
		_root_visual.visible = false
	set_physics_process(false)
	game_manager.unregister_combatant(self)
	collision_shape.set_deferred("disabled", true)
	health_bar.visible = false
	z_index = -1
	if _uses_animation and card.sprite_frames.has_animation(&"death"):
		animated_sprite.speed_scale = 1.0
		animated_sprite.play(&"death")
		animated_sprite.animation_finished.connect(_fade_out_corpse, CONNECT_ONE_SHOT)
	else:
		queue_free()

func _fade_out_corpse() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(DEATH_HOLD_TIME)
	tween.tween_property(self, "modulate:a", 0.0, DEATH_FADE_TIME)
	tween.tween_callback(queue_free)
