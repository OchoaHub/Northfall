class_name SpawnZone
extends Node2D

const VALID_COLOR: Color = Color(0.18, 0.85, 0.50)
const INVALID_COLOR: Color = Color(0.92, 0.22, 0.22)
const SPELL_COLOR: Color = Color(0.32, 0.82, 1.0)
const SPELL_ACCENT: Color = Color(1.0, 0.90, 0.36)
const GHOST_SIZE: Vector2 = Vector2(54.0, 54.0)
const RING_RADIUS: float = 26.0

@onready var arena_grid: ArenaGrid = get_tree().get_first_node_in_group("arena_grid")

var _card: CardData = null
var _pointer: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0

func _ready() -> void:
	if arena_grid != null:
		arena_grid.layout_changed.connect(queue_redraw)
	clear()

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()

func accepts(card: CardData, point: Vector2) -> bool:
	if card == null or arena_grid == null:
		return false
	var tile: Vector2i = arena_grid.world_to_tile(point)
	if card.is_spell():
		return arena_grid.is_in_bounds(tile)
	if card.is_structure():
		return arena_grid.is_valid_structure_placement(tile, card.structure_footprint, Team.PLAYER)
	return arena_grid.is_valid_spawn_tile(tile, Team.PLAYER)

func snapped_tile(point: Vector2) -> Vector2i:
	return arena_grid.world_to_tile(point)

func preview(card: CardData, pointer: Vector2) -> void:
	_card = card
	_pointer = pointer
	visible = true
	set_process(true)
	queue_redraw()

func clear() -> void:
	_card = null
	visible = false
	set_process(false)

func _draw() -> void:
	if _card == null or arena_grid == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 6.0)
	var hovered_tile: Vector2i = arena_grid.world_to_tile(_pointer)
	if _card.is_spell():
		_draw_spell_board_overlay(pulse)
		if arena_grid.is_in_bounds(hovered_tile):
			_draw_spell_preview(arena_grid.tile_to_world_center(hovered_tile), pulse)
		elif _pointer.y < arena_grid.board_rect().end.y + RING_RADIUS:
			_draw_out_of_bounds_ghost()
		return
	_draw_tile_overlay(pulse)
	_draw_blocked_footprints()
	if arena_grid.is_in_bounds(hovered_tile):
		if _card.is_structure():
			_draw_structure_preview(hovered_tile, pulse)
		else:
			_draw_target_tile(hovered_tile, pulse)
			_draw_ghost(hovered_tile)
	elif _pointer.y < arena_grid.board_rect().end.y + RING_RADIUS:
		_draw_out_of_bounds_ghost()

func _draw_spell_board_overlay(pulse: float) -> void:
	var board: Rect2 = arena_grid.board_rect()
	draw_rect(board, Color(SPELL_COLOR, 0.08 + 0.04 * pulse))
	draw_rect(board, Color(SPELL_COLOR, 0.55 + 0.2 * pulse), false, 2.5)

func _draw_spell_preview(center: Vector2, pulse: float) -> void:
	var radius: float = _card.spell_radius
	draw_circle(center, radius, Color(SPELL_COLOR, 0.20 + 0.08 * pulse))
	draw_arc(center, radius, 0.0, TAU, 64, Color(SPELL_COLOR, 0.92), 3.5, true)
	draw_arc(center, radius * (0.72 + 0.06 * pulse), 0.0, TAU, 48, Color(SPELL_ACCENT, 0.78), 2.2, true)
	var icon_size: Vector2 = GHOST_SIZE * 1.05
	draw_texture_rect(_card.icon, Rect2(center - icon_size * 0.5, icon_size), false, Color(1.0, 1.0, 1.0, 0.92))

func _draw_tile_overlay(pulse: float) -> void:
	var valid_fill: Color = Color(VALID_COLOR, 0.12 + 0.06 * pulse)
	var valid_grid: Color = Color(VALID_COLOR, 0.42 + 0.15 * pulse)
	var invalid_fill: Color = Color(INVALID_COLOR, 0.22)
	var river_fill: Color = Color(INVALID_COLOR, 0.28)
	for row in ArenaGrid.ROWS:
		for col in ArenaGrid.COLUMNS:
			var tile: Vector2i = Vector2i(col, row)
			var rect: Rect2 = arena_grid.tile_rect(tile)
			if arena_grid.is_valid_spawn_tile(tile, Team.PLAYER):
				draw_rect(rect, valid_fill)
				draw_rect(rect, valid_grid, false, 1.0)
			elif arena_grid.is_river_tile(tile):
				draw_rect(rect, river_fill)
			elif not arena_grid.is_tower_tile(tile) and not arena_grid.is_structure_tile(tile):
				draw_rect(rect, invalid_fill)

