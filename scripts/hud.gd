class_name HUD
extends CanvasLayer
## In-game heads-up display: hearts, coins, timer, level name, dash meter, boss bar.

const HEART_FULL: Texture2D = preload("res://assets/sprites/heart_full.png")
const HEART_EMPTY: Texture2D = preload("res://assets/sprites/heart_empty.png")
const CROWN: Texture2D = preload("res://assets/sprites/crown.png")
const COIN_ICON: Texture2D = preload("res://assets/sprites/coin.png")

var _hearts: Array[TextureRect] = []
var _coin_label: Label
var _time_label: Label
var _level_label: Label
var _dash_bar: ProgressBar
var _boss_bar: ProgressBar
var _boss_label: Label
var _boss_panel: Control
var _powerup_label: Label
var _message_label: Label
var _message_timer := 0.0
var _dash_ratio := 0.0
var _invincible_time := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIHelpers.make_theme()
	add_child(root)

	var top_left_panel := PanelContainer.new()
	_set_rect(top_left_panel, 0.0, 0.0, 0.0, 0.0, 24.0, 20.0, 320.0, 108.0)
	root.add_child(top_left_panel)
	var top_left := VBoxContainer.new()
	top_left.add_theme_constant_override("separation", 2)
	top_left_panel.add_child(top_left)
	var hearts_row := HBoxContainer.new()
	hearts_row.add_theme_constant_override("separation", 6)
	top_left.add_child(hearts_row)
	for i in Player.MAX_HEALTH:
		var heart := TextureRect.new()
		heart.texture = HEART_FULL
		heart.custom_minimum_size = Vector2(32, 32)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hearts_row.add_child(heart)
		_hearts.append(heart)

	var coin_box := HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 8)
	top_left.add_child(coin_box)
	var coin_icon := TextureRect.new()
	var coin_atlas := AtlasTexture.new()
	coin_atlas.atlas = COIN_ICON
	coin_atlas.region = Rect2(0, 0, 16, 16)
	coin_icon.texture = coin_atlas
	coin_icon.custom_minimum_size = Vector2(28, 28)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_box.add_child(coin_icon)
	_coin_label = UIHelpers.make_label("0 / 0", 26, UIHelpers.COLOR_ACCENT)
	coin_box.add_child(_coin_label)

	_level_label = UIHelpers.make_label("", 28, UIHelpers.COLOR_TEXT)
	_set_rect(_level_label, 0.5, 0.0, 0.5, 0.0, -360.0, 24.0, 360.0, 64.0)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_level_label)

	_time_label = UIHelpers.make_label("0:00", 30, UIHelpers.COLOR_TEXT)
	_set_rect(_time_label, 1.0, 0.0, 1.0, 0.0, -230.0, 24.0, -24.0, 66.0)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_time_label)

	_dash_bar = ProgressBar.new()
	_set_rect(_dash_bar, 0.0, 1.0, 0.0, 1.0, 24.0, -54.0, 220.0, -34.0)
	_dash_bar.show_percentage = false
	_dash_bar.max_value = 1.0
	_dash_bar.value = 1.0
	_dash_bar.add_theme_stylebox_override("background", _bar_style(Color(0.08, 0.1, 0.2, 0.9)))
	_dash_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.35, 0.85, 1.0, 1.0)))
	root.add_child(_dash_bar)
	var dash_label := UIHelpers.make_label("DASH", 20, UIHelpers.COLOR_MUTED)
	_set_rect(dash_label, 0.0, 1.0, 0.0, 1.0, 252.0, -60.0, 340.0, -28.0)
	root.add_child(dash_label)

	_powerup_label = UIHelpers.make_label("", 26, UIHelpers.COLOR_ACCENT)
	_set_rect(_powerup_label, 1.0, 1.0, 1.0, 1.0, -420.0, -62.0, -24.0, -26.0)
	_powerup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_powerup_label)

	_boss_panel = VBoxContainer.new()
	_set_rect(_boss_panel, 0.5, 0.0, 0.5, 0.0, -300.0, 72.0, 300.0, 138.0)
	_boss_panel.visible = false
	root.add_child(_boss_panel)
	var boss_header := HBoxContainer.new()
	boss_header.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_header.add_theme_constant_override("separation", 12)
	_boss_panel.add_child(boss_header)
	var crown := TextureRect.new()
	crown.texture = CROWN
	crown.custom_minimum_size = Vector2(36, 18)
	crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	boss_header.add_child(crown)
	_boss_label = UIHelpers.make_label("SLIME KING", 26, UIHelpers.COLOR_ACCENT)
	boss_header.add_child(_boss_label)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(600, 20)
	_boss_bar.show_percentage = false
	_boss_bar.max_value = SlimeKing.MAX_HEALTH
	_boss_bar.value = SlimeKing.MAX_HEALTH
	_boss_bar.add_theme_stylebox_override("background", _bar_style(Color(0.08, 0.1, 0.2, 0.9)))
	_boss_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.85, 0.3, 0.75, 1.0)))
	_boss_panel.add_child(_boss_bar)

	_message_label = UIHelpers.make_label("", 40, UIHelpers.COLOR_ACCENT)
	_set_rect(_message_label, 0.5, 0.5, 0.5, 0.5, -500.0, -170.0, 500.0, -104.0)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.modulate.a = 0.0
	root.add_child(_message_label)


func _set_rect(control: Control, left: float, top: float, right: float, bottom: float,
		offset_left: float, offset_top: float, offset_right: float, offset_bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = offset_left
	control.offset_top = offset_top
	control.offset_right = offset_right
	control.offset_bottom = offset_bottom


func _bar_style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(4)
	return box


func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		_message_label.modulate.a = clampf(_message_timer / 0.5, 0.0, 1.0)
	_dash_bar.value = 1.0 - _dash_ratio
	if _invincible_time > 0.0:
		_invincible_time = maxf(_invincible_time - delta, 0.0)
		_powerup_label.text = "INVINCIBLE %.1fs" % _invincible_time
	elif _powerup_label.text != "":
		_powerup_label.text = ""


func set_health(current: int, maximum: int) -> void:
	for i in _hearts.size():
		_hearts[i].texture = HEART_FULL if i < current else HEART_EMPTY
		_hearts[i].modulate = Color.WHITE if i < current else Color(0.8, 0.8, 0.9)


func set_coins(collected: int, total: int) -> void:
	_coin_label.text = "%d / %d" % [collected, total]


func set_time(seconds: float) -> void:
	_time_label.text = UIHelpers.format_time(seconds)


func set_level_name(level_name: String, level_id: int) -> void:
	_level_label.text = "LEVEL %d - %s" % [level_id, level_name.to_upper()]


func set_dash_ratio(ratio: float) -> void:
	_dash_ratio = clampf(ratio, 0.0, 1.0)


func set_invincible_time(seconds: float) -> void:
	_invincible_time = seconds
	if seconds <= 0.0:
		_powerup_label.text = ""


func show_boss_bar(current: int, maximum: int) -> void:
	_boss_panel.visible = true
	_boss_bar.max_value = maximum
	_boss_bar.value = current


func hide_boss_bar() -> void:
	_boss_panel.visible = false


func show_message(text: String, duration: float = 2.0) -> void:
	_message_label.text = text
	_message_timer = duration
	_message_label.modulate.a = 1.0
