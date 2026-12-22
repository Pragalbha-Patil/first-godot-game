class_name LevelData
extends RefCounted
## Level catalogue and handcrafted level definitions.
##
## Every level is described by a "plan" dictionary consumed by [LevelBuilder]:
##   tiles: Dictionary[Vector2i, Vector2i]  cell -> atlas coords (Mid layer)
##   background: Dictionary[Vector2i, Vector2i]  cell -> atlas coords (Background layer)
##   coins: Array[Vector2]  world positions
##   enemies: Array[Dictionary]  {"pos": Vector2, "variant": String}
##   powerups: Array[Dictionary]  {"pos": Vector2, "kind": String}
##   platforms: Array[Dictionary]  {"pos": Vector2, "moving": bool, ...}
##   spawn: Vector2, goal: Vector2, boss: Variant (Vector2 or null)
##   bounds: Rect2i, kill_y: float, camera_limit_bottom: int
##   labels: Array[Dictionary], require_all_coins: bool, goal_locked: bool, goal_hidden: bool

const TILE_SIZE := 16
const LEVEL_COUNT := 5

const LEVELS := [
	{
		"id": 1, "name": "Green Hills", "type": "handcrafted", "theme": "grass",
		"description": "The original adventure, remastered.",
		"require_all_coins": true, "par_time": 150.0,
	},
	{
		"id": 2, "name": "Stone Ruins", "type": "procedural", "theme": "stone",
		"description": "Ancient bricks and restless slimes.",
		"seed": 20260214, "width": 150, "difficulty": 1,
		"require_all_coins": false, "par_time": 150.0,
	},
	{
		"id": 3, "name": "Frost Caverns", "type": "procedural", "theme": "frost",
		"description": "Icy ledges and hopping purple slimes.",
		"seed": 31415926, "width": 170, "difficulty": 2,
		"require_all_coins": false, "par_time": 170.0,
	},
	{
		"id": 4, "name": "Ember Peaks", "type": "procedural", "theme": "ember",
		"description": "A sunset climb over dangerous drops.",
		"seed": 27182818, "width": 190, "difficulty": 3,
		"require_all_coins": false, "par_time": 190.0,
	},
	{
		"id": 5, "name": "Slime King's Lair", "type": "boss", "theme": "lair",
		"description": "Defeat the Slime King to save the kingdom!",
		"require_all_coins": false, "par_time": 180.0,
	},
]

const LEVEL_01_TILES: LevelTiles = preload("res://resources/levels/level_01.tres")

const COINS_LEVEL_1: Array[Vector2] = [
	Vector2(87, 57), Vector2(134, -55), Vector2(248, 57), Vector2(248, -39),
	Vector2(232, 57), Vector2(24, 24), Vector2(377, 39), Vector2(503, 21),
	Vector2(585, -105), Vector2(857, -39), Vector2(872, -39), Vector2(631, 38),
	Vector2(680, -71), Vector2(489, -87), Vector2(440, -135), Vector2(968, 27),
	Vector2(857, -54), Vector2(872, -54), Vector2(838, -39), Vector2(820, -37),
	Vector2(801, -36), Vector2(782, -36), Vector2(762, -37), Vector2(728, -39),
	Vector2(744, -39), Vector2(728, -53), Vector2(744, -53), Vector2(729, -67),
	Vector2(872, -68), Vector2(776, 57), Vector2(696, 57),
]

const ENEMIES_LEVEL_1: Array[Dictionary] = [
	{"pos": Vector2(537, 63), "variant": "green"},
	{"pos": Vector2(215, -16), "variant": "green"},
	{"pos": Vector2(600, 64), "variant": "green"},
	{"pos": Vector2(184, 63), "variant": "green"},
	{"pos": Vector2(696, 64), "variant": "green"},
	{"pos": Vector2(936, 80), "variant": "green"},
]

const PLATFORMS_LEVEL_1: Array[Dictionary] = [
	{"pos": Vector2(61, -21), "moving": false},
	{
		"pos": Vector2(386, 38), "moving": true, "duration": 3.5,
		"waypoints": [
			Vector2(-1, -1), Vector2(9, -9), Vector2(23, -23), Vector2(11, -144),
			Vector2(37, 0), Vector2(51, 0), Vector2(69, -33), Vector2(78, -1),
		],
	},
]

const LABELS_LEVEL_1: Array[Dictionary] = [
	{"pos": Vector2(-95, -14), "size": Vector2(115, 16), "text": "Space to jump..."},
	{"pos": Vector2(2, -80), "size": Vector2(135, 23), "text": "Arrow keys to move..."},
	{"pos": Vector2(374, 55), "size": Vector2(40, 23), "text": "Don't fall here..."},
	{"pos": Vector2(104, 27), "size": Vector2(183, 23), "text": "Jump on slime to kill..."},
	{"pos": Vector2(230, -88), "size": Vector2(159, 23), "text": "Collect all coins to win..."},
	{"pos": Vector2(735, -85), "size": Vector2(133, 23), "text": "Stairway to heaven..."},
	{"pos": Vector2(479, -142), "size": Vector2(113, 9), "text": "Great job!", "align": "center"},
	{
		"pos": Vector2(459, -200), "size": Vector2(152, 20),
		"text": "PSP's First Godot Game\nThanks for playing!",
		"align": "center", "autowrap": true, "uppercase": true,
	},
]

