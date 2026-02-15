extends Node
class_name Entity

signal died
signal health_changed(current, max)

@export var max_health := 100
@export var team := 0

var health := 0
var owner_node: Node = null

func setup(entity_owner):
	owner_node = entity_owner
	health = max_health

func take_damage(amount):
	health -= amount
	emit_signal("health_changed", health, max_health)

	if health <= 0:
		die()

func die():
	emit_signal("died")
	if owner_node and is_instance_valid(owner_node):
		owner_node.queue_free()

func get_team() -> int:
	return team
