class_name EnemyCommander
extends Node

signal deploy_requested(card: CardData, deploy_position: Vector2)

const HAND_SIZE: int = 4
const LANES: Array[float] = [200.0, 600.0]
const LANE_SPREAD: float = 40.0
const LANE_DIVIDER: float = 400.0
const ALERT_LINE: float = 640.0
const DEPLOY_FRONT: float = 440.0
const DEPLOY_BACK: float = 340.0
const INTERCEPT_DISTANCE: float = 80.0

@export var cards: Array[CardData] = []
@export var valid_area: Rect2 = Rect2(40.0, 60.0, 720.0, 400.0)
@export var first_move_delay: float = 2.5
@export var think_interval: float = 1.2
@export var attack_elixir: float = 9.0
@export var defense_confidence: float = 1.2

@onready var elixir: Elixir = $Elixir
@onready var game_manager: Node = get_tree().get_first_node_in_group("game_manager")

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
	var lane: float = _most_threatened_lane()
	if _is_overrun(lane):
		_defend(lane, playable)
	elif elixir.amount >= attack_elixir:
		_attack(playable)

func _defend(lane: float, playable: Array[CardData]) -> void:
	var intruders: Array[Unit] = _intruders_in(lane)
	var front: Unit = intruders[0]
	for intruder in intruders:
		if intruder.global_position.y < front.global_position.y:
			front = intruder
	_deploy(_cheapest_counter(lane, playable), lane, front.global_position.y - INTERCEPT_DISTANCE)

func _attack(playable: Array[CardData]) -> void:
	var lane: float = _best_attack_lane()
	var has_vanguard: bool = not _defenders_in(lane).is_empty()
	var chosen: CardData = playable[0]
	for card in playable:
		var is_better: bool = card.damage_per_second() > chosen.damage_per_second() if has_vanguard else card.total_health() > chosen.total_health()
		if is_better:
			chosen = card
	_deploy(chosen, lane, DEPLOY_BACK if has_vanguard else DEPLOY_FRONT)

func _deploy(card: CardData, lane: float, y: float) -> void:
	_hand[_hand.find(card)] = _deck.draw()
	_deck.recycle(card)
	elixir.spend(card.elixir_cost)
	var x: float = lane + randf_range(-LANE_SPREAD, LANE_SPREAD)
	deploy_requested.emit(card, Vector2(x, clampf(y, DEPLOY_BACK, DEPLOY_FRONT)))

func _cheapest_counter(lane: float, playable: Array[CardData]) -> CardData:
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

func _most_threatened_lane() -> float:
	var left: float = _strength_of(_intruders_in(LANES[0]))
	var right: float = _strength_of(_intruders_in(LANES[1]))
	return LANES[0] if left > right else LANES[1]

func _is_overrun(lane: float) -> bool:
	var threat: float = _strength_of(_intruders_in(lane))
	return threat > 0.0 and _strength_of(_defenders_in(lane)) < threat * defense_confidence

func _best_attack_lane() -> float:
	var left: float = _tower_health_in(LANES[0])
	var right: float = _tower_health_in(LANES[1])
	if is_equal_approx(left, right):
		return LANES.pick_random()
	return LANES[0] if left < right else LANES[1]

func _tower_health_in(lane: float) -> float:
	for combatant in game_manager.get_allies_of(Team.PLAYER):
		if combatant is Tower and is_equal_approx(combatant.global_position.x, lane):
			return combatant.get_entity().health
	return 0.0

func _intruders_in(lane: float) -> Array[Unit]:
	return _units_in(lane, Team.PLAYER)

func _defenders_in(lane: float) -> Array[Unit]:
	return _units_in(lane, Team.ENEMY)

func _units_in(lane: float, team: int) -> Array[Unit]:
	var units: Array[Unit] = []
	for combatant in game_manager.get_allies_of(team):
		var is_same_side: bool = (combatant.global_position.x < LANE_DIVIDER) == (lane < LANE_DIVIDER)
		if combatant is Unit and is_same_side and combatant.global_position.y < ALERT_LINE:
			units.append(combatant)
	return units

func _strength_of(units: Array[Unit], reinforcement: CardData = null) -> float:
	var health: float = reinforcement.total_health() if reinforcement != null else 0.0
	var damage_rate: float = reinforcement.damage_per_second() if reinforcement != null else 0.0
	for unit in units:
		health += unit.get_entity().health
		damage_rate += unit.card.damage_per_second() / unit.card.squad_size()
	return health * damage_rate
