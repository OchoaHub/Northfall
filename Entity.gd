extends Node
class_name Entity

signal died
signal health_changed(current: int, max_value: int)

@export var max_health: int = 100
@export var team: int = 0
@export var auto_free_owner: bool = true

var health: int = 0
var owner_node: Node = null
var _is_dead: bool = false

func setup(entity_owner: Node, initial_max_health: int = -1, initial_team: int = -1) -> void:
	owner_node = entity_owner
	if initial_max_health > 0:
		max_health = initial_max_health
	if initial_team >= 0:
		team = initial_team
	health = max_health
	_is_dead = false
	health_changed.emit(health, max_health)

func is_alive() -> bool:
	return not _is_dead and health > 0

func is_enemy_of(other_team: int) -> bool:
	return team != 0 and other_team != 0 and team != other_team

func get_team() -> int:
	return team

func take_damage(amount: int) -> void:
	if _is_dead or amount <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health <= 0:
		die()

func heal(amount: int) -> int:
	if _is_dead or amount <= 0 or health >= max_health:
		return 0
	var previous: int = health
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)
	return health - previous

func revive(new_health: int) -> void:
	_is_dead = false
	health = clampi(new_health, 1, max_health)
	health_changed.emit(health, max_health)

func die() -> void:
	if _is_dead:
		return
	_is_dead = true
	died.emit()
	if auto_free_owner and owner_node and is_instance_valid(owner_node):
		owner_node.queue_free()
