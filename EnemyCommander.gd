class_name EnemyCommander
extends Node

signal deploy_requested(card: CardData, deploy_tile: Vector2i)

const HAND_SIZE: int = 4
const LANES: Array[int] = [-1, 1]
const LEFT_LANE_COL: int = 3
const RIGHT_LANE_COL: int = 14
const LANE_COL_SPREAD: int = 1
const ALERT_ROW: int = 18
const DEPLOY_FRONT_ROW: int = 13
const DEPLOY_BACK_ROW: int = 10
const POCKET_DEPLOY_ROW: int = 18
const INTERCEPT_ROWS: int = 2

@export var cards: Array[CardData] = []
@export var first_move_delay: float = 2.5
@export var think_interval: float = 1.2
@export var attack_elixir: float = 9.0
@export var defense_confidence: float = 1.2

@onready var elixir: Elixir = $Elixir
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")
@onready var arena_grid: ArenaGrid = get_tree().get_first_node_in_group("arena_grid")

var _deck: Deck = null
var _hand: Array[CardData] = []
var _time_to_think: float = 0.0

func _ready() -> void:
	_time_to_think = first_move_delay
	_deck = Deck.new(cards)
	for slot in HAND_SIZE:
		_hand.append(_deck.draw())

func _process(delta: float) -> void:
	_time_to_think -= delta
	if _time_to_think <= 0.0:
		_time_to_think = think_interval
		_think()

func _think() -> void:
	var playable: Array[CardData] = _hand.filter(func(card: CardData) -> bool: return elixir.can_afford(card.elixir_cost))
	if playable.is_empty():
		return
	var lane: int = _most_threatened_lane()
	if _is_overrun(lane):
		_defend(lane, playable)
	elif elixir.amount >= attack_elixir:
		_attack(playable)

func _defend(lane: int, playable: Array[CardData]) -> void:
	var intruders: Array[Unit] = _intruders_in(lane)
	var front: Unit = intruders[0]
	for intruder in intruders:
		if intruder.global_position.y < front.global_position.y:
			front = intruder
	var front_tile: Vector2i = arena_grid.world_to_tile(front.global_position)
	var target_row: int = clampi(front_tile.y - INTERCEPT_ROWS, DEPLOY_BACK_ROW, DEPLOY_FRONT_ROW)
	_deploy(_cheapest_counter(lane, playable), lane, target_row)

func _attack(playable: Array[CardData]) -> void:
	var lane: int = _best_attack_lane()
	var has_vanguard: bool = not _defenders_in(lane).is_empty()
	var chosen: CardData = playable[0]
	for card in playable:
		var is_better: bool = card.damage_per_second() > chosen.damage_per_second() if has_vanguard else card.total_health() > chosen.total_health()
		if is_better:
			chosen = card
	var target_row: int = DEPLOY_BACK_ROW if has_vanguard else DEPLOY_FRONT_ROW
	if arena_grid.is_pocket_unlocked(Team.ENEMY, lane):
		target_row = POCKET_DEPLOY_ROW
	_deploy(chosen, lane, target_row)

func _deploy(card: CardData, lane: int, row: int) -> void:
	var base_col: int = LEFT_LANE_COL if lane < 0 else RIGHT_LANE_COL
	var desired: Vector2i = Vector2i(base_col + randi_range(-LANE_COL_SPREAD, LANE_COL_SPREAD), row)
	var tile: Vector2i = arena_grid.nearest_valid_spawn_tile(desired, Team.ENEMY)
	if tile.x < 0:
		return
	_hand[_hand.find(card)] = _deck.draw()
	_deck.recycle(card)
	elixir.spend(card.elixir_cost)
	deploy_requested.emit(card, tile)

func _cheapest_counter(lane: int, playable: Array[CardData]) -> CardData:
	var threat: float = _strength_of(_intruders_in(lane))
	var defenders: Array[Unit] = _defenders_in(lane)
	var strongest: CardData = playable[0]
	var cheapest: CardData = null
	for card in playable:
		if _strength_of(defenders, card) > _strength_of(defenders, strongest):
			strongest = card
		var is_enough: bool = _strength_of(defenders, card) >= threat * defense_confidence
		if is_enough and (cheapest == null or card.elixir_cost < cheapest.elixir_cost):
			cheapest = card
	return cheapest if cheapest != null else strongest

func _most_threatened_lane() -> int:
	var left: float = _strength_of(_intruders_in(-1))
	var right: float = _strength_of(_intruders_in(1))
	return -1 if left > right else 1

func _is_overrun(lane: int) -> bool:
	var threat: float = _strength_of(_intruders_in(lane))
	return threat > 0.0 and _strength_of(_defenders_in(lane)) < threat * defense_confidence

func _best_attack_lane() -> int:
	var left: float = _tower_health_in(-1)
	var right: float = _tower_health_in(1)
	if is_equal_approx(left, right):
		return LANES.pick_random()
	return -1 if left < right else 1

func _tower_health_in(lane: int) -> float:
	var target_rect: Rect2i = ArenaGrid.PLAYER_LEFT_TOWER_RECT if lane < 0 else ArenaGrid.PLAYER_RIGHT_TOWER_RECT
	var target_x: float = arena_grid.footprint_world_center(target_rect).x
	for combatant in game_manager.get_allies_of(Team.PLAYER):
		if combatant is Tower and absf(combatant.global_position.x - target_x) < ArenaGrid.TILE_SIZE:
			return combatant.get_entity().health
	return 0.0

func _intruders_in(lane: int) -> Array[Unit]:
	return _units_in(lane, Team.PLAYER)

func _defenders_in(lane: int) -> Array[Unit]:
	return _units_in(lane, Team.ENEMY)

func _units_in(lane: int, team: int) -> Array[Unit]:
	var units: Array[Unit] = []
	var divider_x: float = arena_grid.board_rect().get_center().x
	var alert_y: float = ArenaGrid.BOARD_ORIGIN.y + ALERT_ROW * ArenaGrid.TILE_SIZE
	for combatant in game_manager.get_allies_of(team):
		var is_same_side: bool = (combatant.global_position.x < divider_x) == (lane < 0)
		if combatant is Unit and is_same_side and combatant.global_position.y < alert_y:
			units.append(combatant)
	return units

func _strength_of(units: Array[Unit], reinforcement: CardData = null) -> float:
	var health: float = reinforcement.total_health() if reinforcement != null else 0.0
	var damage_rate: float = reinforcement.damage_per_second() if reinforcement != null else 0.0
	for unit in units:
		health += unit.get_entity().health
		damage_rate += unit.card.damage_per_second() / unit.card.squad_size()
	return health * damage_rate
