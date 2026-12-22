extends Area2D
## Ground shockwave emitted by the Slime King boss. Travels horizontally and hurts the player.

@export var direction := 1
@export var speed := 110.0
@export var lifetime := 3.0

var _age := 0.0
var _hit := false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("shockwave")
	body_entered.connect(_on_body_entered)
	sprite.flip_h = direction < 0


func _physics_process(delta: float) -> void:
	_age += delta
	position.x += direction * speed * delta
	sprite.modulate.a = clampf(1.0 - _age / lifetime, 0.0, 1.0)
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _hit or not body.is_in_group("player"):
		return
	var player := body as Player
	if player == null:
		return
	if player.take_damage(1, global_position):
		_hit = true
		queue_free()
