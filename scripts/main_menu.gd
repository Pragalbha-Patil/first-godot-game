extends Control
## Title screen: Play, Level Select, Settings and Quit.

const LEVEL_SELECT_SCENE := preload("res://scenes/level_select.tscn")

var _settings: SettingsMenu
var _level_select: Control
var _main_panel: Control
var _play_button: Button
var _continue_button: Button
var _level_select_button: Button
var _settings_button: Button
var _quit_button: Button
var _title_label: Label
var _subtitle_label: Label
var _progress_label: Label
var _time := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UIHelpers.make_theme()
	_build()
	_refresh()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.055, 0.12, 1.0)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var sky_gradient := Gradient.new()
	sky_gradient.colors = PackedColorArray([
		Color(0.035, 0.06, 0.16), Color(0.11, 0.22, 0.38), Color(0.24, 0.34, 0.48)
	])
	sky_gradient.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	var sky_texture := GradientTexture2D.new()
	sky_texture.gradient = sky_gradient
	sky_texture.width = 1920
	sky_texture.height = 1080
	sky_texture.fill_from = Vector2(0.5, 0.0)
	sky_texture.fill_to = Vector2(0.5, 1.0)
	var sky := TextureRect.new()
	sky.texture = sky_texture
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sky)

	var vignette := ColorRect.new()
	vignette.color = Color(0.02, 0.03, 0.08, 0.22)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.offset_left = 80.0
	vignette.offset_top = 60.0
	vignette.offset_right = -80.0
	vignette.offset_bottom = -60.0
	add_child(vignette)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)

	_main_panel = VBoxContainer.new()
	_main_panel.add_theme_constant_override("separation", 12)
	_main_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(_main_panel)

	_title_label = UIHelpers.make_label("FIRST GODOT GAME", 68, UIHelpers.COLOR_ACCENT)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_panel.add_child(_title_label)

	_subtitle_label = UIHelpers.make_label("A tiny knight. A lot of slimes.", 28, UIHelpers.COLOR_MUTED)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_panel.add_child(_subtitle_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	_main_panel.add_child(spacer)

	_continue_button = UIHelpers.make_button("Continue")
	_continue_button.pressed.connect(_on_continue_pressed)
	_main_panel.add_child(_continue_button)

	_play_button = UIHelpers.make_button("New Game")
	_play_button.pressed.connect(_on_play_pressed)
	_main_panel.add_child(_play_button)

	_level_select_button = UIHelpers.make_button("Level Select")
	_level_select_button.pressed.connect(_on_level_select_pressed)
	_main_panel.add_child(_level_select_button)

	_settings_button = UIHelpers.make_button("Settings")
	_settings_button.pressed.connect(_on_settings_pressed)
	_main_panel.add_child(_settings_button)

	_quit_button = UIHelpers.make_button("Quit")
	_quit_button.pressed.connect(_on_quit_pressed)
	_main_panel.add_child(_quit_button)

	_progress_label = UIHelpers.make_label("", 24, UIHelpers.COLOR_MUTED)
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_panel.add_child(_progress_label)

	_settings = SettingsMenu.new()
	_settings.visible = false
	_settings.closed.connect(_on_settings_closed)
	add_child(_settings)

	_level_select = LEVEL_SELECT_SCENE.instantiate()
	_level_select.visible = false
	_level_select.closed.connect(_on_level_select_closed)
	add_child(_level_select)


func _refresh() -> void:
	var has_progress := Game.unlocked_level > 1 or Game.completed or not Game.best_coins.is_empty()
	_continue_button.visible = has_progress
	_play_button.text = "New Game" if has_progress else "Play"
	_progress_label.text = "Levels unlocked: %d / %d   Coins collected: %d" % [
		Game.unlocked_level, LevelData.LEVEL_COUNT, Game.total_coins_collected,
	]
	if Game.completed:
		_progress_label.text = "You saved the kingdom!   " + _progress_label.text
	if _continue_button.visible:
		_continue_button.grab_focus()
	else:
		_play_button.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	_title_label.modulate = Color(1.0, 1.0, 1.0, 0.9 + 0.1 * sin(_time * 2.0))


func _on_continue_pressed() -> void:
	Game.selected_level = clampi(Game.unlocked_level, 1, LevelData.LEVEL_COUNT)
	_start_game()


func _on_play_pressed() -> void:
	Game.reset_progress()
	Game.selected_level = 1
	_start_game()


func _start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_level_select_pressed() -> void:
	_main_panel.visible = false
	_level_select.open()


func _on_level_select_closed() -> void:
	_level_select.visible = false
	_main_panel.visible = true
	_refresh()


func _on_settings_pressed() -> void:
	_main_panel.visible = false
	_settings.visible = true
	_settings._load_values()


func _on_settings_closed() -> void:
	_settings.visible = false
	_main_panel.visible = true
	_refresh()


func _on_quit_pressed() -> void:
	get_tree().quit()
