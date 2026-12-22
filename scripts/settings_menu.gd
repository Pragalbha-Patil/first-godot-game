class_name SettingsMenu
extends Control
## Settings panel: audio volumes, fullscreen and screen shake.

signal closed

var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen_check: CheckBox
var _shake_check: CheckBox
var _back_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UIHelpers.make_theme()
	_build()
	_load_values()


func _build() -> void:
	var dim := UIHelpers.make_full_rect(Color(0.02, 0.03, 0.08, 0.72))
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	panel.add_child(vbox)

	var title := UIHelpers.make_label("SETTINGS", 52, UIHelpers.COLOR_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_master_slider = _add_slider(vbox, "Master volume")
	_music_slider = _add_slider(vbox, "Music volume")
	_sfx_slider = _add_slider(vbox, "SFX volume")

	_fullscreen_check = CheckBox.new()
	_fullscreen_check.text = "Fullscreen"
	_fullscreen_check.add_theme_font_size_override("font_size", 30)
	vbox.add_child(_fullscreen_check)

	_shake_check = CheckBox.new()
	_shake_check.text = "Screen shake"
	_shake_check.add_theme_font_size_override("font_size", 30)
	vbox.add_child(_shake_check)

	_back_button = UIHelpers.make_button("Back")
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(_on_back_pressed)
	vbox.add_child(_back_button)


func _add_slider(parent: VBoxContainer, label_text: String) -> HSlider:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var label := UIHelpers.make_label(label_text, 28, UIHelpers.COLOR_TEXT)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(560, 28)
	slider.value_changed.connect(_on_value_changed)
	row.add_child(slider)
	return slider


func _load_values() -> void:
	_master_slider.set_value_no_signal(Game.master_volume)
	_music_slider.set_value_no_signal(Game.music_volume)
	_sfx_slider.set_value_no_signal(Game.sfx_volume)
	_fullscreen_check.set_pressed_no_signal(Game.fullscreen)
	_shake_check.set_pressed_no_signal(Game.screen_shake)


func _on_value_changed(_value: float) -> void:
	_apply()


func _apply() -> void:
	Game.update_settings(
		_master_slider.value,
		_music_slider.value,
		_sfx_slider.value,
		_fullscreen_check.button_pressed,
		_shake_check.button_pressed
	)


func _on_back_pressed() -> void:
	_apply()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
