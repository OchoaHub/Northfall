extends Node2D

const UNIT_SCENE: PackedScene = preload("res://Unit.tscn")

@onready var battlefield: Node2D = $Battlefield
@onready var player_king: Tower = $Battlefield/PlayerTowers/Player_KingTower
@onready var enemy_king: Tower = $Battlefield/EnemyTowers/Enemy_KingTower
@onready var spawn_zone: SpawnZone = $SpawnZone
@onready var elixir: Elixir = $Elixir
@onready var enemy_commander: EnemyCommander = $EnemyCommander
@onready var elixir_bar: ElixirBar = $UI/ElixirBar
@onready var hand: Hand = $UI/Hand
@onready var end_match_overlay: EndMatchOverlay = $EndMatchOverlay

var fallen_teams: Array[int] = []

func _ready() -> void:
	player_king.get_entity().died.connect(_on_king_died.bind(Team.PLAYER))
	enemy_king.get_entity().died.connect(_on_king_died.bind(Team.ENEMY))
	enemy_commander.deploy_requested.connect(_spawn_squad.bind(enemy_commander.valid_area, Team.ENEMY))
	elixir.changed.connect(_on_elixir_changed)
	hand.card_dragged.connect(_on_card_dragged)
	hand.card_dropped.connect(_on_card_dropped)
	hand.drag_ended.connect(spawn_zone.clear)
	end_match_overlay.restart_requested.connect(_restart_match)
	_on_elixir_changed(elixir.amount)

func can_play(card: CardData, world_position: Vector2) -> bool:
	return fallen_teams.is_empty() and spawn_zone.accepts(card, world_position) and elixir.can_afford(card.elixir_cost)

func _on_card_dragged(card: Card, pointer: Vector2) -> void:
	spawn_zone.preview(card.data, pointer)

func _on_card_dropped(card: Card, pointer: Vector2) -> void:
	if not can_play(card.data, pointer):
		return
	var played: CardData = card.data
	_spawn_squad(played, pointer, spawn_zone.valid_area, Team.PLAYER)
	hand.cycle(card)
	elixir.spend(played.elixir_cost)

func _on_elixir_changed(amount: float) -> void:
	elixir_bar.show_amount(amount)
	hand.show_affordable(elixir)

func _spawn_squad(card: CardData, center: Vector2, area: Rect2, team: int) -> void:
	var positions: PackedVector2Array = card.formation_within(center, area)
	for member in positions.size():
		var unit: Unit = UNIT_SCENE.instantiate()
		unit.configure(card, team, member)
		unit.position = positions[member]
		battlefield.add_child(unit)

func _on_king_died(team: int) -> void:
	if fallen_teams.is_empty():
		_finish_match.call_deferred()
	fallen_teams.append(team)

func _finish_match() -> void:
	hand.cancel_drag()
	get_tree().call_group("projectiles", "queue_free")
	get_tree().call_group("hit_feedback", "reset")
	get_tree().paused = true
	end_match_overlay.show_result(_outcome())

func _outcome() -> EndMatchOverlay.Outcome:
	if fallen_teams.size() > 1:
		return EndMatchOverlay.Outcome.DRAW
	return EndMatchOverlay.Outcome.VICTORY if fallen_teams.has(Team.ENEMY) else EndMatchOverlay.Outcome.DEFEAT

func _restart_match() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
