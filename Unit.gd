extends CharacterBody2D

const PLAYER_TEAM: int = 1
const BASE_SPRITE_SCALE: float = 0.45
const PLAYER_TINT: Color = Color(0.4, 0.72, 1.0, 1.0)
const ENEMY_TINT: Color = Color(1.0, 0.4, 0.4, 1.0)
const PLAYER_BAR_COLOR: Color = Color(0.2, 0.75, 0.45, 1.0)
const ENEMY_BAR_COLOR: Color = Color(0.95, 0.25, 0.25, 1.0)

@onready var entity: Entity = Entity.new()
@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $UI/HealthBar

@export var unit_name: String = "Knight"
@export var max_health: int = 120
@export var speed: float = 140.0
@export var damage: int = 18
@export var attack_range: float = 36.0
@export var attack_cooldown: float = 0.9
@export var team: int = 1
@export var body_radius: float = 24.0
@export var visual_scale: float = 1.0

var attack_timer: float = 0.0
var target: Node2D = null

func configure(stats: Dictionary, assigned_team: int) -> void:
	team = assigned_team
	unit_name = stats.get("unit_name", unit_name)
	max_health = stats.get("max_health", max_health)
	speed = stats.get("speed", speed)
	damage = stats.get("damage", damage)
	attack_range = stats.get("attack_range", attack_range)
	attack_cooldown = stats.get("attack_cooldown", attack_cooldown)
	visual_scale = stats.get("visual_scale", visual_scale)

func _ready() -> void:
	entity.setup(self, max_health, team)
	entity.health_changed.connect(_on_health_changed)
	_apply_team_visuals()
	_configure_health_bar()
	_register_with_game_manager()

func _exit_tree() -> void:
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.unregister_combatant(self)

func _physics_process(delta: float) -> void:
	target = _acquire_target()
	if target != null and _is_in_attack_range(target):
		velocity = Vector2.ZERO
		_perform_attack(delta)
	else:
		velocity = _compute_move_velocity()
		attack_timer = maxf(attack_timer - delta, 0.0)
	move_and_slide()

func take_damage(amount: int) -> void:
	entity.take_damage(amount)

func get_entity() -> Entity:
	return entity

func get_body_radius() -> float:
	return body_radius * visual_scale

func _acquire_target() -> Node2D:
	var game_manager := _get_game_manager()
	if game_manager == null:
		return null
	return game_manager.find_nearest_enemy(global_position, entity.get_team())

func _is_in_attack_range(candidate: Node2D) -> bool:
	var target_radius: float = candidate.get_body_radius() if candidate.has_method("get_body_radius") else 24.0
	var effective_range: float = attack_range + get_body_radius() + target_radius
	return global_position.distance_to(candidate.global_position) <= effective_range

func _compute_move_velocity() -> Vector2:
	if target != null and is_instance_valid(target):
		return global_position.direction_to(target.global_position) * speed
	var fallback_direction := Vector2.UP if entity.get_team() == PLAYER_TEAM else Vector2.DOWN
	return fallback_direction * speed

func _perform_attack(delta: float) -> void:
	attack_timer -= delta
	if attack_timer <= 0.0 and target != null and is_instance_valid(target):
		target.take_damage(damage)
		attack_timer = attack_cooldown

func _apply_team_visuals() -> void:
	var sprite_scale: float = BASE_SPRITE_SCALE * visual_scale
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.modulate = PLAYER_TINT if entity.get_team() == PLAYER_TEAM else ENEMY_TINT

func _configure_health_bar() -> void:
	var base_style := health_bar.get_theme_stylebox("fill")
	if base_style is StyleBoxFlat:
		var team_style: StyleBoxFlat = base_style.duplicate()
		team_style.bg_color = PLAYER_BAR_COLOR if entity.get_team() == PLAYER_TEAM else ENEMY_BAR_COLOR
		health_bar.add_theme_stylebox_override("fill", team_style)
	health_bar.max_value = entity.max_health
	health_bar.value = entity.health
	health_bar.visible = false

func _on_health_changed(current: int, max_value: int) -> void:
	health_bar.max_value = max_value
	health_bar.value = current
	health_bar.visible = current < max_value

func _register_with_game_manager() -> void:
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.register_combatant(self)

func _get_game_manager() -> Node:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("game_manager")
