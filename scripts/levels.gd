class_name Levels
## Level data. Rects are [x, y, w, h] with (x, y) the top-left corner, in px.
## y grows downward. Player is 12x22; max jump is ~70px high, ~130px far.

const LEVELS := [
	{
		"name": "Test Room: Leapfrog",
		"spawn": Vector2(60, 388),
		"kill_y": 700.0,
		"always": [[-200, 400, 460, 60], [1250, 230, 220, 40]],
		"lit": [
			[320, 380, 80, 16],   # A: reached by carrying the lantern
			[460, 340, 80, 16],   # B
			[600, 300, 80, 16],   # C
			[870, 260, 80, 16],   # D: gap too wide to jump; throw + swap
		],
		"moving": [
			# [x, y, w, h, dx, dy]
			[1040, 300, 80, 16, 0, -90],
		],
		"spikes": [],
		"goal": [1390, 182, 28, 48],
	},
]

const USER_DIR := "user://levels"
const PROJECT_DIR := "res://levels"

## Make a level dict (possibly from JSON) safe to build: spawn -> Vector2, keys present.
static func normalize(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	var sp = out.get("spawn", Vector2(60, 388))
	if sp is Array:
		sp = Vector2(sp[0], sp[1])
	out["spawn"] = sp
	out["name"] = out.get("name", "Custom")
	out["kill_y"] = float(out.get("kill_y", 700.0))
	for k in ["always", "lit", "moving", "spikes"]:
		out[k] = out.get(k, [])
	return out

static func has_goal(d: Dictionary) -> bool:
	var g = d.get("goal", [])
	return g is Array and g.size() == 4 and g[2] > 0 and g[3] > 0

static func load_file(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return normalize(parsed)
	return {}

static func save_file(path: String, d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out := d.duplicate(true)
	var sp: Vector2 = out["spawn"] if out["spawn"] is Vector2 else Vector2(out["spawn"][0], out["spawn"][1])
	out["spawn"] = [sp.x, sp.y]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(out, "\t"))
	return true

## Built-in levels followed by any valid JSON levels in res://levels and user://levels.
static func all() -> Array:
	var list: Array = []
	for l in LEVELS:
		list.append(l)
	for dir in [PROJECT_DIR, USER_DIR]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var names := DirAccess.get_files_at(dir)
		names.sort()
		for n in names:
			if n.ends_with(".json"):
				var d := load_file(dir + "/" + n)
				if not d.is_empty() and has_goal(d):
					list.append(d)
	return list
