class_name SlimeKing
extends CharacterBody2D
## Slime King boss: hops toward the player and sends shockwaves along the ground.
## Stomp its head to deal damage. Defeat it to clear the lair.

signal health_changed(current: int, maximum: int)
signal defeated

const GRAVITY := 900.0
const MAX_HEALTH := 6
const MOVE_SPEED := 42.0
const HOP_VELOCITY := -260.0
const HOP_INTERVAL := 1.9
const SHOCKWAVE_SCENE := preload("res://scenes/shockwave.tscn")
const INVULNERABLE_TIME := 0.9

var health := MAX_HEALTH
var is_dead := false
var _hop_timer := 1.2
var _invulnerable_timer := 0.0
var _was_on_floor := true
var _facing := -1
var _flash_timer := 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var roar_sound: AudioStreamPlayer2D = $RoarSound
@onready var hit_sound: AudioStreamPlayer2D = $HitSound


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 1
	hurtbox.body_entered.connect(_on_hurtbox_body_entered)
	health_changed.emit(health, MAX_HEALTH)


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity.y += GRAVITY * delta
		move_and_slide()
		return
	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	animated_sprite.modulate = Color(1.0, 0.6, 0.6) if _flash_timer > 0.0 else Color.WHITE

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
		_hop_timer -= delta
		if _hop_timer <= 0.0:
			_hop_timer = HOP_INTERVAL
			_hop()

	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and is_on_floor():
		_facing = 1 if player.global_position.x > global_position.x else -1
	velocity.x = _facing * MOVE_SPEED if is_on_floor() else velocity.x
	animated_sprite.flip_h = _facing > 0
	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		_land()
	_was_on_floor = is_on_floor()


func _hop() -> void:
	velocity.y = HOP_VELOCITY
	roar_sound.play()


func _land() -> void:
	var wave_left := SHOCKWAVE_SCENE.instantiate()
	wave_left.direction = -1
	wave_left.position = global_position + Vector2(-14, 0)
	get_parent().add_child(wave_left)
	var wave_right := SHOCKWAVE_SCENE.instantiate()
	wave_right.direction = 1
	wave_right.position = global_position + Vector2(14, 0)
	get_parent().add_child(wave_right)


func _on_hurtbox_body_entered(body: Node) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var player := body as Player
	if player == null:
		return
	if player.velocity.y > 0.0 and player.global_position.y < global_position.y - 10.0:
		player.bounce()
		_take_hit()
	else:
		player.take_damage(1, global_position)


func _take_hit() -> void:
	if _invulnerable_timer > 0.0 or is_dead:
		return
	health -= 1
	_invulnerable_timer = INVULNERABLE_TIME
	_flash_timer = 0.25
	hit_sound.play()
	health_changed.emit(health, MAX_HEALTH)
	if health <= 0:
		_die()


func _die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	hurtbox.set_deferred("monitoring", false)
	animated_sprite.play("killed")
	defeated.emit()
	var tween := create_tween()
	tween.tween_property(animated_sprite, "modulate:a", 0.0, 0.8)
	tween.tween_callback(queue_free)
