class_name LevelGenerator
extends RefCounted
## Deterministic, seeded procedural level generator.
##
## Produces a plan dictionary (see [LevelData]) that is guaranteed to be
## traversable with the player's base movement (jump height 3 tiles, jump
## distance 4 tiles). Every gap is at most [constant MAX_GAP] tiles wide or
## bridged by a moving platform, and every step is at most [constant MAX_JUMP]
## tiles high.

const TILE := 16
const GROUND_Y := 14
const HEIGHT := 22
const MAX_JUMP := 3
const MAX_GAP := 4
const MOVING_GAP := 6

const THEMES := {
	"grass": {
		"top": 0, "fill": 1, "bg_col": 0,
		"decor": [Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5), Vector2i(1, 4), Vector2i(1, 5),
			Vector2i(1, 6), Vector2i(1, 7), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5),
			Vector2i(8, 3), Vector2i(8, 5), Vector2i(8, 6)],
	},
	"stone": {
		"top": 2, "fill": 3, "bg_col": 3,
		"decor": [Vector2i(3, 7), Vector2i(3, 8), Vector2i(4, 8), Vector2i(8, 3), Vector2i(8, 5), Vector2i(8, 6)],
	},
	"frost": {"top": 7, "fill": 6, "bg_col": 0, "decor": []},
	"ember": {"top": 4, "fill": 5, "bg_col": 1, "decor": []},
	"lair": {"top": 8, "fill": 8, "bg_col": 2, "decor": []},
}


static func hash_cell(x: int, y: int) -> int:
	var h := (x * 374761393 + y * 668265263) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return h ^ (h >> 16)


static func _fill_column(solid: Dictionary, x: int, top_y: int) -> void:
	for y in range(top_y, HEIGHT):
		solid[Vector2i(x, y)] = true


