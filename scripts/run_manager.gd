class_name RunManager
extends Node2D

const PLAYER_SCENE := preload("res://scenes/survivor_player.tscn")
const ENEMY_SCENE := preload("res://scenes/survivor_enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/survivor_projectile.tscn")
const SHARD_SCENE := preload("res://scenes/experience_shard.tscn")
const PAUSE_MENU_SCRIPT := preload("res://scripts/survivor_pause_menu.gd")
const DARKNESS_SCRIPT := preload("res://scripts/player_darkness.gd")
const COIN_SCENE := preload("res://scenes/run_coin.tscn")
const COIN_TEXTURE: Texture2D = preload("res://assets/sprites/coin.png")
const COIN_SOUND: AudioStream = preload("res://assets/sounds/coin.wav")
const RUN_DURATION := 600.0

var player: CharacterBody2D
var elapsed := 0.0
var kills := 0
var coins := 0
var _spawn_timer := 0.0
var _attack_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _hud_time: Label
var _hud_health: Label
var _hud_level: Label
var _hud_active: Label
var _hud_coins: Label
var _xp_bar: ProgressBar
var _upgrade_layer: CanvasLayer
var _pause_menu: CanvasLayer
var _run_finished := false
var _coin_sound: AudioStreamPlayer


func _ready() -> void:
	add_to_group("run_manager")
	_rng.seed = int(Time.get_unix_time_from_system())
	_build_arena()
	player = PLAYER_SCENE.instantiate() as CharacterBody2D
	add_child(player)
	player.health_changed.connect(_on_health_changed)
	player.experience_changed.connect(_on_experience_changed)
	player.level_up_requested.connect(_show_upgrade_draft)
	player.died.connect(_on_player_died)
	var darkness := DARKNESS_SCRIPT.new() as CanvasLayer
	darkness.player = player
	add_child(darkness)
	_build_hud()
	_pause_menu = PAUSE_MENU_SCRIPT.new() as CanvasLayer
	_pause_menu.resume_requested.connect(_resume_run)
	add_child(_pause_menu)
	_coin_sound = AudioStreamPlayer.new()
	_coin_sound.stream = COIN_SOUND
	_coin_sound.bus = &"SFX"
	add_child(_coin_sound)
	_on_health_changed(player.health, 100)
	_on_experience_changed(0, player.experience_required, player.level)


func _draw() -> void:
	draw_rect(Rect2(-1600, -1000, 3200, 2000), Color("#100d18"))
	for x in range(-1600, 1601, 128):
		draw_line(Vector2(x, -1000), Vector2(x, 1000), Color(0.22, 0.17, 0.3, 0.18), 2.0)
	for y in range(-1000, 1001, 128):
		draw_line(Vector2(-1600, y), Vector2(1600, y), Color(0.22, 0.17, 0.3, 0.18), 2.0)
	for i in 80:
		var pos := Vector2(_rng.randi_range(-1500, 1500), _rng.randi_range(-900, 900))
		draw_circle(pos, _rng.randf_range(2.0, 8.0), Color(0.3, 0.25, 0.38, 0.24))


func _build_arena() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	if get_tree().paused or player == null or player.health <= 0:
		return
	elapsed += delta
	_spawn_timer -= delta
	_attack_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = maxf(0.16, 0.8 - elapsed / 900.0)
		spawn_enemy()
	if _attack_timer <= 0.0:
		_attack_timer = player.attack_interval
		fire_weapon()
	_hud_time.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
	_hud_active.text = "CHARGE READY" if player.active_cooldown <= 0.0 else "CHARGE %.1f" % player.active_cooldown
	_hud_active.modulate = UIHelpers.COLOR_ACCENT if player.active_cooldown <= 0.0 else UIHelpers.COLOR_MUTED
	if elapsed >= RUN_DURATION:
		_show_result("COURTYARD SURVIVED", "The deeper darkness is not yet ready.")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _run_finished or _upgrade_layer != null:
			return
		if get_tree().paused:
			_resume_run()
		else:
			get_tree().paused = true
			Music.stream_paused = true
			_pause_menu.open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and not _run_finished \
			and _upgrade_layer == null and not get_tree().paused:
		get_tree().paused = true
		Music.stream_paused = true
		_pause_menu.open()


