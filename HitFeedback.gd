class_name HitFeedback
extends Node2D

@export var punch_scale: float = 1.12
@export var shake_distance: float = 4.0

var _tween: Tween = null

func play() -> void:
	reset()
	scale = Vector2.ONE * punch_scale
	position = Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)) * shake_distance
	_set_flash(0.75)
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_flash, 0.75, 0.0, 0.16)

func reset() -> void:
	if _tween != null:
		_tween.kill()
	scale = Vector2.ONE
	position = Vector2.ZERO
	_set_flash(0.0)

func _set_flash(amount: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("flash_amount", amount)
