# Implementation Notes — Godot 4.8 Upgrade & Expansion

Living reference document maintained while the upgrade/expansion work is in progress.
Last updated: see git history of this file.

## 1. Goals (agreed scope)

| Area | Decision |
| --- | --- |
| Engine | Move fully to Godot 4.8 (`config/features = ("4.8", "Mobile")`), keep 4.8 `.import` metadata and `.uid` files |
| Bugs | Fix all known runtime bugs (see §3) |
| Gameplay | Player abilities (coyote time, jump buffer, variable jump, double jump, dash), health/hearts, power-ups |
| Enemies | Green slime (patrol), purple slime (fast jumper), Slime King boss with shockwaves |
| Progression | 5 levels (1 handcrafted + 3 procedural + 1 boss), save file with unlocks, best coins/times |
| Procedural maps | Seeded, deterministic, solvability-checked generator |
| UI | Main menu, level select, HUD, pause menu, settings (volumes, fullscreen, screen shake), game over / level complete screens |
| Polish | Particles, screen shake, hit flash, camera limits, SFX for every action |
| Technical | `TileMap` → `TileMapLayer`, shared `TileSet` resource, headless test suite, export presets for Web + Windows |
| Delivery | Commit everything to git |

## 2. Architecture

### Autoloads
- `Music` (`scenes/music.tscn`) — background music on the `Music` bus (kept from original).
- `Game` (`scripts/game_state.gd`) — save data (`user://savegame.json`), settings (`user://settings.cfg`), audio bus volumes, progression, current level selection.

### Scenes
| Scene | Script | Purpose |
| --- | --- | --- |
| `scenes/main_menu.tscn` | `scripts/main_menu.gd` | Title, Play/Continue, Level Select, Settings, Quit |
| `scenes/game.tscn` | `scripts/game_manager.gd` | Gameplay shell: builds level, owns HUD/pause/overlays, game flow |
| `scenes/hud.tscn` | `scripts/hud.gd` | Hearts, coins, timer, level name, dash meter, boss bar, power-up timer |
| `scenes/pause_menu.tscn` | `scripts/pause_menu.gd` | Resume / Restart / Settings / Main Menu |
| `scenes/settings_menu.tscn` | `scripts/settings_menu.gd` | Master/Music/SFX sliders, fullscreen, screen shake |
| `scenes/player.tscn` | `scripts/player.gd` | Player controller, abilities, health, camera + shake |
| `scenes/slime.tscn` | `scripts/slime.gd` | Slime enemy, variants `green` / `purple` |
| `scenes/boss.tscn` | `scripts/boss.gd` | Slime King boss |
| `scenes/shockwave.tscn` | `scripts/shockwave.gd` | Boss ground shockwave hazard |
| `scenes/coin.tscn` | `scripts/coin.gd` | Collectible coin |
| `scenes/powerup.tscn` | `scripts/powerup.gd` | Apple (heal) / Golden fruit (invincibility) |
| `scenes/goal.tscn` | `scripts/goal.gd` | Level exit portal |
| `scenes/platform.tscn` | — | Static one-way platform (kept) |
| `scenes/moving_platform.tscn` | `scripts/moving_platform.gd` | Script-driven moving platform for procedural levels |
| `scenes/killzone.tscn` | `scripts/killzone.gd` | Pit / hazard area |
| `scenes/music.tscn` | — | Music player (kept) |

### Level pipeline
- `scripts/level_data.gd` — level catalogue (`LEVELS`), original handcrafted level 1 tile data + entity positions, tile atlas constants.
- `scripts/level_generator.gd` — deterministic seeded generator producing a `LevelPlan` dictionary (tiles, coins, enemies, power-ups, platforms, spawn, goal, bounds).
- `scripts/level_builder.gd` — turns a `LevelPlan` into nodes: `TileMapLayer` (Background + Mid), coins, enemies, platforms, goal, killzone, player spawn, camera limits.
- `resources/world_tileset.tres` — shared `TileSet` extracted from the original `game.tscn`.

### Collision layers
| Layer | Bit | Used by |
| --- | --- | --- |
| 1 World | 1 | Tiles, platforms |
| 2 Player | 2 | Player body |
| 3 Enemies | 4 | Slime / boss bodies |

### Level catalogue
| # | Name | Type | Theme |
| --- | --- | --- | --- |
| 1 | Green Hills | Handcrafted (original map) | grass |
| 2 | Stone Ruins | Procedural | stone |
| 3 | Frost Caverns | Procedural | ice |
| 4 | Ember Peaks | Procedural | ember |
| 5 | Slime King's Lair | Boss arena | lair |

## 3. Bugs fixed

1. `killzone.gd` referenced a non-existent `$CollisionShape2D` (6 runtime errors on load).
2. `slime.gd` used `tree_exiting` for death → fired on scene unload/reload; replaced with explicit `stomp()` / `kill()` API.
3. `game.tscn` connected `GameManager.ready` to missing `_on_ready`.
4. `TOTAL_COINS = 30` while level 1 contains 31 coins → coin total now derived from the level.
5. `player.gd` set window title and mouse mode every physics frame → moved to once-per-second title update / startup.
6. `Engine.time_scale` left at 0.3/0.5 after win/death → always reset to 1.0 on state changes.
7. `coin.gd` used `%GameManager` without null check → null-safe signal/call.
8. Removed stray tracked temp scene `scenes/kil8FFA.tmp`.
9. Slime movement rewritten with `CharacterBody2D` + gravity + guarded wall/ledge probes; invalid airborne enemy spawns removed.
10. `Music` autoload was `queue_free()`d on win → music now persists across scenes.
11. UI stretch changed from `ignore` to `canvas_items` + `keep`; menus now use bounded panels and responsive anchors.
12. HUD anchor offsets were corrected, game-over overlays moved to a high `CanvasLayer`, and the camera was widened for better level readability.
13. Flat tiled backgrounds were replaced with theme-aware gradients while retaining subdued tile detail.

## 4. Upgrade notes

- `project.godot`: `config/features=PackedStringArray("4.8", "Mobile")`, main scene → `res://scenes/main_menu.tscn`, new input actions `dash`, `pause`, autoload `Game`.
- `.import` files regenerated by Godot 4.8 are kept; `.uid` files are kept and committed.
- `export_presets.cfg`: Web preset path fixed (`build/web/index.html`), Windows Desktop preset added (`build/windows/PSPFirstGodotGame.exe`). Export templates are not installed on this machine, so presets are configured but binaries are not produced here.

## 5. Verification

- `tests/run_tests.gd` — headless test runner (`godot --headless --path . --script res://tests/run_tests.gd`).
- Headless smoke run of every scene (`--headless --path . --quit-after N`).
- Manual checklist for things headless cannot cover (audio, feel).

## 6. Progress log

- [x] Codebase review, bug list, expansion plan, clarifying questions
- [x] Reference document created
- [x] Extract original level data + TileSet resource
- [x] Engine config upgrade (4.8, input map, autoloads, main scene)
- [x] Core scripts: GameState, player, enemies, boss, pickups, goal, killzone
- [x] Level pipeline: data, generator, builder
- [x] Game flow: game manager, HUD, pause, settings, main menu, overlays
- [x] Responsive visual/UX overhaul after playtest feedback
- [x] Export presets + README
- [x] Tests + headless verification (105 checks passing)
- [x] Commit
