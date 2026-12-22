class_name UIHelpers
extends RefCounted
## Shared UI styling helpers so every menu and HUD uses the same pixel-art look.

const FONT_BOLD: Font = preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const FONT_REGULAR: Font = preload("res://assets/fonts/PixelOperator8.ttf")

const COLOR_TEXT := Color(0.95, 0.96, 1.0, 1.0)
const COLOR_MUTED := Color(0.62, 0.68, 0.82, 1.0)
const COLOR_ACCENT := Color(1.0, 0.82, 0.28, 1.0)
const COLOR_DANGER := Color(1.0, 0.42, 0.45, 1.0)
const COLOR_PANEL := Color(0.07, 0.09, 0.18, 0.94)
const COLOR_BUTTON := Color(0.16, 0.2, 0.36, 1.0)
const COLOR_BUTTON_HOVER := Color(0.24, 0.3, 0.52, 1.0)
const COLOR_BUTTON_PRESSED := Color(0.12, 0.15, 0.28, 1.0)
const COLOR_BUTTON_DISABLED := Color(0.11, 0.12, 0.2, 1.0)


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT_REGULAR
	theme.default_font_size = 26
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_color("font_color", "Button", COLOR_TEXT)
	theme.set_color("font_hover_color", "Button", COLOR_ACCENT)
	theme.set_color("font_pressed_color", "Button", COLOR_ACCENT)
	theme.set_color("font_focus_color", "Button", COLOR_ACCENT)
	theme.set_color("font_disabled_color", "Button", COLOR_MUTED)
	theme.set_stylebox("normal", "Button", _button_box(COLOR_BUTTON))
	theme.set_stylebox("hover", "Button", _button_box(COLOR_BUTTON_HOVER))
	theme.set_stylebox("pressed", "Button", _button_box(COLOR_BUTTON_PRESSED))
	theme.set_stylebox("focus", "Button", _button_box(COLOR_BUTTON_HOVER, COLOR_ACCENT))
	theme.set_stylebox("disabled", "Button", _button_box(COLOR_BUTTON_DISABLED))
	theme.set_stylebox("panel", "PanelContainer", _panel_box())
	theme.set_stylebox("panel", "Panel", _panel_box())
	theme.set_color("font_color", "CheckBox", COLOR_TEXT)
	theme.set_color("font_hover_color", "CheckBox", COLOR_ACCENT)
	theme.set_color("font_pressed_color", "CheckBox", COLOR_ACCENT)
	theme.set_color("font_focus_color", "CheckBox", COLOR_ACCENT)
	theme.set_stylebox("focus", "CheckBox", _button_box(Color(0, 0, 0, 0), COLOR_ACCENT))
	theme.set_stylebox("normal", "CheckBox", _button_box(Color(0, 0, 0, 0)))
	theme.set_stylebox("hover", "CheckBox", _button_box(Color(1, 1, 1, 0.06)))
	theme.set_stylebox("pressed", "CheckBox", _button_box(Color(0, 0, 0, 0)))
	theme.set_stylebox("hover_pressed", "CheckBox", _button_box(Color(1, 1, 1, 0.06)))
	return theme


static func _button_box(color: Color, border_color: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border_color
	box.set_border_width_all(4 if border_color.a > 0.0 else 0)
	box.set_corner_radius_all(6)
	box.content_margin_left = 20.0
	box.content_margin_right = 20.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box


static func _panel_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = COLOR_PANEL
	box.border_color = Color(0.35, 0.42, 0.68, 1.0)
	box.set_border_width_all(4)
	box.set_corner_radius_all(8)
	box.content_margin_left = 26.0
	box.content_margin_right = 26.0
	box.content_margin_top = 22.0
	box.content_margin_bottom = 22.0
	return box


static func make_label(text: String, font_size: int = 26, color: Color = COLOR_TEXT, bold := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT_BOLD if bold else FONT_REGULAR)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(text: String, font_size: int = 26) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", FONT_REGULAR)
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = Vector2(300, 0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_ALL
	return button


static func make_full_rect(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	return rect


static func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]
