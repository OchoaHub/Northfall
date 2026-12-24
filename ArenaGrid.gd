class_name ArenaGrid
extends Node2D

signal layout_changed

const COLUMNS: int = 18
const ROWS: int = 32
const TILE_SIZE: float = 30.0
const BOARD_ORIGIN: Vector2 = Vector2(130.0, 44.0)

const RIVER_ROW_START: int = 15
const RIVER_ROW_END: int = 16

const LEFT_BRIDGE_RECT: Rect2i = Rect2i(2, 15, 2, 2)
const RIGHT_BRIDGE_RECT: Rect2i = Rect2i(14, 15, 2, 2)

const PLAYER_LEFT_TOWER_RECT: Rect2i = Rect2i(2, 24, 3, 3)
const PLAYER_RIGHT_TOWER_RECT: Rect2i = Rect2i(13, 24, 3, 3)
const PLAYER_KING_TOWER_RECT: Rect2i = Rect2i(7, 27, 4, 4)

const ENEMY_LEFT_TOWER_RECT: Rect2i = Rect2i(2, 5, 3, 3)
const ENEMY_RIGHT_TOWER_RECT: Rect2i = Rect2i(13, 5, 3, 3)
const ENEMY_KING_TOWER_RECT: Rect2i = Rect2i(7, 1, 4, 4)

const PLAYER_LEFT_POCKET: Rect2i = Rect2i(0, 11, 9, 4)
const PLAYER_RIGHT_POCKET: Rect2i = Rect2i(9, 11, 9, 4)
const ENEMY_LEFT_POCKET: Rect2i = Rect2i(0, 17, 9, 4)
const ENEMY_RIGHT_POCKET: Rect2i = Rect2i(9, 17, 9, 4)

const TILE_LIGHT: Color = Color(0.84, 0.90, 0.95, 1.0)
const TILE_DARK: Color = Color(0.77, 0.85, 0.92, 1.0)
const PATH_LIGHT: Color = Color(0.74, 0.80, 0.86, 1.0)
const PATH_DARK: Color = Color(0.69, 0.76, 0.83, 1.0)
const GRID_HAIRLINE: Color = Color(0.56, 0.68, 0.79, 0.28)
const PEDESTAL_FILL: Color = Color(0.60, 0.68, 0.76, 0.88)
const PEDESTAL_BORDER: Color = Color(0.32, 0.40, 0.49, 0.92)
const PEDESTAL_INNER: Color = Color(0.79, 0.63, 0.30, 0.45)
const FRAME_OUTER: Color = Color(0.13, 0.19, 0.27, 0.96)
const FRAME_TRIM: Color = Color(0.79, 0.60, 0.24, 0.95)
const FRAME_INNER: Color = Color(0.34, 0.47, 0.60, 0.85)
const CENTER_DIVIDER: Color = Color(0.42, 0.64, 0.82, 0.22)

var _tower_footprints: Dictionary = {}
var _structure_footprints: Dictionary = {}
var _all_pedestals: Array[Rect2i] = [
	PLAYER_LEFT_TOWER_RECT,
	PLAYER_RIGHT_TOWER_RECT,
	PLAYER_KING_TOWER_RECT,
	ENEMY_LEFT_TOWER_RECT,
	ENEMY_RIGHT_TOWER_RECT,
	ENEMY_KING_TOWER_RECT,
]
var _player_pockets: Dictionary = {-1: false, 1: false}
var _enemy_pockets: Dictionary = {-1: false, 1: false}

func register_tower(tower: Tower, footprint: Rect2i, lane: int) -> void:
	_tower_footprints[tower] = footprint
	tower.position = footprint_world_center(footprint)
	tower.get_entity().died.connect(_on_tower_died.bind(tower, tower.team, lane), CONNECT_ONE_SHOT)
	queue_redraw()

func register_structure(structure: Node2D, footprint: Rect2i) -> void:
	_structure_footprints[structure] = footprint
	structure.position = footprint_world_center(footprint)
	structure.get_entity().died.connect(_on_structure_died.bind(structure), CONNECT_ONE_SHOT)
	queue_redraw()
	layout_changed.emit()

func board_rect() -> Rect2:
	return Rect2(BOARD_ORIGIN, Vector2(COLUMNS * TILE_SIZE, ROWS * TILE_SIZE))

func world_to_tile(world_pos: Vector2) -> Vector2i:
	var local: Vector2 = (world_pos - BOARD_ORIGIN) / TILE_SIZE
	return Vector2i(int(floor(local.x)), int(floor(local.y)))

