class_name CardData
extends Resource

@export var card_name: String = ""
@export var icon: Texture2D
@export_range(0, 10) var elixir_cost: int = 3
@export var max_health: int = 120
@export var damage: int = 18
@export var speed: float = 140.0
@export var attack_range: float = 36.0
@export var attack_cooldown: float = 0.9
@export var visual_scale: float = 1.0