func _resume_run() -> void:
	_pause_menu.close()
	Music.stream_paused = false
	get_tree().paused = false


func spawn_enemy() -> void:
	if get_tree().get_nodes_in_group("survivor_enemies").size() >= 180:
		return
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(560.0, 760.0)
	var enemy := ENEMY_SCENE.instantiate() as CharacterBody2D
	enemy.position = player.position + Vector2.from_angle(angle) * distance
	var difficulty := 1.0 + elapsed / 300.0
	enemy.move_speed *= minf(1.0 + elapsed / 900.0, 1.65)
	enemy.max_health *= difficulty
	enemy.experience_value = 2 + int(elapsed / 150.0)
	enemy.defeated.connect(_on_enemy_defeated)
	add_child(enemy)


func fire_weapon() -> void:
	var enemies := get_tree().get_nodes_in_group("survivor_enemies")
	if enemies.is_empty():
		return
	var nearest: CharacterBody2D
	var nearest_distance := INF
	for node in enemies:
		var enemy := node as CharacterBody2D
		var distance := player.global_position.distance_squared_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	if nearest == null:
		return
	var base_direction := player.global_position.direction_to(nearest.global_position)
	for i in player.projectile_count:
		var projectile := PROJECTILE_SCENE.instantiate() as Area2D
		var spread := (float(i) - float(player.projectile_count - 1) * 0.5) * 0.12
		projectile.direction = base_direction.rotated(spread)
		projectile.damage = player.weapon_damage
		projectile.position = player.position + projectile.direction * 24.0
		add_child(projectile)


func perform_charge(origin: Vector2, direction: Vector2, damage: float) -> void:
	for node in get_tree().get_nodes_in_group("survivor_enemies"):
		var enemy := node as CharacterBody2D
		var offset := enemy.global_position - origin
		if offset.length() <= 190.0 and offset.normalized().dot(direction) > 0.55:
			enemy.take_damage(damage, direction * 20.0)


func _on_enemy_defeated(enemy: Node2D, experience_value: int) -> void:
	kills += 1
	var shard := SHARD_SCENE.instantiate() as Area2D
	shard.position = enemy.position
	shard.value = experience_value
	call_deferred("add_child", shard)
	if _rng.randf() < 0.36:
		var coin := COIN_SCENE.instantiate() as Area2D
		coin.position = enemy.position + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0))
		coin.collected.connect(_on_coin_collected)
		call_deferred("add_child", coin)
	_hud_level.text = "LEVEL %d   KILLS %d" % [player.level, kills]


func _on_coin_collected(value: int) -> void:
	coins += value
	_hud_coins.text = "%d" % coins
	_coin_sound.pitch_scale = 1.0 + minf(float(coins % 8) * 0.025, 0.18)
	_coin_sound.play()


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIHelpers.make_theme()
	layer.add_child(root)
	_hud_health = UIHelpers.make_label("", 21, UIHelpers.COLOR_DANGER, true)
	_hud_health.position = Vector2(18, 14)
	root.add_child(_hud_health)
	_hud_time = UIHelpers.make_label("00:00", 30, UIHelpers.COLOR_ACCENT, true)
	_hud_time.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hud_time.position = Vector2(-70, 12)
	_hud_time.size = Vector2(140, 42)
	_hud_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hud_time)
	_hud_level = UIHelpers.make_label("LEVEL 1", 18, UIHelpers.COLOR_TEXT)
	_hud_level.position = Vector2(18, 44)
	root.add_child(_hud_level)
	var coin_box := HBoxContainer.new()
	coin_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coin_box.offset_left = -116.0
	coin_box.offset_top = 14.0
	coin_box.offset_right = -18.0
	coin_box.offset_bottom = 46.0
	coin_box.alignment = BoxContainer.ALIGNMENT_END
	coin_box.add_theme_constant_override("separation", 6)
	root.add_child(coin_box)
	var coin_icon := TextureRect.new()
	var coin_atlas := AtlasTexture.new()
	coin_atlas.atlas = COIN_TEXTURE
	coin_atlas.region = Rect2(0, 0, 16, 16)
	coin_icon.texture = coin_atlas
	coin_icon.custom_minimum_size = Vector2(24, 24)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_box.add_child(coin_icon)
	_hud_coins = UIHelpers.make_label("0", 20, UIHelpers.COLOR_ACCENT, true)
	_hud_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coin_box.add_child(_hud_coins)
	_hud_active = UIHelpers.make_label("CHARGE READY", 18, UIHelpers.COLOR_ACCENT)
	_hud_active.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hud_active.offset_left = -220.0
	_hud_active.offset_top = -58.0
	_hud_active.offset_right = -18.0
	_hud_active.offset_bottom = -30.0
	_hud_active.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_hud_active)
	_xp_bar = ProgressBar.new()
	_xp_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_xp_bar.offset_left = 18.0
	_xp_bar.offset_right = -18.0
	_xp_bar.offset_top = 76.0
	_xp_bar.offset_bottom = 86.0
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.055, 0.045, 0.075, 0.92)))
	_xp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.45, 0.18, 0.72, 1.0)))
	root.add_child(_xp_bar)


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style


