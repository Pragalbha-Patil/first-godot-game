extends Area2D
## Death floor. Damages the player when they fall into a pit.

@onready var kill_sound: AudioStreamPlayer2D = $kill


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	var player := body as Player
	if player == null or player.is_dead:
		return
	kill_sound.play()
	player.fall_into_pit()