static func generate(info: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(info["seed"])
	var width := int(info["width"])
	var difficulty := int(info["difficulty"])
	var theme: Dictionary = THEMES[str(info["theme"])]
	var solid := {}
	var tiles := {}
	var bg := {}
	var coins: Array[Vector2] = []
	var enemies: Array[Dictionary] = []
	var powerups: Array[Dictionary] = []
	var platforms: Array[Dictionary] = []
	var gaps: Array[Dictionary] = []
	var steps: Array[Dictionary] = []

	var ground_y := GROUND_Y
	for i in 8:
		_fill_column(solid, i, GROUND_Y)
	var x := 8
	var last_gap_end := -10
	var since_powerup := 0
	var golden_placed := false
	var gap_chance := 0.22 + 0.06 * difficulty

	while x < width - 12:
		if rng.randf() < gap_chance and x - last_gap_end > 3:
			var gap_len := rng.randi_range(2, mini(2 + difficulty, MAX_GAP))
			if difficulty >= 2 and rng.randf() < 0.25:
				gap_len = MOVING_GAP
				platforms.append({
					"pos": Vector2(x * TILE + 8, (ground_y - 1) * TILE),
					"moving": true, "duration": 3.2,
					"waypoints": [Vector2(0, 0), Vector2(gap_len * TILE, 0)],
				})
			gaps.append({"x": x, "len": gap_len, "y": ground_y})
			for i in gap_len:
				var arc := 2 + (1 if i > 0 and i < gap_len - 1 else 0)
				coins.append(Vector2((x + i) * TILE + 8, (ground_y - arc) * TILE + 8))
			x += gap_len
			last_gap_end = x
			var land := rng.randi_range(2, 4)
			for i in land:
				_fill_column(solid, x + i, ground_y)
			x += land
			continue

		if rng.randf() < 0.3:
			var delta := rng.randi_range(-1, 1)
			if delta == 0:
				delta = 1
			var new_y := clampi(ground_y + delta, GROUND_Y - 4, GROUND_Y + 1)
			if new_y != ground_y:
				steps.append({"x": x, "from": ground_y, "to": new_y})
				ground_y = new_y

		var run_len := mini(rng.randi_range(3, 7), width - 12 - x)
		if run_len <= 0:
			break
		for i in run_len:
			_fill_column(solid, x + i, ground_y)

		if run_len >= 3 and rng.randf() < 0.6:
			var cx := x + rng.randi_range(1, run_len - 2)
			coins.append(Vector2(cx * TILE + 8, (ground_y - 2) * TILE + 8))
			if run_len >= 5 and rng.randf() < 0.5:
				coins.append(Vector2((cx + 1) * TILE + 8, (ground_y - 2) * TILE + 8))

		if run_len >= 4 and x > 12 and rng.randf() < 0.45 + 0.08 * difficulty:
			var ex := x + rng.randi_range(1, run_len - 2)
			var variant := "green"
			if difficulty >= 2 and rng.randf() < 0.2 + 0.1 * difficulty:
				variant = "purple"
			enemies.append({"pos": Vector2(ex * TILE + 8, ground_y * TILE), "variant": variant})

		if run_len >= 4 and rng.randf() < 0.3 + 0.05 * difficulty:
			var px := x + 1
			platforms.append({"pos": Vector2(px * TILE + 16, (ground_y - 3) * TILE), "moving": false})
			coins.append(Vector2(px * TILE + 8, (ground_y - 4) * TILE + 8))
			coins.append(Vector2((px + 1) * TILE + 8, (ground_y - 4) * TILE + 8))
			if not golden_placed and rng.randf() < 0.5:
				powerups.append({"pos": Vector2((px + 2) * TILE + 8, (ground_y - 4) * TILE + 8), "kind": "golden"})
				golden_placed = true

		since_powerup += run_len
		if since_powerup >= 30 and run_len >= 3:
			powerups.append({"pos": Vector2((x + run_len / 2) * TILE + 8, (ground_y - 2) * TILE + 8), "kind": "apple"})
			since_powerup = 0
		x += run_len

	for i in range(x, width):
		_fill_column(solid, i, GROUND_Y)
	if not golden_placed:
		powerups.append({"pos": Vector2((width - 14) * TILE + 8, (GROUND_Y - 2) * TILE + 8), "kind": "golden"})

	for cell in solid:
		if solid.has(Vector2i(cell.x, cell.y - 1)):
			tiles[cell] = Vector2i(theme["fill"], 1 + (hash_cell(cell.x, cell.y) % 2))
		else:
			tiles[cell] = Vector2i(theme["top"], 0)
			var decor: Array = theme.get("decor", [])
			if not decor.is_empty() and hash_cell(cell.x, cell.y) % 11 == 0:
				var dcell := Vector2i(cell.x, cell.y - 1)
				if not solid.has(dcell) and not tiles.has(dcell):
					tiles[dcell] = decor[hash_cell(cell.x + 7, cell.y) % decor.size()]

	for bx in width:
		for by in HEIGHT:
			bg[Vector2i(bx, by)] = Vector2i(theme["bg_col"], 9 + (by * 7) / HEIGHT)

	var safe_coins: Array[Vector2] = []
	for coin in coins:
		if not solid.has(Vector2i(int(coin.x) / TILE, int(coin.y) / TILE)):
			safe_coins.append(coin)

	return {
		"id": int(info["id"]),
		"name": info["name"],
		"theme": info["theme"],
		"tiles": tiles,
		"background": bg,
		"coins": safe_coins,
		"enemies": enemies,
		"powerups": powerups,
		"platforms": platforms,
		"spawn": Vector2(3 * TILE + 8, GROUND_Y * TILE),
		"goal": Vector2((width - 6) * TILE + 8, GROUND_Y * TILE - 24),
		"goal_locked": false,
		"goal_hidden": false,
		"boss": null,
		"bounds": Rect2i(0, 0, width, HEIGHT),
		"kill_y": (HEIGHT + 1) * TILE,
		"camera_limit_bottom": HEIGHT * TILE,
		"labels": [],
		"gaps": gaps,
		"steps": steps,
		"require_all_coins": false,
	}
