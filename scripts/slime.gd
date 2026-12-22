class_name Slime
extends CharacterBody2D
## Slime enemy. Variants: "green" (patrols), "purple" (faster, hops).

signal defeated(slime: Slime)

const GRAVITY := 900.0
const VARIANTS := {
	"green": {"speed": 55.0, "hop": 0.0, "hop_interval": 0.0, "health": 1, "score": 1},
	"purple": {"speed": 85.0, "hop": 190.0, "hop_interval": 1.4, "health": 1, "score": 2},
}

@export var variant := "green":
	set(value):
		variant = value
		_apply_variant()

var direction := 1
var is_dead := false
var _hop_timer := 0.0
var _stomp_cooldown := 0.0
var _turn_cooldown := 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var kill_sound: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var floor_ray: RayCast2D = $FloorRay
@onready var wall_ray: RayCast2D = $WallRay


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_apply_variant()
	_hop_timer = randf_range(0.4, 1.2)
	hurtbox.body_entered.connect(_on_hurtbox_body_entered)


func _apply_variant() -> void:
	if not is_node_ready():
		return
	var texture: Texture2D = preload("res://assets/sprites/slime_green.png") if variant == "green" else preload("res://assets/sprites/slime_purple.png")
	animated_sprite.sprite_frames = _build_frames(texture)
	animated_sprite.play("default")


func _build_frames(texture: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("default")
	frames.set_animation_speed("default", 10.0)
	frames.set_animation_loop("default", true)
	for col in 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(col * 24, 24, 24, 24)
		frames.add_frame("default", atlas)
	frames.add_animation("killed")
	frames.set_animation_speed("killed", 10.0)
	frames.set_animation_loop("killed", true)
	for region in [Rect2(48, 48, 24, 24), Rect2(48, 48, 24, 24), Rect2(0, 0, 24, 24)]:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = region
		frames.add_frame("killed", atlas)
	return frames


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var cfg: Dictionary = VARIANTS.get(variant, VARIANTS["green"])
	_stomp_cooldown = maxf(_stomp_cooldown - delta, 0.0)
	_turn_cooldown = maxf(_turn_cooldown - delta, 0.0)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
		if cfg["hop"] > 0.0:
			_hop_timer -= delta
			if _hop_timer <= 0.0:
				_hop_timer = cfg["hop_interval"]
				velocity.y = -cfg["hop"]
	if is_on_floor() and _turn_cooldown <= 0.0:
		_update_probes()
		floor_ray.force_raycast_update()
		wall_ray.force_raycast_update()
		if wall_ray.is_colliding() or not floor_ray.is_colliding():
			_turn_around()
	velocity.x = direction * float(cfg["speed"])
	move_and_slide()
	if is_on_floor() and is_on_wall() and _turn_cooldown <= 0.0:
		_turn_around()
	animated_sprite.flip_h = direction < 0


func _turn_around() -> void:
	direction = -direction
	_turn_cooldown = 0.22
	_update_probes()


func _update_probes() -> void:
	floor_ray.position = Vector2(9.0 * direction, -4.0)
	floor_ray.target_position = Vector2(0.0, 14.0)
	wall_ray.position = Vector2(6.0 * direction, -7.0)
	wall_ray.target_position = Vector2(5.0 * direction, 0.0)


func _on_hurtbox_body_entered(body: Node) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var player := body as Player
	if player == null:
		return
	if player.velocity.y > 0.0 and player.global_position.y < global_position.y - 4.0:
		player.bounce()
		stomp(player)
	else:
		player.take_damage(1, global_position)


func stomp(player: Player) -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	hurtbox.set_deferred("monitoring", false)
	animated_sprite.play("killed")
	kill_sound.play()
	defeated.emit(self)
	var timer := get_tree().create_timer(0.35)
	timer.timeout.connect(queue_free)


func kill() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	hurtbox.set_deferred("monitoring", false)
	animated_sprite.play("killed")
	kill_sound.play()
	defeated.emit(self)
	var timer := get_tree().create_timer(0.35)
	timer.timeout.connect(queue_free)
