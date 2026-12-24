class_name EndMatchOverlay
extends CanvasLayer

signal restart_requested

const VICTORY_COLOR: Color = Color(1.0, 0.82, 0.38)
const DEFEAT_COLOR: Color = Color(0.93, 0.36, 0.3)

@onready var dimmer: ColorRect = $Dimmer
@onready var banner: Control = $Banner
@onready var title_label: Label = $Banner/TitleLabel
@onready var subtitle_label: Label = $Banner/SubtitleLabel
@onready var restart_button: Button = $Banner/RestartButton
@onready var embers: CPUParticles2D = $Embers
@onready var confetti: CPUParticles2D = $Confetti

func _ready() -> void:
	visible = false
	restart_button.pressed.connect(restart_requested.emit)

func show_result(player_won: bool) -> void:
	title_label.text = "VICTORY" if player_won else "DEFEAT"
	title_label.add_theme_color_override("font_color", VICTORY_COLOR if player_won else DEFEAT_COLOR)
	subtitle_label.text = "The enemy fortress has fallen" if player_won else "Your fortress has fallen"
	visible = true
	embers.emitting = true
	confetti.emitting = player_won
	_animate_entrance()

func _animate_entrance() -> void:
	dimmer.modulate.a = 0.0
	banner.scale = Vector2.ONE * 0.6
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(dimmer, "modulate:a", 1.0, 0.25)
	tween.tween_property(banner, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
