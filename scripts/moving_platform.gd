extends AnimatableBody2D
## Moving platform driven by a list of waypoints (relative offsets from its start position).

@export var waypoints: Array = []
@export var duration := 3.0
@export var loop_mode := 1

var _time := 0.0
var _origin := Vector2.ZERO
var _active := true


func _ready() -> void:
	_origin = position
	if waypoints.is_empty():
		waypoints = [Vector2.ZERO, Vector2(0, -32)]
	_time = 0.0


func _physics_process(delta: float) -> void:
	if not _active or waypoints.size() < 2:
		return
	_time += delta
	var total := maxf(duration, 0.1)
	var t := fmod(_time, total) / total
	var count := waypoints.size()
	var scaled := t * (count - 1)
	var index := mini(int(scaled), count - 2)
	var local_t := scaled - float(index)
	var a: Vector2 = waypoints[index]
	var b: Vector2 = waypoints[index + 1]
	position = _origin + a.lerp(b, local_t)


func set_active(active: bool) -> void:
	_active = active
