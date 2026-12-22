class_name SurvivorPauseMenu
extends CanvasLayer

signal resume_requested

var _root: Control


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UIHelpers.make_theme()
	add_child(_root)
	_root.add_child(UIHelpers.make_full_rect(Color(0.01, 0.01, 0.025, 0.86)))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	var title := UIHelpers.make_label("PAUSED", 34, UIHelpers.COLOR_ACCENT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var resume := UIHelpers.make_button("Resume", 22)
	resume.pressed.connect(func(): resume_requested.emit())
	vbox.add_child(resume)
	var restart := UIHelpers.make_button("Restart Run", 22)
	restart.pressed.connect(_restart)
	vbox.add_child(restart)
	var menu := UIHelpers.make_button("Main Menu", 22)
	menu.pressed.connect(_main_menu)
	vbox.add_child(menu)
	resume.grab_focus.call_deferred()


func open() -> void:
	visible = true


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func _restart() -> void:
	Music.stream_paused = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func _main_menu() -> void:
	Music.stream_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
