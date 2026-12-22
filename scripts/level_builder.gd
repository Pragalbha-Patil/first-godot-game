class_name LevelBuilder
extends RefCounted
## Instantiates a level plan (see [LevelData]) into live scene nodes.

const TILE := 16
const TILESET: TileSet = preload("res://resources/world_tileset.tres")
const COIN_SCENE := preload("res://scenes/coin.tscn")
const SLIME_SCENE := preload("res://scenes/slime.tscn")
const PLATFORM_SCENE := preload("res://scenes/platform.tscn")
const MOVING_PLATFORM_SCENE := preload("res://scenes/moving_platform.tscn")
const POWERUP_SCENE := preload("res://scenes/powerup.tscn")
const GOAL_SCENE := preload("res://scenes/goal.tscn")
const BOSS_SCENE := preload("res://scenes/boss.tscn")
const KILLZONE_SCENE := preload("res://scenes/killzone.tscn")
const FONT: Font = preload("res://assets/fonts/PixelOperator8.ttf")
const LABEL_COLOR := Color(0.0117647, 0.14902, 0.34902, 1.0)


static func build(plan: Dictionary, parent: Node2D) -> Dictionary:
	var result := {
		"coins": [], "enemies": [], "powerups": [], "platforms": [],
		"goal": null, "boss": null, "killzone": null, "labels": [],
		"background": null, "mid": null,
	}

	_add_sky(parent, str(plan.get("theme", "grass")))

	var background := TileMapLayer.new()
	background.name = "Background"
	background.tile_set = TILESET
	background.z_index = -10
	background.collision_enabled = false
	background.navigation_enabled = false
	background.modulate = Color(0.62, 0.72, 0.9, 0.32)
	for cell in plan["background"]:
		background.set_cell(cell, 0, plan["background"][cell])
	parent.add_child(background)
	result["background"] = background

	var mid := TileMapLayer.new()
	mid.name = "Mid"
	mid.tile_set = TILESET
	for cell in plan["tiles"]:
		mid.set_cell(cell, 0, plan["tiles"][cell])
	parent.add_child(mid)
	result["mid"] = mid

	var coins_root := _make_group(parent, "Coins")
	for pos in plan["coins"]:
		var coin := COIN_SCENE.instantiate()
		coin.position = pos
		coins_root.add_child(coin)
		result["coins"].append(coin)

	var enemies_root := _make_group(parent, "Enemies")
	for entry in plan["enemies"]:
		var slime := SLIME_SCENE.instantiate()
		slime.position = entry["pos"]
		slime.variant = str(entry.get("variant", "green"))
		enemies_root.add_child(slime)
		result["enemies"].append(slime)

	var powerups_root := _make_group(parent, "Powerups")
	for entry in plan["powerups"]:
		var powerup := POWERUP_SCENE.instantiate()
		powerup.position = entry["pos"]
		powerup.kind = str(entry.get("kind", "apple"))
		powerups_root.add_child(powerup)
		result["powerups"].append(powerup)

	var platforms_root := _make_group(parent, "Platforms")
	for entry in plan["platforms"]:
		var platform: Node2D
		if entry.get("moving", false):
			platform = MOVING_PLATFORM_SCENE.instantiate()
			platform.waypoints = entry.get("waypoints", [])
			platform.duration = float(entry.get("duration", 3.0))
		else:
			platform = PLATFORM_SCENE.instantiate()
		platform.position = entry["pos"]
		platforms_root.add_child(platform)
		result["platforms"].append(platform)

	var labels_root := _make_group(parent, "Labels")
	for entry in plan.get("labels", []):
		var label := Label.new()
		label.position = entry["pos"]
		label.size = entry["size"]
		label.text = entry["text"]
		label.add_theme_font_override("font", FONT)
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", LABEL_COLOR)
		if entry.get("align", "") == "center":
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if entry.get("autowrap", false):
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if entry.get("uppercase", false):
			label.uppercase = true
		labels_root.add_child(label)
		result["labels"].append(label)

	var goal := GOAL_SCENE.instantiate()
	goal.position = plan["goal"]
	goal.locked = bool(plan.get("goal_locked", false))
	goal.hidden_until_unlocked = bool(plan.get("goal_hidden", false))
	parent.add_child(goal)
	result["goal"] = goal

	if plan.get("boss") != null:
		var boss := BOSS_SCENE.instantiate()
		boss.position = plan["boss"]
		parent.add_child(boss)
		result["boss"] = boss

	var killzone := KILLZONE_SCENE.instantiate()
	killzone.position = Vector2(0, plan["kill_y"])
	parent.add_child(killzone)
	result["killzone"] = killzone

	return result


static func _add_sky(parent: Node2D, theme_name: String) -> void:
	var palettes := {
		"grass": [Color("#153967"), Color("#277eb1"), Color("#87c7cf")],
		"stone": [Color("#171d2d"), Color("#33435f"), Color("#727c91")],
		"frost": [Color("#142d4c"), Color("#3f74a3"), Color("#b8e2e8")],
		"ember": [Color("#2a1027"), Color("#9a3d45"), Color("#ef9b62")],
		"lair": [Color("#130c22"), Color("#352047"), Color("#6c3f68")],
	}
	var colors: Array = palettes.get(theme_name, palettes["grass"])
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray(colors)
	gradient.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 1920
	texture.height = 1080
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	var layer := CanvasLayer.new()
	layer.name = "Sky"
	layer.layer = -20
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	parent.add_child(layer)


static func apply_camera_limits(camera: Camera2D, plan: Dictionary) -> void:
	var bounds: Rect2i = plan["bounds"]
	camera.limit_left = bounds.position.x * TILE
	camera.limit_top = bounds.position.y * TILE
	camera.limit_right = (bounds.position.x + bounds.size.x) * TILE
	camera.limit_bottom = int(plan["camera_limit_bottom"])


static func _make_group(parent: Node, group_name: String) -> Node2D:
	var node := Node2D.new()
	node.name = group_name
	parent.add_child(node)
	return node
