extends Area2D
## Collectible power-up. "apple" restores health, "golden" grants temporary invincibility.

@export var kind := "apple"

const APPLE_REGION := Rect2(0, 32, 16, 16)
const GOLDEN_REGION := Rect2(0, 16, 16, 16)

var _taken := false
var _bob_time := 0.0
var _base_y := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var pickup_sound: AudioStreamPlayer2D = $PickupSound


func _ready() -> void:
	_base_y = position.y
	_apply_kind()
	body_entered.connect(_on_body_entered)


func _apply_kind() -> void:
	sprite.region_enabled = true
	sprite.region_rect = GOLDEN_REGION if kind == "golden" else APPLE_REGION
	sprite.modulate = Color(1.0, 0.95, 0.6) if kind == "golden" else Color.WHITE


func _process(delta: float) -> void:
	if _taken:
		return
	_bob_time += delta
	position.y = _base_y + sin(_bob_time * 3.0) * 2.0


func _on_body_entered(body: Node) -> void:
	if _taken or not body.is_in_group("player"):
		return
	var player := body as Player
	if player == null:
		return
	_taken = true
	if kind == "golden":
		player.grant_invincibility(8.0)
	else:
		player.heal(1)
	pickup_sound.play()
	var manager := get_tree().get_first_node_in_group("game_manager")
	if manager != null and manager.has_method("on_powerup_collected"):
		manager.on_powerup_collected(kind)
	visible = false
	set_deferred("monitoring", false)
	var timer := get_tree().create_timer(0.4)
	timer.timeout.connect(queue_free)
