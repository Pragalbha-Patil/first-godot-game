class_name PauseMenu
extends CanvasLayer
## Pause overlay with Resume, Restart, Settings and Main Menu.

signal resume_requested
signal restart_requested
signal main_menu_requested

var _root: Control
var _settings: SettingsMenu
var _resume_button: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide_menu()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UIHelpers.make_theme()
	add_child(_root)

	var dim := UIHelpers.make_full_rect(Color(0.02, 0.03, 0.08, 0.72))
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var title := UIHelpers.make_label("PAUSED", 52, UIHelpers.COLOR_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_resume_button = UIHelpers.make_button("Resume")
	_resume_button.pressed.connect(func(): resume_requested.emit())
	vbox.add_child(_resume_button)

	var restart := UIHelpers.make_button("Restart Level")
	restart.pressed.connect(func(): restart_requested.emit())
	vbox.add_child(restart)

	var settings := UIHelpers.make_button("Settings")
	settings.pressed.connect(_open_settings)
	vbox.add_child(settings)

	var menu := UIHelpers.make_button("Main Menu")
	menu.pressed.connect(func(): main_menu_requested.emit())
	vbox.add_child(menu)

	_settings = SettingsMenu.new()
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	add_child(_settings)


func show_menu() -> void:
	_root.visible = true
	_settings.visible = false
	_resume_button.grab_focus()


func hide_menu() -> void:
	_root.visible = false
	_settings.visible = false


func is_settings_open() -> bool:
	return _settings.visible


func _open_settings() -> void:
	_settings.visible = true
	_settings._load_values()


func _close_settings() -> void:
	_settings.visible = false
	_resume_button.grab_focus()
