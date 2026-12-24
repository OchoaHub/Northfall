extends Node2D

const UNIT_SCENE: PackedScene = preload("res://Unit.tscn")
const STRUCTURE_SCENE: PackedScene = preload("res://Structure.tscn")

@onready var arena_grid: ArenaGrid = $ArenaGrid
@onready var battlefield: Node2D = $Battlefield
@onready var player_left_tower: Tower = $Battlefield/PlayerTowers/Player_LeftTower
@onready var player_right_tower: Tower = $Battlefield/PlayerTowers/Player_RightTower
@onready var player_king: Tower = $Battlefield/PlayerTowers/Player_KingTower
@onready var enemy_left_tower: Tower = $Battlefield/EnemyTowers/Enemy_LeftTower
@onready var enemy_right_tower: Tower = $Battlefield/EnemyTowers/Enemy_RightTower
@onready var enemy_king: Tower = $Battlefield/EnemyTowers/Enemy_KingTower
@onready var spawn_zone: SpawnZone = $SpawnZone
@onready var elixir: Elixir = $Elixir
@onready var enemy_commander: EnemyCommander = $EnemyCommander
@onready var elixir_bar: ElixirBar = $UI/ElixirBar
@onready var hand: Hand = $UI/Hand
@onready var match_timer: MatchTimer = $UI/MatchTimer
@onready var end_match_overlay: EndMatchOverlay = $EndMatchOverlay
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")

var fallen_teams: Array[int] = []
var match_finished: bool = false

func _ready() -> void:
	_register_towers()
	player_king.get_entity().died.connect(_on_king_died.bind(Team.PLAYER))
	enemy_king.get_entity().died.connect(_on_king_died.bind(Team.ENEMY))
	enemy_commander.deploy_requested.connect(_deploy_card_on_tile.bind(Team.ENEMY))
	elixir.changed.connect(_on_elixir_changed)
	hand.card_dragged.connect(_on_card_dragged)
	hand.card_dropped.connect(_on_card_dropped)
	hand.drag_ended.connect(spawn_zone.clear)
	match_timer.expired.connect(_on_time_expired)
	end_match_overlay.restart_requested.connect(_restart_match)
	_on_elixir_changed(elixir.amount)

func _register_towers() -> void:
	arena_grid.register_tower(player_left_tower, ArenaGrid.PLAYER_LEFT_TOWER_RECT, -1)
	arena_grid.register_tower(player_right_tower, ArenaGrid.PLAYER_RIGHT_TOWER_RECT, 1)
	arena_grid.register_tower(player_king, ArenaGrid.PLAYER_KING_TOWER_RECT, 0)
	arena_grid.register_tower(enemy_left_tower, ArenaGrid.ENEMY_LEFT_TOWER_RECT, -1)
	arena_grid.register_tower(enemy_right_tower, ArenaGrid.ENEMY_RIGHT_TOWER_RECT, 1)
	arena_grid.register_tower(enemy_king, ArenaGrid.ENEMY_KING_TOWER_RECT, 0)

func can_play(card: CardData, world_position: Vector2) -> bool:
	return not match_finished and fallen_teams.is_empty() and spawn_zone.accepts(card, world_position) and elixir.can_afford(card.elixir_cost)

func _on_card_dragged(card: Card, pointer: Vector2) -> void:
	spawn_zone.preview(card.data, pointer)

func _on_card_dropped(card: Card, pointer: Vector2) -> void:
	if not can_play(card.data, pointer):
		return
	var played: CardData = card.data
	var tile: Vector2i = arena_grid.world_to_tile(pointer)
	_deploy_card_on_tile(played, tile, Team.PLAYER)
	hand.cycle(card)
	elixir.spend(played.elixir_cost)

func _on_elixir_changed(amount: float) -> void:
	elixir_bar.show_amount(amount)
	hand.show_affordable(elixir)

func _deploy_card_on_tile(card: CardData, tile: Vector2i, team: int) -> void:
	if card.is_spell():
		var center: Vector2 = arena_grid.tile_to_world_center(tile)
		SpellEffect.cast(battlefield, game_manager, card, center, team)
		return
	if card.is_structure():
		var footprint: Rect2i = arena_grid.structure_footprint_at(tile, card.structure_footprint)
		var structure: Structure = STRUCTURE_SCENE.instantiate()
		structure.configure(card, team)
		battlefield.add_child(structure)
		arena_grid.register_structure(structure, footprint)
		return
	_spawn_squad_on_tile(card, tile, team)

func _spawn_squad_on_tile(card: CardData, tile: Vector2i, team: int) -> void:
	var positions: PackedVector2Array = arena_grid.resolve_formation(card, tile, team)
	for member in positions.size():
		var unit: Unit = UNIT_SCENE.instantiate()
		unit.configure(card, team, member)
		unit.position = positions[member]
		battlefield.add_child(unit)

func _on_king_died(team: int) -> void:
	if not match_finished and fallen_teams.is_empty():
		_finish_match.call_deferred()
	fallen_teams.append(team)

func _on_time_expired() -> void:
	if not match_finished and fallen_teams.is_empty():
		_finish_match.call_deferred()

func _finish_match() -> void:
	if match_finished:
		return
	match_finished = true
	hand.cancel_drag()
	get_tree().call_group("projectiles", "queue_free")
	get_tree().call_group("hit_feedback", "reset")
	get_tree().paused = true
	end_match_overlay.show_result(_outcome(), fallen_teams.is_empty())

func _outcome() -> EndMatchOverlay.Outcome:
	if not fallen_teams.is_empty():
		if fallen_teams.size() > 1:
			return EndMatchOverlay.Outcome.DRAW
		return EndMatchOverlay.Outcome.VICTORY if fallen_teams.has(Team.ENEMY) else EndMatchOverlay.Outcome.DEFEAT
	return _timeout_outcome()

func _timeout_outcome() -> EndMatchOverlay.Outcome:
	var player: Dictionary = _tower_summary(Team.PLAYER)
	var enemy: Dictionary = _tower_summary(Team.ENEMY)
	if player.count != enemy.count:
		return EndMatchOverlay.Outcome.VICTORY if player.count > enemy.count else EndMatchOverlay.Outcome.DEFEAT
	if player.health != enemy.health:
		return EndMatchOverlay.Outcome.VICTORY if player.health > enemy.health else EndMatchOverlay.Outcome.DEFEAT
	return EndMatchOverlay.Outcome.DRAW

func _tower_summary(team: int) -> Dictionary:
	var count: int = 0
	var health: int = 0
	for tower: Tower in get_tree().get_nodes_in_group("towers"):
		if tower.team == team and tower.get_entity().is_alive():
			count += 1
			health += tower.get_entity().health
	return {"count": count, "health": health}

func _restart_match() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
