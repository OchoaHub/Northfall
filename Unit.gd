extends CharacterBody2D

@onready var entity := Entity.new()
@onready var health_bar: ProgressBar = $UI/HealthBar

@export var speed := 200
@export var damage := 10
@export var attack_cooldown := 1.0

var attacking := false
var attack_timer := 0.0
var target = null

func _ready():
	print("Unit creada")
	entity.max_health = 50
	entity.setup(self)
	entity.died.connect(_on_died)
	entity.team = 1
	entity.health_changed.connect(_on_health_changed)
	health_bar.max_value = entity.max_health

func _on_died():
	queue_free()

func take_damage(amount):
	entity.take_damage(amount)

func _physics_process(delta):
	if not attacking:
		if entity.get_team() == 1:
			velocity.y = speed   # baja
		else:
			velocity.y = -speed  # sube
	else:
		velocity = Vector2.ZERO

	move_and_slide()

	check_for_targets()
	handle_attack(delta)

func check_for_targets():
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()

		if collider.has_method("take_damage") and collider.has_method("get_entity"):
			if collider.get_entity().get_team() != entity.get_team():
				attacking = true
				target = collider

func handle_attack(delta):
	if attacking and target and is_instance_valid(target):
		attack_timer -= delta

		if attack_timer <= 0:
			target.take_damage(damage)
			attack_timer = attack_cooldown
	else:
		target = null
		attacking = false

func get_entity() -> Entity:
	return entity

func _on_health_changed(current, max_health):
	health_bar.value = current
	health_bar.visible = current < max_health
