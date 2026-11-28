# Lumen

A Godot 4.3 platformer where **the world only exists where your lantern's light reaches**.
Platforms are solid inside the light and fade out of existence outside it.

![preview](docs/preview.png)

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

## Rendering
Gameplay is plain 2D physics. Every object has a 3D mirror (boxes, a real `OmniLight3D`) rendered
into a 480x270 `SubViewport`, upscaled with nearest filtering, then posterized and outlined
(`scripts/pixel_post.gdshader`). Swap the box meshes for authored models later.

## Layout
- `scripts/` game code (`game.gd` autoload = input + pixel view, `lantern.gd`, `light_platform.gd`, `player.gd`, `levels.gd` level data, `main.gd`)
- `tests/smoke_test.gd` headless gameplay test:
  `godot --headless --path . --script tests/smoke_test.gd` (the "Identifier not found: Game" compile warnings printed in this mode are harmless)

Open the folder in Godot 4.3+ and press F5.
