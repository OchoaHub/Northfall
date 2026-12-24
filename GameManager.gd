extends Node

var combatants: Array[Node2D] = []

func register_combatant(combatant: Node2D) -> void:
	if not combatants.has(combatant):
		combatants.append(combatant)

func unregister_combatant(combatant: Node2D) -> void:
	combatants.erase(combatant)

func get_enemies_of(team: int) -> Array[Node2D]:
	return combatants.filter(func(combatant: Node2D) -> bool:
		var entity: Entity = combatant.get_entity()
		return entity.is_alive() and entity.is_enemy_of(team))

func get_allies_of(team: int) -> Array[Node2D]:
	return combatants.filter(func(combatant: Node2D) -> bool:
		var entity: Entity = combatant.get_entity()
		return entity.is_alive() and entity.get_team() == team)

func find_nearest_enemy(origin: Vector2, team: int) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_sq: float = INF
	for enemy in get_enemies_of(team):
		var distance_sq: float = origin.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = enemy
	return nearest
