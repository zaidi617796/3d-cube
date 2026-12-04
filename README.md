# Cube 3D — Twist Puzzle

Godot 4.3 Android game — a 3D twisty cube with three difficulties:

- **Asaan (Easy)** — 2×2 cube
- **Darmiyana (Medium)** — 3×3 cube
- **Mushkil (Hard)** — 4×4 cube

One engine, parameterized by size N. Package: `com.zgofficial.cube3d`.

## How it plays

- Drag **on a sticker** to turn that layer; drag **on empty space**
  to orbit the whole cube. Two on-screen view buttons rotate the
  view 45° as a fallback.
- **Milao (Scramble)** applies random quarter turns from the solved
  state, so every scramble is guaranteed solvable.
- **Undo** steps back through your own moves. **Hint** names the
  next move that walks back toward solved (and flashes the layer).
  **Auto Hal (Auto Solve)** plays the full reverse history.
- Moves counter + timer; best result per difficulty is saved.
- Roman Urdu UI by default, English toggle on the home screen.
  All sound is synthesized in code — no audio files.

## Layout

- `scripts/cube_logic.gd` — pure cube state/permutation logic (no scene deps)
- `scripts/cube_view.gd` — 3D cubies, pivot layer-turn animation
- `scripts/game_screen.gd` — HUD, drag controls, move queue
- `scripts/home_screen.gd` — difficulty select, bests, toggles
- `scripts/main.gd` — stage (lights, camera rig) + navigation
- `scripts/save_data.gd` — autoload `Save` (ConfigFile persistence)
- `tests/check_cube.gd` — headless logic checks for sizes 2/3/4
- `tests/smoke_scene.gd` — headless scene smoke incl. the win path

## Verify

```sh
godot --headless --path . --import
godot --headless --path . -s res://tests/check_cube.gd
godot --headless --path . -s res://tests/smoke_scene.gd
```
