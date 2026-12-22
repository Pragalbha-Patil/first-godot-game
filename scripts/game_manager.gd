extends Node2D
## Gameplay shell: builds the selected level, owns HUD/pause/overlays and game flow.

enum State { PLAYING, PAUSED, LEVEL_COMPLETE, GAME_OVER, VICTORY }

const HUD_SCRIPT := preload("res://scripts/hud.gd")
const PAUSE_MENU_SCRIPT := preload("res://scripts/pause_menu.gd")
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const WIN_SOUND: AudioStream = preload("res://assets/sounds/win.wav")
const DEATH_SOUND: AudioStream = preload("res://assets/sounds/death_new.wav")

var state: State = State.PLAYING
var level_id := 1
var plan: Dictionary = {}
var level_nodes: Dictionary = {}
var player: Player
var hud: HUD
var pause_menu: PauseMenu
var coins_collected := 0
var total_coins := 0
var elapsed := 0.0
var _overlay: Control
var _overlay_layer: CanvasLayer
var _overlay_title: Label
var _overlay_body: Label
var _overlay_buttons: HBoxContainer
var _win_sfx: AudioStreamPlayer
var _death_sfx: AudioStreamPlayer
var _transition_timer := 0.0
var _pending_action := ""


func _ready() -> void:
	add_to_group("game_manager")
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 1.0
	level_id = clampi(Game.selected_level, 1, LevelData.LEVEL_COUNT)
	plan = LevelData.get_level(level_id)
	_build_level()
	_build_ui()
	_connect_signals()
	_start_playing()


func _build_level() -> void:
	level_nodes = LevelBuilder.build(plan, self)
	player = PLAYER_SCENE.instantiate()
	player.position = plan["spawn"]
	add_child(player)
	LevelBuilder.apply_camera_limits(player.camera, plan)
	total_coins = level_nodes["coins"].size()
	coins_collected = 0
	elapsed = 0.0


func _build_ui() -> void:
	hud = HUD_SCRIPT.new()
	add_child(hud)
	hud.set_level_name(str(plan["name"]), level_id)
	hud.set_coins(0, total_coins)
	hud.set_health(player.health, Player.MAX_HEALTH)
	hud.set_time(0.0)

	pause_menu = PAUSE_MENU_SCRIPT.new()
	add_child(pause_menu)

	_win_sfx = AudioStreamPlayer.new()
	_win_sfx.stream = WIN_SOUND
	_win_sfx.bus = &"SFX"
	add_child(_win_sfx)
	_death_sfx = AudioStreamPlayer.new()
	_death_sfx.stream = DEATH_SOUND
	_death_sfx.bus = &"SFX"
	add_child(_death_sfx)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 30
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.theme = UIHelpers.make_theme()
	_overlay.visible = false
	_overlay_layer.add_child(_overlay)
	var dim := UIHelpers.make_full_rect(Color(0.02, 0.03, 0.08, 0.78))
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)
	_overlay_title = UIHelpers.make_label("", 56, UIHelpers.COLOR_ACCENT)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_overlay_title)
	_overlay_body = UIHelpers.make_label("", 30, UIHelpers.COLOR_TEXT)
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_overlay_body)
	_overlay_buttons = HBoxContainer.new()
	_overlay_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay_buttons.add_theme_constant_override("separation", 18)
	vbox.add_child(_overlay_buttons)


func _connect_signals() -> void:
	player.health_changed.connect(hud.set_health)
	player.died.connect(_on_player_died)
	if level_nodes["goal"] != null:
		level_nodes["goal"].reached.connect(_on_goal_reached)
	if level_nodes["boss"] != null:
		level_nodes["boss"].health_changed.connect(hud.show_boss_bar)
		level_nodes["boss"].defeated.connect(_on_boss_defeated)
		hud.show_boss_bar(level_nodes["boss"].health, SlimeKing.MAX_HEALTH)
	pause_menu.resume_requested.connect(_resume)
	pause_menu.restart_requested.connect(_restart_level)
	pause_menu.main_menu_requested.connect(_go_to_main_menu)


func _start_playing() -> void:
	state = State.PLAYING
	Engine.time_scale = 1.0
	get_tree().paused = false
	_overlay.visible = false
	pause_menu.hide_menu()
	player.set_control_enabled(true)


