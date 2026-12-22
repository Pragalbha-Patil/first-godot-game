class_name SurvivorPlayer
extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal experience_changed(current: int, required: int, level: int)
signal level_up_requested(level: int)
signal died

const MAX_HEALTH := 100
const BASE_SPEED := 220.0
const DASH_SPEED := 560.0
const DASH_DURATION := 0.16
const DASH_COOLDOWN := 1.1
const ACTIVE_COOLDOWN := 4.0

var health := MAX_HEALTH
var move_speed := BASE_SPEED
var weapon_damage := 18.0
var attack_interval := 0.65
var projectile_count := 1
var pickup_radius := 110.0
var level := 1
var experience := 0
var experience_required := 8
var invulnerable_time := 0.0
var dash_cooldown := 0.0
var active_cooldown := 0.0
var _dash_time := 0.0
var _dash_direction := Vector2.RIGHT
var _last_direction := Vector2.RIGHT

@onready var camera: Camera2D = $Camera2D
@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("survivor_player")
	health_changed.emit(health, MAX_HEALTH)
	experience_changed.emit(experience, experience_required, level)


func _physics_process(delta: float) -> void:
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	active_cooldown = maxf(active_cooldown - delta, 0.0)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length_squared() > 0.01:
		_last_direction = input.normalized()
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		_dash_time = DASH_DURATION
		dash_cooldown = DASH_COOLDOWN
		_dash_direction = _last_direction
	if Input.is_action_just_pressed("active_ability") and active_cooldown <= 0.0:
		_start_charge()
	if _dash_time > 0.0:
		_dash_time -= delta
		velocity = _dash_direction * DASH_SPEED
		invulnerable_time = maxf(invulnerable_time, 0.1)
	else:
		velocity = velocity.move_toward(input * move_speed, move_speed * 8.0 * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, -1500.0, 1500.0)
	global_position.y = clampf(global_position.y, -900.0, 900.0)
	sprite.flip_h = _last_direction.x < 0.0
	sprite.modulate = Color(1.0, 0.55, 0.55) if invulnerable_time > 0.0 else Color.WHITE


func _start_charge() -> void:
	var aim := get_global_mouse_position() - global_position
	if aim.length_squared() < 16.0:
		aim = _last_direction
	_dash_direction = aim.normalized()
	_dash_time = 0.24
	active_cooldown = ACTIVE_COOLDOWN
	invulnerable_time = 0.3
	var manager := get_tree().get_first_node_in_group("run_manager")
	if manager != null and manager.has_method("perform_charge"):
		manager.perform_charge(global_position, _dash_direction, weapon_damage * 2.5)


func take_damage(amount: int, from_position: Vector2) -> void:
	if invulnerable_time > 0.0 or health <= 0:
		return
	health = maxi(health - amount, 0)
	invulnerable_time = 0.7
	velocity = (global_position - from_position).normalized() * 260.0
	health_changed.emit(health, MAX_HEALTH)
	if health <= 0:
		died.emit()


func collect_experience(amount: int) -> void:
	experience += amount
	while experience >= experience_required:
		experience -= experience_required
		level += 1
		experience_required = 8 + level * 5
		level_up_requested.emit(level)
	experience_changed.emit(experience, experience_required, level)


func apply_upgrade(id: String) -> void:
	match id:
		"damage": weapon_damage *= 1.25
		"haste": attack_interval = maxf(attack_interval * 0.82, 0.2)
		"speed": move_speed *= 1.12
		"projectiles": projectile_count = mini(projectile_count + 1, 5)
		"magnet": pickup_radius += 45.0
		"vitality":
			health = mini(health + 25, MAX_HEALTH)
			health_changed.emit(health, MAX_HEALTH)


func get_aim_direction() -> Vector2:
	return _last_direction
