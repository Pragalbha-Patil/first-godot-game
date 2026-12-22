# First Knight

A top-down gothic survivor roguelite in development with automatic weapons, aimed abilities, escalating ten-minute runs, build choices, and unlock-based progression. The previous platformer remains available through **Legacy Levels** while the new vertical slice is built.

## Play

Open the project in Godot 4.8 and press **F6**, or run:

```powershell
& "C:\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64.exe" --path .
```

## Controls

- **Move:** Arrow keys or `WASD`
- **Knight's Charge:** Left mouse, `Space`, or controller face button
- **Dash:** `Shift` or `X`
- **Pause:** `Esc` or `P`

## Features

- Top-down scrolling arena with continuously escalating enemy pressure
- Automatic attacks plus the aimed Knight's Charge ability
- Experience shards, level-ups, and run-defining upgrade choices
- Responsive menus, compact HUD, pause/settings screens, and Web/Windows export presets
- Legacy five-level platformer retained during the roguelite conversion

## Tests

```powershell
& "C:\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd
```
