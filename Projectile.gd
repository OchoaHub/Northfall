class_name Projectile
extends Sprite2D

const SCENE_PATH: String = "res://Projectile.tscn"
const AIM_OFFSET: Vector2 = Vector2(0.0, -10.0)

@export var speed: float = 620.0

var _victim: Node2D = null
var _damage: int = 0
var _destination: Vector2 = Vector2.ZERO

static func launch(layer: Node, art: Texture2D, origin: Vector2, victim: Node2D, damage: int) -> void:
	var projectile: Projectile = (load(SCENE_PATH) as PackedScene).instantiate()
	projectile.texture = art
	projectile.position = origin
	projectile._victim = victim
	projectile._damage = damage
	projectile._track_victim()
	layer.add_child(projectile)

func _physics_process(delta: float) -> void:
	_track_victim()
	position = position.move_toward(_destination, speed * delta)
	if position.is_equal_approx(_destination):
		_hit()

func _track_victim() -> void:
	if not is_instance_valid(_victim):
		return
	_destination = _victim.global_position + AIM_OFFSET
	rotation = position.angle_to_point(_destination)

func _hit() -> void:
	if is_instance_valid(_victim):
		_victim.take_damage(_damage)
	queue_free()