func tile_to_world_center(tile: Vector2i) -> Vector2:
	return BOARD_ORIGIN + (Vector2(tile) + Vector2(0.5, 0.5)) * TILE_SIZE

func tile_rect(tile: Vector2i) -> Rect2:
	return Rect2(BOARD_ORIGIN + Vector2(tile) * TILE_SIZE, Vector2(TILE_SIZE, TILE_SIZE))

func footprint_world_rect(footprint: Rect2i) -> Rect2:
	return Rect2(
		BOARD_ORIGIN + Vector2(footprint.position) * TILE_SIZE,
		Vector2(footprint.size) * TILE_SIZE
	)

func footprint_world_center(footprint: Rect2i) -> Vector2:
	return footprint_world_rect(footprint).get_center()

func structure_footprint_at(tile: Vector2i, size: Vector2i) -> Rect2i:
	var origin: Vector2i = Vector2i(
		clampi(tile.x - (size.x / 2), 0, COLUMNS - size.x),
		clampi(tile.y - (size.y / 2), 0, ROWS - size.y)
	)
	return Rect2i(origin, size)

func is_in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.x < COLUMNS and tile.y >= 0 and tile.y < ROWS

func is_river_tile(tile: Vector2i) -> bool:
	return is_in_bounds(tile) and tile.y >= RIVER_ROW_START and tile.y <= RIVER_ROW_END

func is_bridge_tile(tile: Vector2i) -> bool:
	return LEFT_BRIDGE_RECT.has_point(tile) or RIGHT_BRIDGE_RECT.has_point(tile)

func is_water_tile(tile: Vector2i) -> bool:
	return is_river_tile(tile) and not is_bridge_tile(tile)

func is_tower_tile(tile: Vector2i) -> bool:
	for tower in _tower_footprints:
		if is_instance_valid(tower) and tower.get_entity().is_alive():
			var footprint: Rect2i = _tower_footprints[tower]
			if footprint.has_point(tile):
				return true
	return false

func is_structure_tile(tile: Vector2i) -> bool:
	for structure in _structure_footprints:
		if is_instance_valid(structure) and structure.get_entity().is_alive():
			var footprint: Rect2i = _structure_footprints[structure]
			if footprint.has_point(tile):
				return true
	return false

func is_walkable(tile: Vector2i) -> bool:
	return is_in_bounds(tile) and not is_water_tile(tile) and not is_tower_tile(tile) and not is_structure_tile(tile)

func is_valid_spawn_tile(tile: Vector2i, team: int = Team.PLAYER) -> bool:
	if not is_in_bounds(tile) or is_river_tile(tile) or is_tower_tile(tile) or is_structure_tile(tile):
		return false
	if team == Team.PLAYER:
		if tile.y > RIVER_ROW_END:
			return true
		if _player_pockets[-1] and PLAYER_LEFT_POCKET.has_point(tile):
			return true
		if _player_pockets[1] and PLAYER_RIGHT_POCKET.has_point(tile):
			return true
		return false
	if team == Team.ENEMY:
		if tile.y < RIVER_ROW_START:
			return true
		if _enemy_pockets[-1] and ENEMY_LEFT_POCKET.has_point(tile):
			return true
		if _enemy_pockets[1] and ENEMY_RIGHT_POCKET.has_point(tile):
			return true
		return false
	return false

func is_valid_structure_placement(tile: Vector2i, size: Vector2i, team: int = Team.PLAYER) -> bool:
	if not is_in_bounds(tile):
		return false
	var footprint: Rect2i = structure_footprint_at(tile, size)
	for row in range(footprint.position.y, footprint.end.y):
		for col in range(footprint.position.x, footprint.end.x):
			if not is_valid_spawn_tile(Vector2i(col, row), team):
				return false
	return true

func is_pocket_unlocked(team: int, lane: int) -> bool:
	if team == Team.PLAYER:
		return bool(_player_pockets.get(lane, false))
	if team == Team.ENEMY:
		return bool(_enemy_pockets.get(lane, false))
	return false

func living_tower_footprints() -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for tower in _tower_footprints:
		if is_instance_valid(tower) and tower.get_entity().is_alive():
			result.append(_tower_footprints[tower])
	return result

func living_structure_footprints() -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for structure in _structure_footprints:
		if is_instance_valid(structure) and structure.get_entity().is_alive():
			result.append(_structure_footprints[structure])
	return result

