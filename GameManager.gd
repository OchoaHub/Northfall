extends Node

var combatants: Array[Node2D] = []

func register_combatant(combatant: Node2D) -> void:
	if not combatants.has(combatant):
		combatants.append(combatant)

func unregister_combatant(combatant: Node2D) -> void:
	combatants.erase(combatant)

func get_enemies_of(team: int) -> Array[Node2D]:
	var enemies: Array[Node2D] = []
	for combatant in combatants:
		if not is_instance_valid(combatant):
			continue
		if not combatant.has_method("get_entity"):
			continue
		var combatant_entity: Entity = combatant.get_entity()
		if combatant_entity.is_alive() and combatant_entity.is_enemy_of(team):
			enemies.append(combatant)
	return enemies

func find_nearest_enemy(origin: Vector2, team: int) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_sq: float = INF
	for enemy in get_enemies_of(team):
		var distance_sq: float = origin.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = enemy
	return nearest
