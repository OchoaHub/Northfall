class_name CardData
extends Resource

enum CardKind {
	TROOP,
	SPELL,
	STRUCTURE,
}

const BASE_BODY_RADIUS: float = 24.0

@export var card_name: String = ""
@export var role: String = ""
@export var target_type: String = ""
@export_multiline var description: String = ""
@export var kind: CardKind = CardKind.TROOP
@export var icon: Texture2D
@export var enemy_icon: Texture2D
@export_range(0, 10) var elixir_cost: int = 3
@export var max_health: int = 120
@export var damage: int = 18
@export var speed: float = 140.0
@export var attack_range: float = 36.0
@export var attack_cooldown: float = 0.9
@export var is_flying: bool = false
@export var targets_air: bool = false
@export var spell_radius: float = 0.0
@export var tower_damage_ratio: float = 1.0
@export var structure_footprint: Vector2i = Vector2i(2, 2)
@export var structure_lifetime: float = 38.0
@export var root_interval: float = 4.0
@export var root_duration: float = 2.2
@export var root_range: float = 145.0
@export var revive_health_ratio: float = 0.0
@export var revive_delay: float = 1.0
@export var death_heal_radius: float = 0.0
@export var death_heal_amount: int = 0
@export var projectile_art: Texture2D
@export var sprite_frames: SpriteFrames
@export var animated_scale: float = 0.56
@export var visual_scale: float = 1.0
@export var formation: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
@export var walk_bob_height: float = 0.0
@export var walk_tilt_degrees: float = 0.0
@export var lunge_distance: float = 0.0

func is_troop() -> bool:
	return kind == CardKind.TROOP

func is_spell() -> bool:
	return kind == CardKind.SPELL

func is_structure() -> bool:
	return kind == CardKind.STRUCTURE

func squad_size() -> int:
	return formation.size()

func body_radius() -> float:
	return BASE_BODY_RADIUS * visual_scale

func total_health() -> float:
	return float(max_health * squad_size())

func damage_per_second() -> float:
	if attack_cooldown <= 0.0:
		return 0.0
	return float(damage * squad_size()) / attack_cooldown

func tower_damage() -> int:
	return int(round(float(damage) * tower_damage_ratio))

func icon_for(team: int) -> Texture2D:
	return enemy_icon if team == Team.ENEMY and enemy_icon != null else icon

func formation_within(center: Vector2, area: Rect2) -> PackedVector2Array:
	var extents: Rect2 = Rect2(formation[0], Vector2.ZERO)
	for offset in formation:
		extents = extents.expand(offset)
	var fitted_center: Vector2 = center.clamp(area.position - extents.position, area.end - extents.end)
	return formation_at(fitted_center)

func formation_at(center: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, center) * formation
