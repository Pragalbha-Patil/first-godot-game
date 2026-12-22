extends Area2D
## Collectible coin. Notifies the active game manager when picked up.

@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	var manager := get_tree().get_first_node_in_group("game_manager")
	if manager != null and manager.has_method("add_point"):
		manager.add_point()
	animation_player.play("pickup")
