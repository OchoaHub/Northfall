extends StaticBody2D

@onready var entity := Entity.new()
@onready var health_bar: ProgressBar = $UI/HealthBar

@export var damage := 5
@export var attack_cooldown := 1.0
@export var entity_name := "Tower"

@export var team: int = 1
@export var is_king: bool = false

var target = null
var attack_timer := 0.0

func _ready():
	$Area2D.body_entered.connect(_on_body_entered)
	$Area2D.body_exited.connect(_on_body_exited)
	entity.max_health = 100
	entity.setup(self)
	entity.died.connect(_on_died)
	entity.team = team
	entity.health_changed.connect(_on_health_changed)
	health_bar.max_value = entity.max_health

func _physics_process(delta):
	if target and is_instance_valid(target):
		attack_timer -= delta
		
		if attack_timer <= 0:
			target.take_damage(damage)
			attack_timer = attack_cooldown
	else:
		target = null

func _on_body_entered(body):
	if body.has_method("take_damage") and body.has_method("get_entity"):
		if body.get_entity().get_team() != entity.get_team():
			target = body

func _on_body_exited(body):
	if body == target:
		target = null

func take_damage(amount):
	entity.take_damage(amount)
	
func _on_died():
	queue_free()

func get_entity() -> Entity:
	return entity

func _on_health_changed(current, max_health):
	health_bar.value = current
	health_bar.visible = current < max_health
