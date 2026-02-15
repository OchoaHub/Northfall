extends Node2D

@onready var spawn_button: Button = $CanvasLayer/SpawnButton
@onready var arena = $Arena

var unit_scene := preload("res://Unit.tscn")

func _ready():
	print("Main cargado")
	var game_manager = load("res://GameManager.tscn").instantiate()
	add_child(game_manager)
	spawn_button.pressed.connect(_on_spawn_pressed)

func _on_spawn_pressed():
	var unit = unit_scene.instantiate()
	unit.global_position = Vector2(100, 300)
	arena.add_child(unit)
