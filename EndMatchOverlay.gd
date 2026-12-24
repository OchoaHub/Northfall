class_name EndMatchOverlay
extends CanvasLayer

signal restart_requested

enum Outcome { VICTORY, DEFEAT, DRAW }

const VICTORY_COLOR: Color = Color(1.0, 0.82, 0.38)
const DEFEAT_COLOR: Color = Color(0.93, 0.36, 0.3)
const DRAW_COLOR: Color = Color(0.68, 0.84, 0.96)
const TITLE_SIZE: int = 84
const DRAW_TITLE_SIZE: int = 58

@onready var dimmer: ColorRect = $Dimmer
@onready var banner: Control = $Banner
@onready var title_label: Label = $Banner/TitleLabel
@onready var subtitle_label: Label = $Banner/SubtitleLabel
@onready var restart_button: Button = $Banner/RestartButton
@onready var embers: CPUParticles2D = $Embers
@onready var confetti: CPUParticles2D = $Confetti

func _ready() -> void:
	visible = false
	restart_button.pressed.connect(restart_requested.emit, CONNECT_ONE_SHOT)

func show_result(outcome: Outcome, by_timeout: bool = false) -> void:
	match outcome:
		Outcome.VICTORY:
			var subtitle: String = "Time is up — you hold the advantage" if by_timeout else "The enemy fortress has fallen"
			_write_banner("VICTORY", subtitle, VICTORY_COLOR, TITLE_SIZE)
		Outcome.DEFEAT:
			var subtitle: String = "Time is up — the enemy holds the advantage" if by_timeout else "Your fortress has fallen"
			_write_banner("DEFEAT", subtitle, DEFEAT_COLOR, TITLE_SIZE)
		Outcome.DRAW:
			var subtitle: String = "Time is up — an even battle" if by_timeout else "Both fortresses have fallen"
			_write_banner("DRAW / EMPATE", subtitle, DRAW_COLOR, DRAW_TITLE_SIZE)
	visible = true
	embers.emitting = true
	confetti.emitting = outcome == Outcome.VICTORY
	_animate_entrance()

func _write_banner(title: String, subtitle: String, color: Color, font_size: int) -> void:
	title_label.text = title
	title_label.add_theme_color_override("font_color", color)
	title_label.add_theme_font_size_override("font_size", font_size)
	subtitle_label.text = subtitle

func _animate_entrance() -> void:
	dimmer.modulate.a = 0.0
	banner.scale = Vector2.ONE * 0.6
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(dimmer, "modulate:a", 1.0, 0.25)
	tween.tween_property(banner, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