func lane_center_x(lane: int) -> float:
	var rect: Rect2i = LEFT_BRIDGE_RECT if lane < 0 else RIGHT_BRIDGE_RECT
	return footprint_world_center(rect).x

func nearest_valid_spawn_tile(desired: Vector2i, team: int, max_radius: int = 6) -> Vector2i:
	var clamped: Vector2i = Vector2i(clampi(desired.x, 0, COLUMNS - 1), clampi(desired.y, 0, ROWS - 1))
	if is_valid_spawn_tile(clamped, team):
		return clamped
	for radius in range(1, max_radius + 1):
		var best: Vector2i = Vector2i(-1, -1)
		var best_dist: float = INF
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if abs(dx) != radius and abs(dy) != radius:
					continue
				var candidate: Vector2i = clamped + Vector2i(dx, dy)
				if is_valid_spawn_tile(candidate, team):
					var dist: float = Vector2(candidate - clamped).length_squared()
					if dist < best_dist:
						best_dist = dist
						best = candidate
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

func nearest_valid_structure_tile(desired: Vector2i, size: Vector2i, team: int, max_radius: int = 6) -> Vector2i:
	var clamped: Vector2i = Vector2i(clampi(desired.x, 0, COLUMNS - 1), clampi(desired.y, 0, ROWS - 1))
	if is_valid_structure_placement(clamped, size, team):
		return clamped
	for radius in range(1, max_radius + 1):
		var best: Vector2i = Vector2i(-1, -1)
		var best_dist: float = INF
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if abs(dx) != radius and abs(dy) != radius:
					continue
				var candidate: Vector2i = clamped + Vector2i(dx, dy)
				if is_valid_structure_placement(candidate, size, team):
					var dist: float = Vector2(candidate - clamped).length_squared()
					if dist < best_dist:
						best_dist = dist
						best = candidate
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

func resolve_formation(card: CardData, tile: Vector2i, team: int) -> PackedVector2Array:
	var anchor: Vector2 = tile_to_world_center(tile)
	if card.squad_size() <= 1:
		return PackedVector2Array([anchor])
	var shifted_anchor: Vector2 = _shift_anchor_for_formation(card, anchor, team)
	var raw_positions: PackedVector2Array = card.formation_at(shifted_anchor)
	var resolved: PackedVector2Array = PackedVector2Array()
	for idx in raw_positions.size():
		resolved.append(_clamp_member_to_valid_spawn(raw_positions[idx], shifted_anchor, team))
	return resolved

func clamp_to_board(world_pos: Vector2, margin: float = 0.0) -> Vector2:
	var bounds: Rect2 = board_rect().grow(-margin)
	return world_pos.clamp(bounds.position, bounds.end)

func _shift_anchor_for_formation(card: CardData, anchor: Vector2, team: int) -> Vector2:
	var candidate: Vector2 = anchor
	var board: Rect2 = board_rect().grow(-8.0)
	var extents: Rect2 = Rect2(card.formation[0], Vector2.ZERO)
	for offset in card.formation:
		extents = extents.expand(offset)
	candidate = candidate.clamp(board.position - extents.position, board.end - extents.end)
	if _all_members_valid(card.formation_at(candidate), team):
		return candidate
	var probe_offsets: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(0.0, TILE_SIZE * 0.5),
		Vector2(0.0, -TILE_SIZE * 0.5),
		Vector2(TILE_SIZE * 0.5, 0.0),
		Vector2(-TILE_SIZE * 0.5, 0.0),
		Vector2(TILE_SIZE * 0.5, TILE_SIZE * 0.5),
		Vector2(-TILE_SIZE * 0.5, TILE_SIZE * 0.5),
		Vector2(TILE_SIZE * 0.5, -TILE_SIZE * 0.5),
		Vector2(-TILE_SIZE * 0.5, -TILE_SIZE * 0.5),
	]
	for delta in probe_offsets:
		var test_anchor: Vector2 = (anchor + delta).clamp(board.position - extents.position, board.end - extents.end)
		if is_valid_spawn_tile(world_to_tile(test_anchor), team) and _all_members_valid(card.formation_at(test_anchor), team):
			return test_anchor
	return anchor

func _all_members_valid(positions: PackedVector2Array, team: int) -> bool:
	for pos in positions:
		if not is_valid_spawn_tile(world_to_tile(pos), team):
			return false
	return true

