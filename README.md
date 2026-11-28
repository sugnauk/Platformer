# Lumen

A Godot 4.3 platformer where **the world only exists where your lantern's light reaches**.
Platforms are solid inside the light and fade out of existence outside it.

![preview](docs/preview.png)

## Play in the browser
The web build lives in `docs/play`. Enable GitHub Pages (Settings > Pages > Deploy from a branch >
this branch, folder `/docs`) and play at `https://sugnauk.github.io/Platformer/play/`.
Re-export with `godot --headless --path . --export-release Web docs/play/index.html`.

## Controls
| Action | Input |
|---|---|
| Move / jump | A D / arrows, Space or W |
| Throw lantern | Left mouse (aim preview shown) |
| Recall lantern | Q or right mouse |
| Swap places with lantern | E (keeps your momentum) |
| Flare | Hold F, release for a wide pulse (2s cooldown) |
| Restart | R |

## The mechanic
- The lantern's light **dims the farther it is from you** (tether), so you can't throw it across a level and walk.
- Light is in one place at a time. To cross a wide gap you chain **throw, jump, swap** before the platform under you goes dark (0.15s grace).
- Moving platforms patrol; light has to follow them.

## Level editor
Press **F2** in the game to edit the current level (or open `scenes/editor.tscn`).

![editor](docs/editor.png)

| Action | Input |
|---|---|
| Tools | 1 select, 2 lit, 3 solid, 4 moving, 5 spikes, 6 goal, 7 spawn |
| Create | pick a tool, drag a rectangle (a click gives a default size) |
| Move / resize | select tool: drag item, drag the corner square to resize |
| Moving platform path | drag the white dot on a selected moving platform |
| Delete / duplicate / undo | Del or right-click / Ctrl+D / Ctrl+Z |
| Snap to 16px grid | G |
| Pan / zoom | middle-drag or arrows / mouse wheel |
| Save | Ctrl+S writes `user://levels/custom.json` |
| Export into the project | Ctrl+E writes `res://levels/custom.json` (commit it) |
| Playtest | P, then Esc returns to the editor |

Levels are JSON (same fields as `scripts/levels.gd`). The game appends every valid `*.json` level with a goal from `res://levels` and `user://levels` after the built-in ones.
Remember: the lantern's reach is ~150px, a jump is ~70px high and ~130px far, so gaps wider than that need a throw + swap.

## Rendering
Gameplay is plain 2D physics. Every object has a 3D mirror (boxes, a real `OmniLight3D`) rendered
into a 480x270 `SubViewport`, upscaled with nearest filtering, then posterized and outlined
(`scripts/pixel_post.gdshader`). Swap the box meshes for authored models later.

## Layout
- `scripts/` game code (`game.gd` autoload = input + pixel view, `lantern.gd`, `light_platform.gd`, `player.gd`, `levels.gd` level data, `main.gd`)
- `tests/smoke_test.gd` and `tests/editor_test.gd` headless tests:
  `godot --headless --path . --script tests/<name>.gd` (the "Identifier not found: Game" compile warnings printed in this mode are harmless)

Open the folder in Godot 4.3+ and press F5.
