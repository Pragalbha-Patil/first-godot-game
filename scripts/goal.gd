extends Area2D
## Level exit portal. Locked portals require all coins; hidden portals appear when unlocked.

signal reached

@export var locked := false
@export var hidden_until_unlocked := false

var _triggered := false
var _time := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var lock_label: Label = $LockLabel
@onready var win_sound: AudioStreamPlayer2D = $WinSound


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_refresh()


func _refresh() -> void:
	visible = not hidden_until_unlocked
	monitoring = not hidden_until_unlocked
	lock_label.visible = locked and not hidden_until_unlocked
	sprite.modulate = Color(0.55, 0.55, 0.7, 0.9) if locked else Color.WHITE


func unlock() -> void:
	locked = false
	hidden_until_unlocked = false
	_refresh()


func _process(delta: float) -> void:
	if hidden_until_unlocked:
		return
	_time += delta
	sprite.scale = Vector2.ONE * (1.0 + sin(_time * 4.0) * 0.06)
	sprite.modulate.a = 0.85 + 0.15 * sin(_time * 6.0)


func _on_body_entered(body: Node) -> void:
	if _triggered or hidden_until_unlocked or not body.is_in_group("player"):
		return
	if locked:
		return
	_triggered = true
	win_sound.play()
	reached.emit()
