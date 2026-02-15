extends Control

@export var unit_scene: PackedScene
var dragging := false

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.pressed:
			dragging = true
		else:
			if dragging:
				dragging = false
				drop_card()

	if event is InputEventMouseMotion and dragging:
		global_position += event.relative


func drop_card():
	var arena = get_tree().get_first_node_in_group("arena")

	print("Arena encontrada:", arena)

	if arena == null:
		print("NO SE ENCONTRÓ ARENA")
		return

	var world_position = get_global_mouse_position()
	arena.spawn_player_unit(unit_scene, world_position)