func _process(delta: float) -> void:
	if state == State.PLAYING:
		elapsed += delta
		hud.set_time(elapsed)
		hud.set_dash_ratio(player.get_dash_cooldown_ratio())
		hud.set_invincible_time(player.invincible_timer)
	elif _transition_timer > 0.0:
		_transition_timer -= delta
		if _transition_timer <= 0.0:
			_run_pending_action()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if state == State.PLAYING:
			get_viewport().set_input_as_handled()
			_pause()
		elif state == State.PAUSED and not pause_menu.is_settings_open():
			get_viewport().set_input_as_handled()
			_resume()


func _pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	get_tree().paused = true
	pause_menu.show_menu()


func _resume() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	get_tree().paused = false
	pause_menu.hide_menu()


func _restart_level() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


func _go_to_main_menu() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func add_point() -> void:
	if state != State.PLAYING:
		return
	coins_collected += 1
	hud.set_coins(coins_collected, total_coins)
	if coins_collected >= total_coins and level_nodes["goal"] != null and level_nodes["goal"].locked:
		level_nodes["goal"].unlock()
		hud.show_message("THE PORTAL IS OPEN!", 2.5)


func on_powerup_collected(kind: String) -> void:
	if kind == "golden":
		hud.show_message("INVINCIBLE!", 1.5)
	else:
		hud.show_message("HEALED!", 1.2)


func _on_boss_defeated() -> void:
	hud.hide_boss_bar()
	hud.show_message("THE SLIME KING IS DEFEATED!", 2.5)
	if level_nodes["goal"] != null:
		level_nodes["goal"].unlock()
	# Clear any remaining shockwaves so the victory lap is safe.
	for node in get_children():
		if node.is_in_group("shockwave"):
			node.queue_free()


func _on_goal_reached() -> void:
	if state != State.PLAYING:
		return
	state = State.LEVEL_COMPLETE
	player.set_control_enabled(false)
	_freeze_hazards()
	_win_sfx.play()
	Game.record_level_result(level_id, coins_collected, elapsed, true)
	var is_final := level_id >= LevelData.LEVEL_COUNT
	var title := "VICTORY!" if is_final else "LEVEL COMPLETE!"
	var body := "You collected %d / %d coins in %s." % [coins_collected, total_coins, UIHelpers.format_time(elapsed)]
	if is_final:
		body += "\nYou saved the kingdom!"
	_show_overlay(title, body, is_final)


func _on_player_died() -> void:
	if state != State.PLAYING:
		return
	state = State.GAME_OVER
	_death_sfx.play()
	Engine.time_scale = 0.5
	_transition_timer = 0.9
	_pending_action = "game_over"
	_freeze_hazards()


func _freeze_hazards() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_tree().get_nodes_in_group("shockwave"):
		node.process_mode = Node.PROCESS_MODE_DISABLED


func _run_pending_action() -> void:
	if _pending_action == "game_over":
		_pending_action = ""
		Engine.time_scale = 1.0
		Game.record_level_result(level_id, coins_collected, elapsed, false)
		_show_overlay("GAME OVER", "You collected %d / %d coins in %s." % [coins_collected, total_coins, UIHelpers.format_time(elapsed)], false)


func _show_overlay(title: String, body: String, is_final: bool) -> void:
	_overlay_title.text = title
	_overlay_body.text = body
	for child in _overlay_buttons.get_children():
		child.queue_free()
	if is_final:
		_add_overlay_button("Play Again", _restart_level)
		_add_overlay_button("Main Menu", _go_to_main_menu)
	else:
		_add_overlay_button("Retry", _restart_level)
		if state == State.LEVEL_COMPLETE:
			_add_overlay_button("Next Level", _next_level)
		_add_overlay_button("Main Menu", _go_to_main_menu)
	_overlay.visible = true
	if _overlay_buttons.get_child_count() > 0:
		_overlay_buttons.get_child(0).grab_focus()


func _add_overlay_button(text: String, callback: Callable) -> void:
	var button := UIHelpers.make_button(text, 28)
	button.custom_minimum_size = Vector2(190, 0)
	button.pressed.connect(callback)
	_overlay_buttons.add_child(button)


func _next_level() -> void:
	Game.selected_level = mini(level_id + 1, LevelData.LEVEL_COUNT)
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()
