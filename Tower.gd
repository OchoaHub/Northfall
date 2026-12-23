extends StaticBody2D

const PLAYER_TEAM: int = 1
const PLAYER_TINT: Color = Color(0.35, 0.65, 1.0, 1.0)
const ENEMY_TINT: Color = Color(1.0, 0.35, 0.35, 1.0)
const PLAYER_BAR_COLOR: Color = Color(0.2, 0.65, 1.0, 1.0)
const ENEMY_BAR_COLOR: Color = Color(0.95, 0.25, 0.25, 1.0)

@onready var entity: Entity = Entity.new()
@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $UI/HealthBar
@onready var detection_area: Area2D = $Area2D

@export var damage: int = 12
@export var attack_cooldown: float = 0.9
@export var entity_name: String = "Tower"
@export var team: int = 1
@export var is_king: bool = false

var target: Node2D = null
var enemies_in_range: Array[Node2D] = []
var attack_timer: float = 0.0

func _ready() -> void:
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)
	var tower_health: int = 320 if is_king else 180
	entity.setup(self, tower_health, team)
	entity.health_changed.connect(_on_health_changed)
	_apply_team_visuals()
	_configure_health_bar()
	_register_with_game_manager()

func _exit_tree() -> void:
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.unregister_combatant(self)

func _physics_process(delta: float) -> void:
	_refresh_target()
	if target == null:
		return
	attack_timer -= delta
	if attack_timer <= 0.0:
		target.take_damage(damage)
		attack_timer = attack_cooldown

func take_damage(amount: int) -> void:
	entity.take_damage(amount)

func get_entity() -> Entity:
	return entity

func get_body_radius() -> float:
	return 60.0 * scale.x

func _apply_team_visuals() -> void:
	var target_scale: float = 1.1 if is_king else 0.85
	scale = Vector2(target_scale, target_scale)
	sprite.modulate = PLAYER_TINT if team == PLAYER_TEAM else ENEMY_TINT

func _configure_health_bar() -> void:
	var base_style := health_bar.get_theme_stylebox("fill")
	if base_style is StyleBoxFlat:
		var team_style: StyleBoxFlat = base_style.duplicate()
		team_style.bg_color = PLAYER_BAR_COLOR if team == PLAYER_TEAM else ENEMY_BAR_COLOR
		health_bar.add_theme_stylebox_override("fill", team_style)
	health_bar.max_value = entity.max_health
	health_bar.value = entity.health
	health_bar.visible = true

func _on_body_entered(body: Node) -> void:
	if not (body is Node2D):
		return
	if _is_valid_enemy(body) and not enemies_in_range.has(body):
		enemies_in_range.append(body)

func _on_body_exited(body: Node) -> void:
	enemies_in_range.erase(body)
	if body == target:
		target = null

func _refresh_target() -> void:
	enemies_in_range = enemies_in_range.filter(_is_valid_enemy)
	if _is_valid_enemy(target) and enemies_in_range.has(target):
		return
	target = _find_nearest_enemy_in_range()

func _find_nearest_enemy_in_range() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_sq: float = INF
	for enemy in enemies_in_range:
		var distance_sq: float = global_position.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = enemy
	return nearest

func _is_valid_enemy(candidate: Node) -> bool:
	if candidate == null or not is_instance_valid(candidate):
		return false
	if not candidate.has_method("take_damage") or not candidate.has_method("get_entity"):
		return false
	var candidate_entity: Entity = candidate.get_entity()
	return candidate_entity.is_alive() and entity.is_enemy_of(candidate_entity.get_team())

func _on_health_changed(current: int, max_value: int) -> void:
	health_bar.max_value = max_value
	health_bar.value = current

func _register_with_game_manager() -> void:
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.register_combatant(self)

func _get_game_manager() -> Node:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("game_manager")
