class_name SurvivorProjectile
extends Area2D

var direction := Vector2.RIGHT
var speed := 520.0
var damage := 18.0
var lifetime := 1.4
var pierce := 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("survivor_enemies") and body.has_method("take_damage"):
		body.take_damage(damage, direction * 7.0)
		if pierce <= 0:
			queue_free()
		else:
			pierce -= 1
