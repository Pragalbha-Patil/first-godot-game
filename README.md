# First Godot Game

A pixel-art platformer expanded for Godot 4.8 with five levels, deterministic procedural maps, player abilities, power-ups, progression, and a Slime King boss.

## Play

Open the project in Godot 4.8 and press **F6**, or run:

```powershell
& "C:\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64.exe" --path .
```

## Controls

- **Move:** Arrow keys or `A` / `D`
- **Jump / double jump:** `Space`
- **Dash:** `Shift` or `X`
- **Pause:** `Esc` or `P`

## Features

- Five levels: one handcrafted, three seeded procedural levels, and one boss arena
- Coyote time, jump buffering, double jump, air dash, health, and temporary invincibility
- Green and purple slime variants plus the Slime King
- Coins, healing fruit, moving platforms, portals, and saved progression
- Responsive menus, compact HUD, pause/settings screens, and Web/Windows export presets

## Tests

```powershell
& "C:\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd
```
