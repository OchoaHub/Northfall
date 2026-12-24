extends Node

var combatants: Array[Node2D] = []

func register_combatant(combatant: Node2D) -> void:
	if not combatants.has(combatant):
		combatants.append(combatant)

func unregister_combatant(combatant: Node2D) -> void:
	combatants.erase(combatant)

func get_enemies_of(team: int) -> Array[Node2D]:
	return combatants.filter(func(combatant: Node2D) -> bool:
		if not is_instance_valid(combatant):
			return false
		var entity: Entity = combatant.get_entity()
		return entity.is_alive() and entity.is_enemy_of(team))

func get_allies_of(team: int) -> Array[Node2D]:
	return combatants.filter(func(combatant: Node2D) -> bool:
		if not is_instance_valid(combatant):
			return false
		var entity: Entity = combatant.get_entity()
		return entity.is_alive() and entity.get_team() == team)

func is_targetable_by(candidate: Node2D, can_hit_air: bool) -> bool:
	if candidate.has_method("is_flying_unit") and candidate.is_flying_unit():
		return can_hit_air
	return true

func find_nearest_enemy(origin: Vector2, team: int, can_hit_air: bool = true) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance_sq: float = INF
	for enemy in get_enemies_of(team):
		if not is_targetable_by(enemy, can_hit_air):
			continue
		var distance_sq: float = origin.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest = enemy
	return nearest

func find_nearest_ground_troop_in_range(origin: Vector2, team: int, radius: float) -> Unit:
	var nearest: Unit = null
	var nearest_distance: float = INF
	for enemy in get_enemies_of(team):
		if not enemy is Unit:
			continue
		if enemy.is_flying_unit():
			continue
		var dist: float = origin.distance_to(enemy.global_position)
		if dist <= radius and dist < nearest_distance:
			nearest_distance = dist
			nearest = enemy
	return nearest

func get_enemies_in_radius(center: Vector2, team: int, radius: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for enemy in get_enemies_of(team):
		var edge_dist: float = center.distance_to(enemy.global_position) - enemy.get_body_radius()
		if edge_dist <= radius:
			result.append(enemy)
	return result

func get_ally_units_in_radius(center: Vector2, team: int, radius: float, exclude: Node2D = null) -> Array[Unit]:
	var result: Array[Unit] = []
	for ally in get_allies_of(team):
		if ally == exclude or not ally is Unit:
			continue
		if center.distance_to(ally.global_position) <= radius:
			result.append(ally)
	return result
