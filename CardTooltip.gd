class_name CardTooltip
extends PanelContainer

const SCREEN_MARGIN: float = 12.0
const GAP: float = 10.0

@onready var name_label: Label = $Lines/NameLabel
@onready var role_label: Label = $Lines/RoleLabel
@onready var stats_label: Label = $Lines/StatsLabel
@onready var description_label: Label = $Lines/DescriptionLabel
@onready var delay: Timer = $Delay

var _anchor: Vector2 = Vector2.ZERO

func _ready() -> void:
	visible = false
	delay.timeout.connect(_appear)

func request(card: CardData, anchor: Vector2) -> void:
	name_label.text = card.card_name
	role_label.text = "%s · Objetivo: %s" % [card.role, card.target_type]
	stats_label.text = _describe_stats(card)
	description_label.text = card.description
	_anchor = anchor
	delay.start()

func dismiss() -> void:
	delay.stop()
	visible = false

func _appear() -> void:
	visible = true
	reset_size()
	var x: float = _anchor.x - size.x * 0.5
	var limit: float = get_viewport_rect().size.x - size.x - SCREEN_MARGIN
	global_position = Vector2(clampf(x, SCREEN_MARGIN, limit), _anchor.y - size.y - GAP)

func _describe_stats(card: CardData) -> String:
	if card.is_spell():
		var radius_tiles: float = card.spell_radius / ArenaGrid.TILE_SIZE
		return "Daño %d   A torres %d   Radio %.1f cas." % [card.damage, card.tower_damage(), radius_tiles]
	if card.is_structure():
		return "Vida %d   Duración %d s   Raíz cada %.0f s" % [card.max_health, int(round(card.structure_lifetime)), card.root_interval]
	var health: String = str(card.max_health)
	if card.squad_size() > 1:
		health = "%d x %d" % [card.squad_size(), card.max_health]
	return "Vida %s   Daño %d   Ataque cada %.2f s" % [health, card.damage, card.attack_cooldown]