func _clamp_member_to_valid_spawn(member_pos: Vector2, anchor: Vector2, team: int) -> Vector2:
	var margin_bounds: Rect2 = board_rect().grow(-8.0)
	var clamped: Vector2 = member_pos.clamp(margin_bounds.position, margin_bounds.end)
	if is_valid_spawn_tile(world_to_tile(clamped), team):
		return clamped
	for step in range(1, 9):
		var t: float = float(step) / 8.0
		var pulled: Vector2 = clamped.lerp(anchor, t)
		if is_valid_spawn_tile(world_to_tile(pulled), team):
			return pulled
	return anchor

func _on_tower_died(tower: Tower, team: int, lane: int) -> void:
	_tower_footprints.erase(tower)
	if lane != 0:
		if team == Team.ENEMY:
			_player_pockets[lane] = true
		elif team == Team.PLAYER:
			_enemy_pockets[lane] = true
	queue_redraw()
	layout_changed.emit()

func _on_structure_died(structure: Node2D) -> void:
	_structure_footprints.erase(structure)
	queue_redraw()
	layout_changed.emit()

func _is_lane_path_tile(tile: Vector2i) -> bool:
	if is_river_tile(tile):
		return false
	var on_left_lane: bool = tile.x == 3 and tile.y >= 8 and tile.y <= 23
	var on_right_lane: bool = tile.x == 14 and tile.y >= 8 and tile.y <= 23
	var on_enemy_connector: bool = tile.y == 3 and tile.x >= 3 and tile.x <= 14
	var on_player_connector: bool = tile.y == 28 and tile.x >= 3 and tile.x <= 14
	var on_enemy_branch: bool = (tile.x == 3 or tile.x == 14) and tile.y >= 3 and tile.y <= 5
	var on_player_branch: bool = (tile.x == 3 or tile.x == 14) and tile.y >= 26 and tile.y <= 28
	return on_left_lane or on_right_lane or on_enemy_connector or on_player_connector or on_enemy_branch or on_player_branch

func _draw() -> void:
	var board: Rect2 = board_rect()
	draw_rect(board.grow(10.0), FRAME_OUTER)
	draw_rect(board.grow(6.0), FRAME_TRIM, false, 3.0)
	draw_rect(board.grow(2.0), FRAME_INNER, false, 2.0)

	for row in ROWS:
		if row >= RIVER_ROW_START and row <= RIVER_ROW_END:
			continue
		for col in COLUMNS:
			var tile: Vector2i = Vector2i(col, row)
			var is_even: bool = (col + row) % 2 == 0
			var fill: Color
			if _is_lane_path_tile(tile):
				fill = PATH_LIGHT if is_even else PATH_DARK
			else:
				fill = TILE_LIGHT if is_even else TILE_DARK
			draw_rect(tile_rect(tile), fill)

	for col in range(1, COLUMNS):
		var x: float = BOARD_ORIGIN.x + col * TILE_SIZE
		draw_line(Vector2(x, BOARD_ORIGIN.y), Vector2(x, BOARD_ORIGIN.y + RIVER_ROW_START * TILE_SIZE), GRID_HAIRLINE, 1.0)
		draw_line(Vector2(x, BOARD_ORIGIN.y + (RIVER_ROW_END + 1) * TILE_SIZE), Vector2(x, board.end.y), GRID_HAIRLINE, 1.0)

	for row in range(1, ROWS):
		if row > RIVER_ROW_START and row <= RIVER_ROW_END:
			continue
		var y: float = BOARD_ORIGIN.y + row * TILE_SIZE
		draw_line(Vector2(BOARD_ORIGIN.x, y), Vector2(board.end.x, y), GRID_HAIRLINE, 1.0)

	var mid_x: float = BOARD_ORIGIN.x + (COLUMNS * 0.5) * TILE_SIZE
	draw_line(Vector2(mid_x, BOARD_ORIGIN.y), Vector2(mid_x, BOARD_ORIGIN.y + RIVER_ROW_START * TILE_SIZE), CENTER_DIVIDER, 2.0)
	draw_line(Vector2(mid_x, BOARD_ORIGIN.y + (RIVER_ROW_END + 1) * TILE_SIZE), Vector2(mid_x, board.end.y), CENTER_DIVIDER, 2.0)

	for pedestal in _all_pedestals:
		var rect: Rect2 = footprint_world_rect(pedestal)
		draw_rect(rect, PEDESTAL_FILL)
		draw_rect(rect, PEDESTAL_BORDER, false, 2.0)
		draw_rect(rect.grow(-4.0), PEDESTAL_INNER, false, 1.5)
