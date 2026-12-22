class_name RunCoin
extends Area2D

signal collected(value: int)

@export var value := 1
var _player: CharacterBody2D
var _age := 0.0
var _taken := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	rotation = sin(_age * 2.5) * 0.08
	if _player == null:
		_player = get_tree().get_first_node_in_group("survivor_player") as CharacterBody2D
	if _player == null:
		return
	var distance := global_position.distance_to(_player.global_position)
	if distance <= _player.pickup_radius * 0.75:
		global_position = global_position.move_toward(_player.global_position, (300.0 + distance) * delta)


func _on_body_entered(body: Node) -> void:
	if _taken or not body.is_in_group("survivor_player"):
		return
	_taken = true
	collected.emit(value)
	queue_free()
