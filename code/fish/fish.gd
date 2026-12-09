extends CharacterBody2D
class_name Fish


@export var speed: float = 20.0
@export var direction: Vector2

@onready var sprite : Sprite2D = $Sprite


func _ready() -> void:
	# Generate a random direction
	direction = Vector2.from_angle(randf_range(0, TAU)).normalized()
	if direction.x < 0:
		sprite.flip_h = true
	else:
		sprite.flip_h = false


func _physics_process(delta: float) -> void:
	# detect collisions
	var collision := move_and_collide(direction * speed * delta)
	
	# Bounce off the walls
	if collision:
		direction = Vector2.from_angle(randf_range(0, TAU)).normalized()
		if direction.x < 0:
			sprite.flip_h = true
		else:
			sprite.flip_h = false
