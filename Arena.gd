extends Node2D

@onready var battlefield = $Battlefield
@onready var player_king = $PlayerTowers/Player_KingTower
@onready var enemy_king = $EnemyTowers/Enemy_KingTower

func _ready():
	player_king.get_entity().died.connect(_on_player_king_died)
	enemy_king.get_entity().died.connect(_on_enemy_king_died)

func _on_player_king_died():
	print("DERROTA")
	get_tree().paused = true

func _on_enemy_king_died():
	print("VICTORIA")
	get_tree().paused = true

func spawn_player_unit(unit_scene: PackedScene, position: Vector2):
	# No permitir spawnear en mitad enemiga
	if position.y < 640:
		return
	
	var unit = unit_scene.instantiate()
	battlefield.add_child(unit) # 👈 importante
	unit.global_position = position
	unit.get_entity().team = 1