func _on_health_changed(current: int, maximum: int) -> void:
	_hud_health.text = "HP %d / %d" % [current, maximum]


func _on_experience_changed(current: int, required: int, current_level: int) -> void:
	_hud_level.text = "LEVEL %d   KILLS %d" % [current_level, kills]
	_xp_bar.max_value = required
	_xp_bar.value = current


func _show_upgrade_draft(_level: int) -> void:
	get_tree().paused = true
	_upgrade_layer = CanvasLayer.new()
	_upgrade_layer.layer = 30
	_upgrade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_upgrade_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIHelpers.make_theme()
	_upgrade_layer.add_child(root)
	root.add_child(UIHelpers.make_full_rect(Color(0.02, 0.01, 0.04, 0.86)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)
	var title := UIHelpers.make_label("CHOOSE YOUR BOON", 36, UIHelpers.COLOR_ACCENT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var choices := [
		["damage", "TEMPERED STEEL", "+25% weapon damage"],
		["haste", "BATTLE RHYTHM", "+18% attack speed"],
		["projectiles", "DIVIDED EDGE", "+1 projectile"],
		["speed", "PILGRIM'S BOOTS", "+12% movement speed"],
		["magnet", "GRAVE MAGNET", "+45 pickup radius"],
		["vitality", "CRIMSON VOW", "Restore 25 health"],
	]
	choices.shuffle()
	for choice in choices.slice(0, 3):
		var button := UIHelpers.make_button("%s\n%s" % [choice[1], choice[2]], 21)
		button.custom_minimum_size = Vector2(620, 64)
		button.pressed.connect(_select_upgrade.bind(choice[0]))
		vbox.add_child(button)
	vbox.get_child(1).grab_focus()


func _select_upgrade(id: String) -> void:
	player.apply_upgrade(id)
	_upgrade_layer.queue_free()
	_upgrade_layer = null
	get_tree().paused = false


func _on_player_died() -> void:
	_show_result("THE KNIGHT HAS FALLEN", "Survived %s with %d kills." % [_hud_time.text, kills])


func _show_result(title_text: String, body_text: String) -> void:
	if _run_finished:
		return
	_run_finished = true
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIHelpers.make_theme()
	layer.add_child(root)
	root.add_child(UIHelpers.make_full_rect(Color(0.01, 0.01, 0.03, 0.9)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)
	var title := UIHelpers.make_label(title_text, 36, UIHelpers.COLOR_ACCENT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var body := UIHelpers.make_label(body_text, 22, UIHelpers.COLOR_TEXT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(body)
	var retry := UIHelpers.make_button("Try Again", 22)
	retry.pressed.connect(func(): get_tree().paused = false; get_tree().reload_current_scene())
	vbox.add_child(retry)
	var menu := UIHelpers.make_button("Main Menu", 22)
	menu.pressed.connect(func(): get_tree().paused = false; get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	vbox.add_child(menu)
