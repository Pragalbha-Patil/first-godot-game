extends Node
## Autoload "Game": persistent progress, settings and audio configuration.

signal settings_changed

const SAVE_PATH := "user://savegame.json"
const SETTINGS_PATH := "user://settings.cfg"
const SAVE_VERSION := 1

var unlocked_level := 1
var best_coins := {}
var best_times := {}
var completed := false
var total_coins_collected := 0

var master_volume := 1.0
var music_volume := 0.55
var sfx_volume := 0.9
var fullscreen := false
var screen_shake := true

var selected_level := 1
var last_result := {}
var persist := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	load_progress()
	apply_audio()
	apply_display()


func load_progress() -> void:
	unlocked_level = 1
	best_coins = {}
	best_times = {}
	completed = false
	total_coins_collected = 0
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	unlocked_level = clampi(int(parsed.get("unlocked_level", 1)), 1, LevelData.LEVEL_COUNT)
	completed = bool(parsed.get("completed", false))
	total_coins_collected = int(parsed.get("total_coins_collected", 0))
	for key in parsed.get("best_coins", {}):
		best_coins[int(key)] = int(parsed["best_coins"][key])
	for key in parsed.get("best_times", {}):
		best_times[int(key)] = float(parsed["best_times"][key])


func save_progress() -> void:
	if not persist:
		return
	var data := {
		"version": SAVE_VERSION,
		"unlocked_level": unlocked_level,
		"completed": completed,
		"total_coins_collected": total_coins_collected,
		"best_coins": _stringify_keys(best_coins),
		"best_times": _stringify_keys(best_times),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not write save file: %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(data, "\t"))


func _stringify_keys(source: Dictionary) -> Dictionary:
	var out := {}
	for key in source:
		out[str(key)] = source[key]
	return out


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	screen_shake = bool(cfg.get_value("video", "screen_shake", screen_shake))


func save_settings() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "screen_shake", screen_shake)
	cfg.save(SETTINGS_PATH)


func apply_audio() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func update_settings(new_master: float, new_music: float, new_sfx: float, new_fullscreen: bool, new_shake: bool) -> void:
	master_volume = clampf(new_master, 0.0, 1.0)
	music_volume = clampf(new_music, 0.0, 1.0)
	sfx_volume = clampf(new_sfx, 0.0, 1.0)
	fullscreen = new_fullscreen
	screen_shake = new_shake
	apply_audio()
	apply_display()
	save_settings()
	settings_changed.emit()


func is_unlocked(level_id: int) -> bool:
	return level_id <= unlocked_level


func record_level_result(level_id: int, coins: int, time_seconds: float, won: bool) -> void:
	last_result = {"level": level_id, "coins": coins, "time": time_seconds, "won": won}
	if not won:
		return
	total_coins_collected += coins
	best_coins[level_id] = maxi(int(best_coins.get(level_id, 0)), coins)
	if not best_times.has(level_id) or time_seconds < float(best_times[level_id]):
		best_times[level_id] = time_seconds
	if level_id >= unlocked_level and level_id < LevelData.LEVEL_COUNT:
		unlocked_level = level_id + 1
	if level_id >= LevelData.LEVEL_COUNT:
		completed = true
	save_progress()


func reset_progress() -> void:
	unlocked_level = 1
	best_coins = {}
	best_times = {}
	completed = false
	total_coins_collected = 0
	save_progress()
