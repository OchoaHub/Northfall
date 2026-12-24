class_name Tower
extends StaticBody2D

@export var art: Texture2D
@export var projectile_art: Texture2D
@export var muzzle_offset: Vector2 = Vector2(0.0, -42.0)
@export var health_bar_top_above: float = -82.0
@export var health_bar_top_below: float = 48.0
@export var team: int = Team.PLAYER
@export var max_health: int = 350
@export var body_radius: float = 44.0
@export var damage: int = 10
@export var attack_cooldown: float = 0.9

@onready var entity: Entity = Entity.new()
@onready var visual: HitFeedback = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var health_bar: HealthBar = $HealthBar
@onready var detection_area: Area2D = $Area2D
@onready var projectile_layer: Node = get_tree().get_first_node_in_group("projectile_layer")
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")

var target: Node2D = null
var enemies_in_range: Array[Node2D] = []
var attack_timer: float = 0.0

func _ready() -> void:
	add_child(entity)
	entity.setup(self, max_health, team)
	entity.health_changed.connect(_on_health_changed)
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)
	sprite.texture = art
	health_bar.position.y = health_bar_top_below if team == Team.PLAYER else health_bar_top_above
	health_bar.set_team(team)
	health_bar.show_health(entity.health, entity.max_health)
	game_manager.register_combatant(self)

func _exit_tree() -> void:
	game_manager.unregister_combatant(self)

func _physics_process(delta: float) -> void:
	attack_timer = maxf(attack_timer - delta, 0.0)
	if not _is_valid_target(target):
		target = _find_nearest_enemy_in_range()
	if target != null and attack_timer <= 0.0:
		attack_timer = attack_cooldown
		Projectile.launch(projectile_layer, projectile_art, global_position + muzzle_offset, target, damage)

func take_damage(amount: int) -> void:
	entity.take_damage(amount)

func get_entity() -> Entity:
	return entity

func get_body_radius() -> float:
	return body_radius

func _is_valid_target(candidate: Node2D) -> bool:
	return candidate != null and is_instance_valid(candidate) and enemies_in_range.has(candidate) and candidate.get_entity().is_alive()

func _find_nearest_enemy_in_range() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_sq: float = INF
	for enemy in enemies_in_range:
		if not is_instance_valid(enemy) or not enemy.get_entity().is_alive():
			continue
		var distance_sq: float = global_position.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = enemy
	return nearest

func _is_enemy_combatant(body: Node2D) -> bool:
	return (body is Unit or body is Structure) and entity.is_enemy_of(body.team)

func _on_body_entered(body: Node2D) -> void:
	if _is_enemy_combatant(body) and not enemies_in_range.has(body):
		enemies_in_range.append(body)
		var forget_cb: Callable = _forget.bind(body)
		if not body.get_entity().died.is_connected(forget_cb):
			body.get_entity().died.connect(forget_cb, CONNECT_ONE_SHOT)

func _on_body_exited(body: Node2D) -> void:
	if (body is Unit or body is Structure) and enemies_in_range.has(body):
		var forget_cb: Callable = _forget.bind(body)
		if body.get_entity().died.is_connected(forget_cb):
			body.get_entity().died.disconnect(forget_cb)
		_forget(body)

func _forget(body: Node2D) -> void:
	enemies_in_range.erase(body)
	if target == body:
		target = null

func _on_health_changed(current: int, maximum: int) -> void:
	health_bar.show_health(current, maximum)
	visual.play()
