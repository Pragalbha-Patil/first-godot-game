extends Control
## Level select panel listing every level with lock state and best records.

signal closed

var _list: VBoxContainer
var _back_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UIHelpers.make_theme()
	_build()


func _build() -> void:
	var dim := UIHelpers.make_full_rect(Color(0.02, 0.03, 0.08, 0.78))
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := UIHelpers.make_label("LEVEL SELECT", 52, UIHelpers.COLOR_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	vbox.add_child(_list)

	_back_button = UIHelpers.make_button("Back")
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(func(): closed.emit())
	vbox.add_child(_back_button)


func open() -> void:
	visible = true
	_refresh()
	_back_button.grab_focus()


func _refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	for info in LevelData.LEVELS:
		var level_id := int(info["id"])
		var unlocked := Game.is_unlocked(level_id)
		var button := UIHelpers.make_button("", 26)
		button.custom_minimum_size = Vector2(800, 0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var best_coins := int(Game.best_coins.get(level_id, 0))
		var best_time := float(Game.best_times.get(level_id, 0.0))
		var record := ""
		if best_time > 0.0:
			record = "   Best: %d coins, %s" % [best_coins, UIHelpers.format_time(best_time)]
		if unlocked:
			button.text = "%d. %s - %s%s" % [level_id, info["name"], info["description"], record]
			button.pressed.connect(_on_level_pressed.bind(level_id))
		else:
			button.text = "%d. %s - LOCKED" % [level_id, info["name"]]
			button.disabled = true
		_list.add_child(button)


func _on_level_pressed(level_id: int) -> void:
	Game.selected_level = level_id
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		closed.emit()
