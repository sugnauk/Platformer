extends Node
## Tracks every active light source (lanterns). Light platforms ask this
## whether a rectangle is currently lit.

var sources: Array = []

func register(s: Node) -> void:
	if not sources.has(s):
		sources.append(s)

func unregister(s: Node) -> void:
	sources.erase(s)

## True if any light source reaches the axis-aligned rect (center, half-size).
func is_lit(center: Vector2, half: Vector2) -> bool:
	for s in sources:
		var p: Vector2 = s.global_position
		var cp := Vector2(
			clampf(p.x, center.x - half.x, center.x + half.x),
			clampf(p.y, center.y - half.y, center.y + half.y))
		if p.distance_to(cp) <= s.light_radius():
			return true
	return false
