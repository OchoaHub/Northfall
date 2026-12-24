class_name Unit
extends CharacterBody2D

const PLAYER_TOKEN: Texture2D = preload("res://assets/sprites/units/token_player.svg")
const ENEMY_TOKEN: Texture2D = preload("res://assets/sprites/units/token_enemy.svg")
const ENGAGEMENT_LEASH: float = 40.0
const SEPARATION_SPEED: float = 130.0
const MIN_PACE_VARIATION: float = 0.05
const MAX_PACE_VARIATION: float = 0.1
const STEER_MARGIN: float = 4.0

@export var card: CardData
@export var team: int = Team.PLAYER

@onready var entity: Entity = Entity.new()
@onready var visual: HitFeedback = $Visual
@onready var motion: UnitMotion = $Visual/Art
@onready var token: Sprite2D = $Visual/Art/Token
@onready var figure: Sprite2D = $Visual/Art/Figure
@onready var health_bar: HealthBar = $HealthBar
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")
@onready var projectile_layer: Node = get_tree().get_first_node_in_group("projectile_layer")
@onready var river: River = get_tree().get_first_node_in_group("river")
@onready var arena_grid: ArenaGrid = get_tree().get_first_node_in_group("arena_grid")

var target: Node2D = null
var attack_timer: float = 0.0
var squad_member: int = 0
var pace: float = 1.0

func configure(assigned_card: CardData, assigned_team: int, assigned_member: int = 0) -> void:
	card = assigned_card
	team = assigned_team
	squad_member = assigned_member

func _ready() -> void:
	add_child(entity)
	entity.setup(self, card.max_health, team)
	entity.health_changed.connect(_on_health_changed)
	_vary_motion()
	_apply_visuals()
	game_manager.register_combatant(self)

func _exit_tree() -> void:
	game_manager.unregister_combatant(self)

func _physics_process(delta: float) -> void:
	attack_timer = maxf(attack_timer - delta, 0.0)
	if not _is_engaged():
		target = game_manager.find_nearest_enemy(global_position, team)
	velocity = _separation_velocity()
	motion.is_walking = target != null and not _is_in_attack_range(target)
	if motion.is_walking:
		velocity += _heading_to(target) * card.speed * pace
	elif target != null:
		_attack(target)
	_move()

func take_damage(amount: int) -> void:
	entity.take_damage(amount)

func get_entity() -> Entity:
	return entity

func get_body_radius() -> float:
	return card.body_radius()

func _is_engaged() -> bool:
	if not is_instance_valid(target) or not target.get_entity().is_alive():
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
	motion.lunge(global_position.direction_to(victim.global_position))
	if card.projectile_art == null:
		victim.take_damage(card.damage)
	else:
		Projectile.launch(projectile_layer, card.projectile_art, global_position, victim, card.damage)

func _heading_to(destination: Node2D) -> Vector2:
	var waypoint: Vector2 = river.next_waypoint(global_position, destination.global_position)
	var direction: Vector2 = global_position.direction_to(waypoint)
	for tower in get_tree().get_nodes_in_group("towers"):
		if tower != destination and tower.get_entity().is_alive():
			direction = _steer_around(direction, tower)
	return direction

func _steer_around(direction: Vector2, tower: Node2D) -> Vector2:
	var offset: Vector2 = global_position - tower.global_position
	var clearance: float = get_body_radius() + tower.get_body_radius() + STEER_MARGIN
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
	var constrained: Vector2 = river.constrain(previous, global_position)
	global_position = arena_grid.clamp_to_board(constrained, get_body_radius() * 0.45)

func _vary_motion() -> void:
	var phase: float = TAU * squad_member / card.squad_size()
	if card.squad_size() > 1:
		var variation: float = randf_range(MIN_PACE_VARIATION, MAX_PACE_VARIATION)
		pace = 1.0 + (variation if squad_member % 2 == 0 else -variation)
		phase += randf_range(-0.5, 0.5)
	motion.setup(card, phase, pace)

func _apply_visuals() -> void:
	token.texture = PLAYER_TOKEN if team == Team.PLAYER else ENEMY_TOKEN
	figure.texture = card.icon_for(team)
	motion.scale = Vector2.ONE * card.visual_scale
	health_bar.position.y = -44.0 * card.visual_scale - health_bar.size.y
	health_bar.set_team(team)
	health_bar.show_health(entity.health, entity.max_health)
	health_bar.visible = false

func _on_health_changed(current: int, maximum: int) -> void:
	health_bar.show_health(current, maximum)
	health_bar.visible = current < maximum
	visual.play()