const BOSS_ARENA_WIDTH := 40
const BOSS_ARENA_HEIGHT := 22
const BOSS_ARENA_GROUND := 14


static func get_level_info(level_id: int) -> Dictionary:
	for info in LEVELS:
		if int(info["id"]) == level_id:
			return info
	return LEVELS[0]


static func get_level(level_id: int) -> Dictionary:
	var info := get_level_info(level_id)
	match str(info["type"]):
		"handcrafted":
			return _build_level_1(info)
		"boss":
			return _build_boss_level(info)
		_:
			return LevelGenerator.generate(info)


static func _decode_cells(data: PackedInt32Array) -> Dictionary:
	var cells := {}
	var count := data.size() / 3
	for i in count:
		var v0 := data[i * 3]
		var v1 := data[i * 3 + 1]
		var v2 := data[i * 3 + 2]
		var x := v0 & 0xFFFF
		var y := (v0 >> 16) & 0xFFFF
		if x >= 0x8000:
			x -= 0x10000
		if y >= 0x8000:
			y -= 0x10000
		var atlas_x := (v1 >> 16) & 0xFFFF
		var atlas_y := v2 & 0xFFFF
		cells[Vector2i(x, y)] = Vector2i(atlas_x, atlas_y)
	return cells


static func _build_level_1(info: Dictionary) -> Dictionary:
	var tiles := _decode_cells(LEVEL_01_TILES.mid)
	return {
		"id": 1,
		"name": info["name"],
		"theme": info["theme"],
		"tiles": tiles,
		"background": _decode_cells(LEVEL_01_TILES.background),
		"coins": COINS_LEVEL_1.duplicate(),
		"enemies": ENEMIES_LEVEL_1.duplicate(true),
		"powerups": [],
		"platforms": PLATFORMS_LEVEL_1.duplicate(true),
		"spawn": Vector2(48, 3),
		"goal": Vector2(1040, 40),
		"goal_locked": true,
		"goal_hidden": false,
		"boss": null,
		"bounds": Rect2i(0, -8, 67, 16),
		"kill_y": 145.0,
		"camera_limit_bottom": 131,
		"labels": LABELS_LEVEL_1.duplicate(true),
		"gaps": [],
		"steps": [],
		"require_all_coins": true,
	}


static func _build_boss_level(info: Dictionary) -> Dictionary:
	var width := BOSS_ARENA_WIDTH
	var height := BOSS_ARENA_HEIGHT
	var gy := BOSS_ARENA_GROUND
	var solid := {}
	for x in width:
		for y in range(gy, height):
			solid[Vector2i(x, y)] = true
	# Arena walls.
	for y in range(gy - 8, height):
		solid[Vector2i(0, y)] = true
		solid[Vector2i(1, y)] = true
		solid[Vector2i(width - 2, y)] = true
		solid[Vector2i(width - 1, y)] = true
	var theme_cfg: Dictionary = LevelGenerator.THEMES["lair"]
	var tiles := {}
	for cell in solid:
		if solid.has(Vector2i(cell.x, cell.y - 1)):
			tiles[cell] = Vector2i(theme_cfg["fill"], 1 + (LevelGenerator.hash_cell(cell.x, cell.y) % 2))
		else:
			tiles[cell] = Vector2i(theme_cfg["top"], 0)
	var bg := {}
	for x in width:
		for y in height:
			bg[Vector2i(x, y)] = Vector2i(theme_cfg["bg_col"], 9 + (y * 7) / height)
	var coins: Array[Vector2] = []
	for cx in [8, 10, 12, 27, 29, 31]:
		coins.append(Vector2(cx * TILE_SIZE + 8, (gy - 5) * TILE_SIZE + 8))
	var platforms := [
		{"pos": Vector2(9 * TILE_SIZE, (gy - 4) * TILE_SIZE), "moving": false},
		{"pos": Vector2(28 * TILE_SIZE, (gy - 4) * TILE_SIZE), "moving": false},
	]
	return {
		"id": int(info["id"]),
		"name": info["name"],
		"theme": info["theme"],
		"tiles": tiles,
		"background": bg,
		"coins": coins,
		"enemies": [],
		"powerups": [
			{"pos": Vector2(10 * TILE_SIZE + 8, (gy - 6) * TILE_SIZE + 8), "kind": "apple"},
			{"pos": Vector2(29 * TILE_SIZE + 8, (gy - 6) * TILE_SIZE + 8), "kind": "apple"},
		],
		"platforms": platforms,
		"spawn": Vector2(4 * TILE_SIZE + 8, gy * TILE_SIZE),
		"goal": Vector2((width - 6) * TILE_SIZE + 8, gy * TILE_SIZE - 24),
		"goal_locked": false,
		"goal_hidden": true,
		"boss": Vector2((width - 10) * TILE_SIZE + 8, gy * TILE_SIZE),
		"bounds": Rect2i(0, 0, width, height),
		"kill_y": height * TILE_SIZE + 16.0,
		"camera_limit_bottom": height * TILE_SIZE,
		"labels": [],
		"gaps": [],
		"steps": [],
		"require_all_coins": false,
	}
