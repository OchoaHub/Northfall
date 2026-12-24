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
const STRUCTURE_ROW: int = 11
const POCKET_DEPLOY_ROW: int = 18
const INTERCEPT_ROWS: int = 2
const SPELL_MIN_CLUSTER: int = 2

@export var cards: Array[CardData] = []
@export var first_move_delay: float = 2.5
@export var think_interval: float = 1.2
@export var attack_elixir: float = 8.5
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
	if _try_cast_spell(playable):
		return
	var lane: int = _most_threatened_lane()
	if _is_overrun(lane):
		_defend(lane, playable)
	elif elixir.amount >= attack_elixir:
		_attack(playable)

func _try_cast_spell(playable: Array[CardData]) -> bool:
	var spell: CardData = _find_card_of_kind(playable, CardData.CardKind.SPELL)
	if spell == null:
		return false
	var low_tower: Tower = _find_finishable_player_tower(spell)
	if low_tower != null:
		_commit_play(spell, arena_grid.world_to_tile(low_tower.global_position))
		return true
	var best_cluster_center: Vector2 = _find_best_spell_cluster(spell)
	if best_cluster_center != Vector2.ZERO:
		_commit_play(spell, arena_grid.world_to_tile(best_cluster_center))
		return true
	return false

func _find_finishable_player_tower(spell: CardData) -> Tower:
	var threshold: int = spell.tower_damage()
	for combatant in game_manager.get_allies_of(Team.PLAYER):
		if combatant is Tower and combatant.get_entity().health <= threshold:
			return combatant
	return null

func _find_best_spell_cluster(spell: CardData) -> Vector2:
	var best_pos: Vector2 = Vector2.ZERO
	var best_count: int = SPELL_MIN_CLUSTER - 1
	var player_units: Array[Node2D] = game_manager.get_allies_of(Team.PLAYER).filter(func(node: Node2D) -> bool: return node is Unit or node is Structure)
	for candidate in player_units:
		var hits: Array[Node2D] = game_manager.get_enemies_in_radius(candidate.global_position, Team.ENEMY, spell.spell_radius)
		var unit_hits: int = 0
		for hit in hits:
			if hit is Unit or hit is Structure:
				unit_hits += 1
		if unit_hits > best_count:
			best_count = unit_hits
			best_pos = candidate.global_position
	return best_pos

func _defend(lane: int, playable: Array[CardData]) -> void:
	var intruders: Array[Unit] = _intruders_in(lane)
	if intruders.is_empty():
		return
	var structure: CardData = _find_card_of_kind(playable, CardData.CardKind.STRUCTURE)
	if structure != null and not _has_living_enemy_structure() and _has_ground_intruders(intruders):
		if _deploy_structure(structure, lane):
			return
	var has_air_threat: bool = _has_air_intruders(intruders)
	var troops: Array[CardData] = playable.filter(func(card: CardData) -> bool: return card.is_troop())
	if troops.is_empty():
		return
	var front: Unit = intruders[0]
	for intruder in intruders:
		if intruder.global_position.y < front.global_position.y:
			front = intruder
	var front_tile: Vector2i = arena_grid.world_to_tile(front.global_position)
	var target_row: int = clampi(front_tile.y - INTERCEPT_ROWS, DEPLOY_BACK_ROW, DEPLOY_FRONT_ROW)
	var chosen: CardData = _cheapest_counter(lane, troops, has_air_threat)
	_deploy_troop(chosen, lane, target_row)

func _attack(playable: Array[CardData]) -> void:
	var lane: int = _best_attack_lane()
	var structure: CardData = _find_card_of_kind(playable, CardData.CardKind.STRUCTURE)
	if structure != null and not _has_living_enemy_structure() and randf() < 0.45:
		if _deploy_structure(structure, lane):
			return
	var troops: Array[CardData] = playable.filter(func(card: CardData) -> bool: return card.is_troop())
	if troops.is_empty():
		return
	var has_vanguard: bool = not _defenders_in(lane).is_empty()
	var chosen: CardData = troops[0]
	for card in troops:
		var is_better: bool = card.damage_per_second() > chosen.damage_per_second() if has_vanguard else card.total_health() > chosen.total_health()
		if is_better:
			chosen = card
	var target_row: int = DEPLOY_BACK_ROW if has_vanguard else DEPLOY_FRONT_ROW
	if arena_grid.is_pocket_unlocked(Team.ENEMY, lane):
		target_row = POCKET_DEPLOY_ROW
	_deploy_troop(chosen, lane, target_row)

func _deploy_structure(card: CardData, lane: int) -> bool:
	var col: int = 6 if lane < 0 else 11
	var desired: Vector2i = Vector2i(col, STRUCTURE_ROW)
	var tile: Vector2i = arena_grid.nearest_valid_structure_tile(desired, card.structure_footprint, Team.ENEMY)
	if tile.x < 0:
		return false
	_commit_play(card, tile)
	return true

func _deploy_troop(card: CardData, lane: int, row: int) -> void:
	var base_col: int = LEFT_LANE_COL if lane < 0 else RIGHT_LANE_COL
	var desired: Vector2i = Vector2i(base_col + randi_range(-LANE_COL_SPREAD, LANE_COL_SPREAD), row)
	var tile: Vector2i = arena_grid.nearest_valid_spawn_tile(desired, Team.ENEMY)
	if tile.x < 0:
		return
	_commit_play(card, tile)

func _commit_play(card: CardData, tile: Vector2i) -> void:
	var slot: int = _hand.find(card)
	if slot < 0:
		return
	_hand[slot] = _deck.draw()
	_deck.recycle(card)
	elixir.spend(card.elixir_cost)
	deploy_requested.emit(card, tile)

func _find_card_of_kind(playable: Array[CardData], kind: CardData.CardKind) -> CardData:
	for card in playable:
		if card.kind == kind:
			return card
	return null

func _has_living_enemy_structure() -> bool:
	for combatant in game_manager.get_allies_of(Team.ENEMY):
		if combatant is Structure:
			return true
	return false

func _has_air_intruders(intruders: Array[Unit]) -> bool:
	for unit in intruders:
		if unit.is_flying_unit():
			return true
	return false

func _has_ground_intruders(intruders: Array[Unit]) -> bool:
	for unit in intruders:
		if not unit.is_flying_unit():
			return true
	return false

func _cheapest_counter(lane: int, playable: Array[CardData], prefer_air_counter: bool) -> CardData:
	var pool: Array[CardData] = playable
	if prefer_air_counter:
		var air_counters: Array[CardData] = playable.filter(func(card: CardData) -> bool: return card.targets_air)
		if not air_counters.is_empty():
			pool = air_counters
	var threat: float = _strength_of(_intruders_in(lane))
	var defenders: Array[Unit] = _defenders_in(lane)
	var strongest: CardData = pool[0]
	var cheapest: CardData = null
	for card in pool:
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
