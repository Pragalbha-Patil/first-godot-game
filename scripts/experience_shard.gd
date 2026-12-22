class_name ExperienceShard
extends Area2D

@export var value := 2
var _player: CharacterBody2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("survivor_player") as CharacterBody2D
	if _player == null:
		return
	var distance := global_position.distance_to(_player.global_position)
	if distance <= _player.pickup_radius:
		global_position = global_position.move_toward(_player.global_position, (420.0 + distance) * delta)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("survivor_player") and body.has_method("collect_experience"):
		body.collect_experience(value)
		queue_free()
