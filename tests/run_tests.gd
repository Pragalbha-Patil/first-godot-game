extends SceneTree
## Headless test runner: `godot --headless --path . --script res://tests/run_tests.gd`

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run_all()
	print("TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + message)


func _run_all() -> void:
	_test_level_catalogue()
	_test_roguelite_foundation()
	_test_level_1_integrity()
	_test_procedural_levels()
	_test_boss_level()
	_test_tileset()
	_test_game_state()
	_test_scene_instantiation()


func _test_roguelite_foundation() -> void:
	_check(ProjectSettings.get_setting("application/config/name") == "First Knight", "project uses First Knight title")
	for action in ["move_up", "move_down", "move_left", "move_right", "dash", "active_ability"]:
		_check(InputMap.has_action(action), "roguelite input exists: " + action)
	for path in ["res://scenes/run.tscn", "res://scenes/survivor_player.tscn",
			"res://scenes/survivor_enemy.tscn", "res://scenes/survivor_projectile.tscn",
			"res://scenes/experience_shard.tscn", "res://scenes/run_coin.tscn"]:
		var packed: PackedScene = load(path)
		_check(packed != null, "roguelite scene loads: " + path)
		if packed != null:
			var instance := packed.instantiate()
			_check(instance != null, "roguelite scene instantiates: " + path)
			instance.free()
	var pause_script: Script = load("res://scripts/survivor_pause_menu.gd")
	var darkness_script: Script = load("res://scripts/player_darkness.gd")
	_check(pause_script != null, "survivor pause menu script loads")
	_check(darkness_script != null, "player darkness script loads")


func _test_level_catalogue() -> void:
	_check(LevelData.LEVELS.size() == LevelData.LEVEL_COUNT, "level count matches catalogue")
	_check(LevelData.LEVEL_COUNT == 5, "five levels are defined")
	for info in LevelData.LEVELS:
		_check(not str(info["name"]).is_empty(), "level %d has a name" % int(info["id"]))
		_check(not str(info["description"]).is_empty(), "level %d has a description" % int(info["id"]))


func _test_level_1_integrity() -> void:
	var plan := LevelData.get_level(1)
	_check(plan["coins"].size() == 31, "level 1 has 31 coins (got %d)" % plan["coins"].size())
	_check(plan["enemies"].size() == 6, "level 1 has 6 slimes")
	_check(plan["platforms"].size() == 2, "level 1 has 2 platforms")
	_check(plan["tiles"].size() > 300, "level 1 has terrain tiles")
	_check(plan["background"].size() > 9000, "level 1 has background tiles")
	_check(plan["goal_locked"], "level 1 portal requires all coins")
	_check(plan["spawn"] == Vector2(48, 3), "level 1 spawn preserved")
	_check(plan["kill_y"] == 145.0, "level 1 killzone preserved")
	_check(plan["camera_limit_bottom"] == 131, "level 1 camera limit preserved")
	_check(plan["labels"].size() == 8, "level 1 tutorial labels preserved")
	for enemy in plan["enemies"]:
		var pos: Vector2 = enemy["pos"]
		var cell := Vector2i(floori(pos.x / 16.0), floori(pos.y / 16.0))
		var supported := false
		for dy in range(0, 3):
			if _is_solid(plan["tiles"], cell + Vector2i(0, dy)):
				supported = true
		_check(supported, "level 1 enemy at %s has nearby ground" % pos)
	var solid := 0
	for cell in plan["tiles"]:
		var atlas: Vector2i = plan["tiles"][cell]
		if atlas.y <= 2 and atlas.x <= 11:
			solid += 1
	_check(solid > 250, "level 1 has solid terrain")
	_check(plan["tiles"].has(Vector2i(34, 0)), "multi-cell tile origin preserved")
	_check(plan["tiles"][Vector2i(34, 0)] == Vector2i(2, 4), "multi-cell tile atlas preserved")


func _test_procedural_levels() -> void:
	for level_id in [2, 3, 4]:
		var plan := LevelData.get_level(level_id)
		var again := LevelData.get_level(level_id)
		_check(plan["tiles"].size() == again["tiles"].size(), "level %d generation is deterministic" % level_id)
		_check(plan["coins"].size() >= 10, "level %d has coins" % level_id)
		_check(plan["enemies"].size() >= 1, "level %d has enemies" % level_id)
		_check(plan["powerups"].size() >= 1, "level %d has power-ups" % level_id)
		_check(plan["goal"] != null, "level %d has a goal" % level_id)
		_check(not plan["goal_locked"], "level %d goal is unlocked" % level_id)
		_check(_is_traversable(plan), "level %d is traversable" % level_id)
		_check(_spawn_is_safe(plan), "level %d spawn is on solid ground" % level_id)
		_check(_goal_is_safe(plan), "level %d goal is on solid ground" % level_id)


func _test_boss_level() -> void:
	var plan := LevelData.get_level(5)
	_check(plan["boss"] != null, "boss level has a boss")
	_check(plan["goal_hidden"], "boss level goal starts hidden")
	_check(plan["coins"].size() >= 4, "boss level has coins")
	_check(plan["powerups"].size() >= 1, "boss level has healing")
	_check(_spawn_is_safe(plan), "boss level spawn is safe")


func _test_tileset() -> void:
	var tileset: TileSet = load("res://resources/world_tileset.tres")
	_check(tileset != null, "tileset resource loads")
	if tileset == null:
		return
	_check(tileset.tile_size == Vector2i(16, 16), "tileset tile size is 16x16")
	var source := tileset.get_source(0) as TileSetAtlasSource
	_check(source != null, "tileset atlas source exists")
	if source == null:
		return
	_check(source.get_tiles_count() == 119, "tileset defines 119 tiles (got %d)" % source.get_tiles_count())
	var solid_count := 0
	for i in source.get_tiles_count():
		var coords := source.get_tile_id(i)
		if source.get_tile_data(coords, 0).get_collision_polygons_count(0) > 0:
			solid_count += 1
	_check(solid_count == 37, "tileset has 37 solid tiles (got %d)" % solid_count)
	_check(source.get_tile_size_in_atlas(Vector2i(2, 4)) == Vector2i(3, 3), "multi-cell tile size preserved")


func _test_game_state() -> void:
	var state: Node = load("res://scripts/game_state.gd").new()
	state.persist = false
	_check(state.has_method("save_progress"), "game state exposes save_progress")
	_check(state.has_method("record_level_result"), "game state exposes record_level_result")
	_check(state.has_method("update_settings"), "game state exposes update_settings")
	state.unlocked_level = 1
	state.record_level_result(1, 31, 42.5, true)
	_check(state.unlocked_level == 2, "winning level 1 unlocks level 2")
	_check(int(state.best_coins[1]) == 31, "best coin record stored")
	_check(is_equal_approx(float(state.best_times[1]), 42.5), "best time stored")
	state.record_level_result(1, 10, 99.0, true)
	_check(int(state.best_coins[1]) == 31, "worse coin run does not overwrite record")
	_check(is_equal_approx(float(state.best_times[1]), 42.5), "slower run does not overwrite record")
	state.record_level_result(2, 5, 10.0, false)
	_check(state.unlocked_level == 2, "losing does not unlock next level")
	for level_id in [2, 3, 4]:
		state.record_level_result(level_id, 6, 60.0, true)
	_check(state.is_unlocked(5), "level 5 unlocked after clearing levels 1-4")
	state.record_level_result(5, 6, 60.0, true)
	_check(state.completed, "beating level 5 completes the game")
	state.reset_progress()
	_check(state.unlocked_level == 1 and not state.completed, "reset clears progress")
	state.free()


func _test_scene_instantiation() -> void:
	for path in ["res://scenes/player.tscn", "res://scenes/slime.tscn", "res://scenes/coin.tscn",
			"res://scenes/platform.tscn", "res://scenes/moving_platform.tscn", "res://scenes/powerup.tscn",
			"res://scenes/goal.tscn", "res://scenes/boss.tscn", "res://scenes/shockwave.tscn",
			"res://scenes/killzone.tscn", "res://scenes/main_menu.tscn", "res://scenes/level_select.tscn"]:
		var packed: PackedScene = load(path)
		_check(packed != null, "scene loads: " + path)
		if packed == null:
			continue
		var instance := packed.instantiate()
		_check(instance != null, "scene instantiates: " + path)
		if instance != null:
			instance.free()


func _is_traversable(plan: Dictionary) -> bool:
	var tiles: Dictionary = plan["tiles"]
	var bounds: Rect2i = plan["bounds"]
	var width := bounds.size.x
	var ground := {}
	for x in width:
		var top := -1
		for y in bounds.size.y:
			if _is_solid(tiles, Vector2i(x, y)):
				top = y
				break
		ground[x] = top
	var moving_gaps := {}
	for platform in plan["platforms"]:
		if platform.get("moving", false):
			var start_x := int(platform["pos"].x) / 16
			var span := 0
			for wp in platform["waypoints"]:
				span = maxi(span, int(wp.x) / 16)
			for gx in range(start_x, start_x + span + 1):
				moving_gaps[gx] = true
	var x := 0
	while x < width:
		if ground[x] < 0:
			var gap_start := x
			while x < width and ground[x] < 0:
				x += 1
			var gap_len := x - gap_start
			var bridged := false
			for gx in range(gap_start, x):
				if moving_gaps.has(gx):
					bridged = true
			if not bridged and gap_len > LevelGenerator.MAX_GAP:
				printerr("  gap too wide at x=%d len=%d" % [gap_start, gap_len])
				return false
			if gap_start == 0 or x >= width:
				return false
			var left_top: int = ground[gap_start - 1]
			var right_top: int = ground[x]
			if absi(left_top - right_top) > LevelGenerator.MAX_JUMP:
				printerr("  gap height mismatch at x=%d: %d -> %d" % [gap_start, left_top, right_top])
				return false
		else:
			x += 1
	var previous := -1
	for cx in width:
		if ground[cx] < 0:
			continue
		if previous >= 0 and absi(ground[cx] - previous) > LevelGenerator.MAX_JUMP:
			printerr("  step too high at x=%d: %d -> %d" % [cx, previous, ground[cx]])
			return false
		previous = ground[cx]
	return true


func _is_solid(tiles: Dictionary, cell: Vector2i) -> bool:
	if not tiles.has(cell):
		return false
	var atlas: Vector2i = tiles[cell]
	return atlas.x >= 0 and atlas.y >= 0 and atlas.y <= 2 and atlas.x <= 11


func _spawn_is_safe(plan: Dictionary) -> bool:
	var spawn: Vector2 = plan["spawn"]
	var cell := Vector2i(int(spawn.x) / 16, int(spawn.y) / 16)
	var tiles: Dictionary = plan["tiles"]
	if _is_solid(tiles, cell - Vector2i(0, 1)) or _is_solid(tiles, cell - Vector2i(0, 2)):
		return false
	return _is_solid(tiles, cell) or _is_solid(tiles, cell + Vector2i(0, 1)) or _is_solid(tiles, cell + Vector2i(0, 2))


func _goal_is_safe(plan: Dictionary) -> bool:
	var goal: Vector2 = plan["goal"]
	var cell := Vector2i(int(goal.x) / 16, int(goal.y) / 16)
	var tiles: Dictionary = plan["tiles"]
	for dy in range(0, 3):
		if _is_solid(tiles, cell + Vector2i(0, dy)):
			return true
	return false
