class_name SurvivorEnemy
extends CharacterBody2D

signal defeated(enemy: Node, experience_value: int)

@export var move_speed := 72.0
@export var max_health := 32.0
@export var contact_damage := 10
@export var experience_value := 2

var health := 32.0
var _attack_cooldown := 0.0
var _separation := Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("survivor_enemies")
	health = max_health


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("survivor_player") as CharacterBody2D
	if player == null:
		return
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	var toward := global_position.direction_to(player.global_position)
	_separation = Vector2.ZERO
	for other in get_tree().get_nodes_in_group("survivor_enemies"):
		if other == self:
			continue
		var offset: Vector2 = global_position - other.global_position
		if offset.length_squared() < 900.0 and offset.length_squared() > 0.1:
			_separation += offset.normalized() * 0.35
	velocity = (toward + _separation).normalized() * move_speed
	move_and_slide()
	sprite.flip_h = velocity.x < 0.0
	sprite.play("move")
	if global_position.distance_squared_to(player.global_position) < 32.0 * 32.0 and _attack_cooldown <= 0.0:
		_attack_cooldown = 0.9
		sprite.play("attack")
		player.take_damage(contact_damage, global_position)


func take_damage(amount: float, knockback := Vector2.ZERO) -> void:
	health -= amount
	global_position += knockback
	modulate = Color(1.0, 0.45, 0.45)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.12)
	if health <= 0.0:
		sprite.play("death")
		defeated.emit(self, experience_value)
		set_physics_process(false)
		collision_layer = 0
		var timer := get_tree().create_timer(0.28)
		timer.timeout.connect(queue_free)