func _draw_blocked_footprints() -> void:
	for footprint in arena_grid.living_tower_footprints():
		_draw_blocked_rect(footprint)
	for footprint in arena_grid.living_structure_footprints():
		_draw_blocked_rect(footprint)

func _draw_blocked_rect(footprint: Rect2i) -> void:
	var rect: Rect2 = arena_grid.footprint_world_rect(footprint)
	draw_rect(rect, Color(INVALID_COLOR, 0.36))
	draw_rect(rect, Color(INVALID_COLOR, 0.88), false, 2.5)
	for row in range(footprint.position.y, footprint.end.y):
		for col in range(footprint.position.x, footprint.end.x):
			draw_rect(arena_grid.tile_rect(Vector2i(col, row)), Color(INVALID_COLOR, 0.45), false, 1.0)

func _draw_structure_preview(tile: Vector2i, pulse: float) -> void:
	var footprint: Rect2i = arena_grid.structure_footprint_at(tile, _card.structure_footprint)
	var is_valid: bool = arena_grid.is_valid_structure_placement(tile, _card.structure_footprint, Team.PLAYER)
	var color: Color = VALID_COLOR if is_valid else INVALID_COLOR
	var rect: Rect2 = arena_grid.footprint_world_rect(footprint)
	var center: Vector2 = rect.get_center()
	draw_rect(rect, Color(color, 0.36 + 0.16 * pulse))
	draw_rect(rect, Color(1.0, 1.0, 1.0, 0.92) if is_valid else Color(INVALID_COLOR, 0.95), false, 2.5)
	if is_valid and _card.root_range > 0.0:
		draw_arc(center, _card.root_range, 0.0, TAU, 56, Color(VALID_COLOR, 0.42), 2.0, true)
	_draw_member(center, color)
	if not is_valid:
		_draw_invalid_marker(center)

func _draw_target_tile(tile: Vector2i, pulse: float) -> void:
	var is_valid: bool = arena_grid.is_valid_spawn_tile(tile, Team.PLAYER)
	var color: Color = VALID_COLOR if is_valid else INVALID_COLOR
	var rect: Rect2 = arena_grid.tile_rect(tile)
	draw_rect(rect, Color(color, 0.38 + 0.18 * pulse))
	draw_rect(rect, Color(1.0, 1.0, 1.0, 0.9) if is_valid else Color(INVALID_COLOR, 0.95), false, 2.5)

func _draw_ghost(tile: Vector2i) -> void:
	var is_valid: bool = arena_grid.is_valid_spawn_tile(tile, Team.PLAYER)
	var color: Color = VALID_COLOR if is_valid else INVALID_COLOR
	var tile_center: Vector2 = arena_grid.tile_to_world_center(tile)
	var positions: PackedVector2Array = arena_grid.resolve_formation(_card, tile, Team.PLAYER) if is_valid else _card.formation_at(tile_center)
	for member_position in positions:
		_draw_member(member_position, color)
	if is_valid:
		return
	_draw_invalid_marker(tile_center)

func _draw_out_of_bounds_ghost() -> void:
	for member_position in _card.formation_at(_pointer):
		_draw_member(member_position, INVALID_COLOR)
	_draw_invalid_marker(_pointer)

func _draw_invalid_marker(center: Vector2) -> void:
	var diagonal: Vector2 = Vector2.ONE.normalized() * (RING_RADIUS * 0.9)
	draw_line(center - diagonal, center + diagonal, INVALID_COLOR, 5.0, true)
	draw_line(center + Vector2(-diagonal.x, diagonal.y), center + Vector2(diagonal.x, -diagonal.y), INVALID_COLOR, 5.0, true)
	var font: Font = ThemeDB.fallback_font
	var text_position: Vector2 = center + Vector2(-100.0, -RING_RADIUS - 10.0)
	draw_string_outline(font, text_position, "INVALID TILE", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 18, 6, Color(0.1, 0.03, 0.05))
	draw_string(font, text_position, "INVALID TILE", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 18, Color.WHITE)

func _draw_member(center: Vector2, color: Color) -> void:
	var radius: float = RING_RADIUS * _card.visual_scale
	var size: Vector2 = GHOST_SIZE * _card.visual_scale
	draw_circle(center, radius, Color(color, 0.32))
	draw_texture_rect(_card.icon, Rect2(center - size * 0.5, size), false, Color(1.0, 1.0, 1.0, 0.88))
	draw_arc(center, radius, 0.0, TAU, 48, color, 3.5, true)
