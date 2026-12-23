extends Node2D

const PLAYER_TEAM: int = 1
const ENEMY_TEAM: int = 2
const MAX_ELIXIR: float = 10.0
const STARTING_ELIXIR: float = 5.0
const ELIXIR_REGEN_PER_SECOND: float = 0.8
const SPAWN_LINE_Y: float = 560.0
const MAX_SPAWN_Y: float = 1020.0
const MIN_SPAWN_X: float = 40.0
const MAX_SPAWN_X: float = 760.0
const ENEMY_INITIAL_DELAY: float = 2.5
const ENEMY_SPAWN_INTERVAL: float = 4.0

const UNIT_SCENE: PackedScene = preload("res://Unit.tscn")

const ENEMY_ARCHETYPES: Array[Dictionary] = [
	{
		"unit_name": "Knight",
		"max_health": 120,
		"damage": 18,
		"speed": 140.0,
		"attack_range": 36.0,
		"attack_cooldown": 0.9,
		"visual_scale": 1.0,
	},
	{
		"unit_name": "Scout",
		"max_health": 70,
		"damage": 14,
		"speed": 225.0,
		"attack_range": 32.0,
		"attack_cooldown": 0.65,
		"visual_scale": 0.82,
	},
	{
		"unit_name": "Tank",
		"max_health": 250,
		"damage": 24,
		"speed": 95.0,
		"attack_range": 40.0,
		"attack_cooldown": 1.3,
		"visual_scale": 1.25,
	},
	{
		"unit_name": "Archer",
		"max_health": 80,
		"damage": 16,
		"speed": 150.0,
		"attack_range": 220.0,
		"attack_cooldown": 0.85,
		"visual_scale": 0.9,
	},
]

@onready var battlefield: Node2D = $Battlefield
@onready var player_king: StaticBody2D = $PlayerTowers/Player_KingTower
@onready var enemy_king: StaticBody2D = $EnemyTowers/Enemy_KingTower
@onready var elixir_bar: ProgressBar = $UI/ElixirBar
@onready var elixir_label: Label = $UI/ElixirLabel
@onready var end_match_overlay: Control = $UI/EndMatchOverlay
@onready var result_label: Label = $UI/EndMatchOverlay/CenterContainer/Panel/VBoxContainer/ResultLabel
@onready var restart_button: Button = $UI/EndMatchOverlay/CenterContainer/Panel/VBoxContainer/RestartButton
@onready var hand_cards: Array[Control] = [
	$UI/Card1,
	$UI/Card2,
	$UI/Card3,
	$UI/Card4,
]

var elixir: float = STARTING_ELIXIR
var enemy_spawn_timer: float = ENEMY_INITIAL_DELAY
var match_ended: bool = false

func _ready() -> void:
	player_king.get_entity().died.connect(_on_player_king_died)
	enemy_king.get_entity().died.connect(_on_enemy_king_died)
	restart_button.pressed.connect(_on_restart_pressed)
	end_match_overlay.visible = false
	elixir_bar.max_value = MAX_ELIXIR
	_refresh_elixir_ui()

func _process(delta: float) -> void:
	if match_ended:
		return
	_regenerate_elixir(delta)
	_process_enemy_ai(delta)

func can_afford(cost: int) -> bool:
	return elixir >= float(cost)

func is_valid_player_spawn(world_position: Vector2) -> bool:
	return (
		world_position.x >= MIN_SPAWN_X
		and world_position.x <= MAX_SPAWN_X
		and world_position.y >= SPAWN_LINE_Y
		and world_position.y <= MAX_SPAWN_Y
	)

func try_play_card(card: Control, world_position: Vector2) -> bool:
	if match_ended:
		return false
	if card.unit_scene == null:
		return false
	if not is_valid_player_spawn(world_position):
		return false
	if not can_afford(card.elixir_cost):
		return false
	elixir = maxf(elixir - float(card.elixir_cost), 0.0)
	_spawn_unit(card.unit_scene, card.get_unit_stats(), world_position, PLAYER_TEAM)
	_refresh_elixir_ui()
	return true

func _regenerate_elixir(delta: float) -> void:
	if elixir < MAX_ELIXIR:
		elixir = minf(elixir + ELIXIR_REGEN_PER_SECOND * delta, MAX_ELIXIR)
		_refresh_elixir_ui()

func _refresh_elixir_ui() -> void:
	elixir_bar.value = elixir
	elixir_label.text = "Elixir: %d / %d" % [int(floor(elixir)), int(MAX_ELIXIR)]
	for card in hand_cards:
		if card.has_method("set_affordable"):
			card.set_affordable(can_afford(card.elixir_cost))

func _process_enemy_ai(delta: float) -> void:
	enemy_spawn_timer -= delta
	if enemy_spawn_timer > 0.0:
		return
	enemy_spawn_timer = ENEMY_SPAWN_INTERVAL
	var archetype: Dictionary = ENEMY_ARCHETYPES[randi() % ENEMY_ARCHETYPES.size()]
	var spawn_position := _pick_enemy_spawn_position()
	_spawn_unit(UNIT_SCENE, archetype, spawn_position, ENEMY_TEAM)

func _pick_enemy_spawn_position() -> Vector2:
	var lane_x: float = randf_range(160.0, 260.0) if randi() % 2 == 0 else randf_range(540.0, 640.0)
	var spawn_y: float = randf_range(290.0, 450.0)
	return Vector2(lane_x, spawn_y)

func _spawn_unit(unit_scene: PackedScene, stats: Dictionary, world_position: Vector2, assigned_team: int) -> void:
	var unit := unit_scene.instantiate()
	if unit.has_method("configure"):
		unit.configure(stats, assigned_team)
	unit.global_position = world_position
	battlefield.add_child(unit)

func _on_player_king_died() -> void:
	_finish_match(false)

func _on_enemy_king_died() -> void:
	_finish_match(true)

func _finish_match(player_won: bool) -> void:
	if match_ended:
		return
	match_ended = true
	result_label.text = "VICTORY" if player_won else "DEFEAT"
	result_label.modulate = Color(0.35, 0.9, 0.5, 1.0) if player_won else Color(1.0, 0.35, 0.35, 1.0)
	end_match_overlay.visible = true
	get_tree().paused = true

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
