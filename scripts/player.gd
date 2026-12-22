class_name Player
extends CharacterBody2D
## Player controller: movement, jump abilities, dash, health and camera shake.

signal health_changed(current: int, maximum: int)
signal died
signal damaged(amount: int)
signal jumped(is_air_jump: bool)
signal dashed

const SPEED := 130.0
const JUMP_VELOCITY := -300.0
const AIR_JUMP_VELOCITY := -270.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const DASH_SPEED := 280.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.55
const MAX_HEALTH := 3
const INVULNERABLE_TIME := 1.2
const STOMP_BOUNCE := -220.0
const KNOCKBACK := Vector2(140.0, -160.0)
const TITLE := "PSP's First Godot Game"
const TITLE_INTERVAL := 1.0
const SHAKE_MAX_OFFSET := 6.0

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var health := MAX_HEALTH
var facing := 1
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var air_jumps_left := 1
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var air_dash_available := true
var dash_direction := 1
var invulnerable_timer := 0.0
var invincible_timer := 0.0
var control_enabled := true
var is_dead := false
var last_safe_position := Vector2.ZERO
var trauma := 0.0
var _safe_timer := 0.0
var _title_timer := 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var jump_sound: AudioStreamPlayer2D = $jump
@onready var hurt_sound: AudioStreamPlayer2D = $hurt
@onready var dash_sound: AudioStreamPlayer2D = $dash
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	last_safe_position = global_position
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	health_changed.emit(health, MAX_HEALTH)


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_update_title(delta)

	if is_dead:
		velocity.y += gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, SPEED * delta)
		move_and_slide()
		return

	if not control_enabled:
		velocity.y += gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, SPEED * delta)
		move_and_slide()
		return

	var on_floor := is_on_floor()
	if on_floor:
		coyote_timer = COYOTE_TIME
		air_jumps_left = 1
		air_dash_available = true
	else:
		velocity.y += gravity * delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER_TIME
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.5

	if jump_buffer_timer > 0.0:
		if coyote_timer > 0.0:
			_do_jump(JUMP_VELOCITY, false)
		elif air_jumps_left > 0:
			air_jumps_left -= 1
			_do_jump(AIR_JUMP_VELOCITY, true)

	var direction := Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1

	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0 and dash_timer <= 0.0 \
			and (on_floor or air_dash_available):
		_start_dash(direction)

	if dash_timer > 0.0:
		dash_timer -= delta
		velocity.x = dash_direction * DASH_SPEED
		velocity.y = 0.0
		if dash_timer <= 0.0:
			velocity.x = dash_direction * SPEED
	elif direction != 0.0:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)

	animated_sprite.flip_h = facing < 0
	_update_animation(direction, on_floor)
	move_and_slide()

	if is_on_floor() and velocity.y >= 0.0:
		_safe_timer += delta
		if _safe_timer >= 0.3:
			_safe_timer = 0.0
			last_safe_position = global_position
	else:
		_safe_timer = 0.0


func _process(delta: float) -> void:
	if trauma > 0.0:
		trauma = maxf(trauma - delta * 1.8, 0.0)
		var amount := trauma * trauma * SHAKE_MAX_OFFSET
		camera.offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO

	if invincible_timer > 0.0:
		animated_sprite.modulate = Color(1.0, 0.92, 0.45, 1.0)
	elif invulnerable_timer > 0.0:
		animated_sprite.modulate = Color(1.0, 1.0, 1.0, 0.45 + 0.55 * absf(sin(invulnerable_timer * 22.0)))
	else:
		animated_sprite.modulate = Color.WHITE


func _tick_timers(delta: float) -> void:
	coyote_timer = maxf(coyote_timer - delta, 0.0)
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	invulnerable_timer = maxf(invulnerable_timer - delta, 0.0)
	invincible_timer = maxf(invincible_timer - delta, 0.0)


func _update_title(delta: float) -> void:
	_title_timer += delta
	if _title_timer < TITLE_INTERVAL:
		return
	_title_timer = 0.0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title(TITLE + " | fps: " + str(Engine.get_frames_per_second()))


func _do_jump(velocity_y: float, is_air_jump: bool) -> void:
	velocity.y = velocity_y
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jump_sound.pitch_scale = 1.25 if is_air_jump else 1.0
	jump_sound.play()
	jumped.emit(is_air_jump)


func _start_dash(direction: float) -> void:
	dash_direction = int(sign(direction)) if direction != 0.0 else facing
	dash_timer = DASH_TIME
	dash_cooldown_timer = DASH_COOLDOWN
	if not is_on_floor():
		air_dash_available = false
	dash_sound.play()
	dashed.emit()


func _update_animation(direction: float, on_floor: bool) -> void:
	if dash_timer > 0.0:
		animated_sprite.play("dash")
	elif not on_floor:
		animated_sprite.play("jump")
	elif direction == 0.0:
		animated_sprite.play("idle")
	else:
		animated_sprite.play("run")


func take_damage(amount: int, from_position: Vector2) -> bool:
	if is_dead or invulnerable_timer > 0.0 or invincible_timer > 0.0 or dash_timer > 0.0:
		return false
	health = maxi(health - amount, 0)
	invulnerable_timer = INVULNERABLE_TIME
	var push := signf(global_position.x - from_position.x)
	if push == 0.0:
		push = -facing
	velocity = Vector2(push * KNOCKBACK.x, KNOCKBACK.y)
	hurt_sound.play()
	add_trauma(0.6)
	health_changed.emit(health, MAX_HEALTH)
	damaged.emit(amount)
	if health <= 0:
		die()
	return true


func fall_into_pit() -> void:
	if is_dead:
		return
	health = maxi(health - 1, 0)
	health_changed.emit(health, MAX_HEALTH)
	damaged.emit(1)
	hurt_sound.play()
	add_trauma(0.8)
	if health <= 0:
		die()
		return
	global_position = last_safe_position
	velocity = Vector2.ZERO
	invulnerable_timer = 1.5
	dash_timer = 0.0


func die() -> void:
	if is_dead:
		return
	is_dead = true
	control_enabled = false
	velocity = Vector2(0.0, -180.0)
	animated_sprite.play("hurt")
	died.emit()


func heal(amount: int) -> void:
	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)


func grant_invincibility(seconds: float) -> void:
	invincible_timer = maxf(invincible_timer, seconds)


func bounce() -> void:
	velocity.y = STOMP_BOUNCE
	air_jumps_left = 1
	air_dash_available = true


func add_trauma(amount: float) -> void:
	if not Game.screen_shake:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)


func set_control_enabled(enabled: bool) -> void:
	control_enabled = enabled
	if not enabled:
		velocity.x = 0.0


func is_invincible() -> bool:
	return invincible_timer > 0.0


func get_dash_cooldown_ratio() -> float:
	return clampf(dash_cooldown_timer / DASH_COOLDOWN, 0.0, 1.0)
