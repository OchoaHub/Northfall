class_name HealthBar
extends ProgressBar

@export var show_numbers: bool = false

@onready var value_label: Label = $ValueLabel

func set_team(team: int) -> void:
	var fill: StyleBoxFlat = get_theme_stylebox("fill").duplicate()
	fill.bg_color = Team.color_of(team)
	add_theme_stylebox_override("fill", fill)
	value_label.visible = show_numbers

func show_health(current: int, maximum: int) -> void:
	max_value = maximum
	value = current
	value_label.text = "%d / %d" % [current, maximum]
