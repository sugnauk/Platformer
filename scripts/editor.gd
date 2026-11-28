extends Node2D
## In-game level editor. Edits the same level format as scripts/levels.gd.
## Items: {kind, r: Rect2 (top-left + size), d: Vector2 (moving platform travel)}.

const GRID := 16.0
const SPAWN_SIZE := Vector2(12, 22)
const TOOLS := ["select", "lit", "always", "moving", "spikes", "goal", "spawn"]
const DEFAULT_SIZE := {
	"lit": Vector2(80, 16), "always": Vector2(80, 16), "moving": Vector2(80, 16),
	"spikes": Vector2(32, 16), "goal": Vector2(32, 48),
}
const COLORS := {
	"lit": Color(0.9, 0.8, 0.45), "always": Color(0.5, 0.6, 0.7),
	"moving": Color(0.5, 0.9, 0.6), "spikes": Color(0.95, 0.25, 0.3),
	"goal": Color(1.0, 0.85, 0.2), "spawn": Color(0.95, 0.55, 0.3),
}
const SAVE_PATH := "user://levels/custom.json"
const EXPORT_PATH := "res://levels/custom.json"

var items: Array = []
var tool := "select"
var sel := -1
var snap_on := true
var kill_y := 700.0
var level_name := "Custom"
var undo_stack: Array = []

var mode := "" # "", "move", "resize", "delta", "create", "pan"
var drag_origin := Vector2.ZERO
var drag_grab := Vector2.ZERO
var create_rect := Rect2()

var cam: Camera2D
var hud: Label
var status := ""

func _ready() -> void:
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 4)
	layer.add_child(hud)
	add_child(layer)
	if Game.editor_data.is_empty():
		var f := Levels.load_file(SAVE_PATH)
		load_dict(f if not f.is_empty() else {"name": "Custom", "spawn": Vector2(60, 388),
			"always": [[-200, 400, 460, 60]], "goal": [600, 352, 32, 48]})
	else:
		load_dict(Game.editor_data)
	cam.position = Vector2(500, 330)
	cam.zoom = Vector2.ONE * 0.8

# ---------- data ----------

func load_dict(raw: Dictionary) -> void:
	var d := Levels.normalize(raw)
	items.clear()
	sel = -1
	level_name = d["name"]
	kill_y = d["kill_y"]
	for k in ["always", "lit", "spikes"]:
		for r in d[k]:
			items.append(_item(k, Rect2(r[0], r[1], r[2], r[3])))
	for r in d["moving"]:
		items.append(_item("moving", Rect2(r[0], r[1], r[2], r[3]), Vector2(r[4], r[5])))
	if Levels.has_goal(d):
		var g: Array = d["goal"]
		items.append(_item("goal", Rect2(g[0], g[1], g[2], g[3])))
	var sp: Vector2 = d["spawn"]
	items.append(_item("spawn", Rect2(sp - SPAWN_SIZE / 2.0, SPAWN_SIZE)))

func to_dict() -> Dictionary:
	var d := {"name": level_name, "kill_y": kill_y, "spawn": Vector2(60, 388),
		"always": [], "lit": [], "moving": [], "spikes": []}
	for it in items:
		var r: Rect2 = it.r
		var a := [r.position.x, r.position.y, r.size.x, r.size.y]
		match it.kind:
			"spawn": d["spawn"] = r.position + SPAWN_SIZE / 2.0
			"goal": d["goal"] = a
			"moving": d["moving"].append(a + [it.d.x, it.d.y])
			_: d[it.kind].append(a)
	return d

func _item(kind: String, r: Rect2, d := Vector2.ZERO) -> Dictionary:
	if kind == "moving" and d == Vector2.ZERO:
		d = Vector2(0, -80)
	return {"kind": kind, "r": r, "d": d}

func _push_undo() -> void:
	undo_stack.append(items.map(func(i): return i.duplicate()))
	if undo_stack.size() > 60:
		undo_stack.pop_front()

func undo() -> void:
	if undo_stack.is_empty():
		return
	items = undo_stack.pop_back()
	sel = -1
	status = "Undo"

func add_item(kind: String, r: Rect2) -> int:
	_push_undo()
	if kind == "goal" or kind == "spawn":
		for i in range(items.size() - 1, -1, -1):
			if items[i].kind == kind:
				items.remove_at(i)
	items.append(_item(kind, r))
	sel = items.size() - 1
	return sel

func delete_selected() -> void:
	if sel >= 0 and items[sel].kind != "spawn":
		_push_undo()
		items.remove_at(sel)
		sel = -1

# ---------- geometry helpers ----------

func _snap(v: Vector2) -> Vector2:
	return (v / GRID).round() * GRID if snap_on else v.round()

func _handle_size() -> float:
	return 10.0 / cam.zoom.x

func _hit(p: Vector2) -> int:
	for i in range(items.size() - 1, -1, -1):
		if items[i].r.grow(2).has_point(p):
			return i
	return -1

func _resize_handle(it: Dictionary) -> Rect2:
	var hs := _handle_size()
	return Rect2(it.r.end - Vector2(hs, hs) / 2.0, Vector2(hs, hs))

func _delta_handle(it: Dictionary) -> Rect2:
	var hs := _handle_size()
	return Rect2(it.r.get_center() + it.d - Vector2(hs, hs) / 2.0, Vector2(hs, hs))

# ---------- mouse (public so tests can drive it) ----------

func mouse_down(p: Vector2) -> void:
	if tool == "select":
		if sel >= 0:
			var it: Dictionary = items[sel]
			if it.kind != "spawn" and _resize_handle(it).grow(3).has_point(p):
				_push_undo()
				mode = "resize"
				return
			if it.kind == "moving" and _delta_handle(it).grow(3).has_point(p):
				_push_undo()
				mode = "delta"
				return
		sel = _hit(p)
		if sel >= 0:
			_push_undo()
			mode = "move"
			drag_grab = p - items[sel].r.position
	else:
		mode = "create"
		drag_origin = _snap(p)
		create_rect = Rect2(drag_origin, Vector2.ZERO)

func mouse_move(p: Vector2) -> void:
	match mode:
		"move":
			var it: Dictionary = items[sel]
			var pos := p - drag_grab
			if it.kind == "spawn":
				pos = _snap(pos + Vector2(0, SPAWN_SIZE.y)) - Vector2(0, SPAWN_SIZE.y)
			else:
				pos = _snap(pos)
			it.r.position = pos
		"resize":
			var it: Dictionary = items[sel]
			var e := _snap(p)
			it.r.size = Vector2(maxf(GRID, e.x - it.r.position.x), maxf(GRID, e.y - it.r.position.y))
		"delta":
			var it: Dictionary = items[sel]
			it.d = _snap(p) - _snap(it.r.get_center())
		"create":
			var e := _snap(p)
			create_rect = Rect2(drag_origin, Vector2.ZERO).expand(e)

func mouse_up(_p: Vector2) -> void:
	if mode == "create":
		var r := create_rect
		var size: Vector2 = DEFAULT_SIZE.get(tool, SPAWN_SIZE)
		if tool == "spawn":
			var pos := _snap(Vector2(drag_origin.x, drag_origin.y + SPAWN_SIZE.y)) - Vector2(SPAWN_SIZE.x / 2.0, SPAWN_SIZE.y)
			add_item("spawn", Rect2(pos, SPAWN_SIZE))
		else:
			if r.size.x < GRID or r.size.y < GRID:
				r = Rect2(drag_origin, size)
			add_item(tool, r)
		tool = "select"
	mode = ""

func delete_at(p: Vector2) -> void:
	var i := _hit(p)
	if i >= 0 and items[i].kind != "spawn":
		sel = i
		delete_selected()

# ---------- input ----------

func _unhandled_input(event: InputEvent) -> void:
	var m := get_global_mouse_position()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_down(m)
			else:
				mouse_up(m)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			delete_at(m)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			mode = "pan" if event.pressed else ""
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.zoom = (cam.zoom * 1.1).clampf(0.25, 3.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.zoom = (cam.zoom / 1.1).clampf(0.25, 3.0)
	elif event is InputEventMouseMotion:
		if mode == "pan":
			cam.position -= event.relative / cam.zoom.x
		else:
			mouse_move(m)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event)

func _key(event: InputEventKey) -> void:
	var ctrl := event.ctrl_pressed or event.meta_pressed
	if ctrl:
		match event.keycode:
			KEY_S: save()
			KEY_Z: undo()
			KEY_E: save(EXPORT_PATH)
			KEY_D: duplicate_selected()
		return
	if event.keycode >= KEY_1 and event.keycode < KEY_1 + TOOLS.size():
		tool = TOOLS[event.keycode - KEY_1]
		return
	match event.keycode:
		KEY_DELETE, KEY_BACKSPACE: delete_selected()
		KEY_G: snap_on = not snap_on
		KEY_P: playtest()
		KEY_ESCAPE: get_tree().change_scene_to_file("res://scenes/main.tscn")

func _process(dt: float) -> void:
	var pan := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	cam.position += pan * 500.0 * dt / cam.zoom.x
	queue_redraw()
	hud.text = ("Editor — tool: %s   snap: %s (G)   items: %d   %s\n" % [tool, "on" if snap_on else "off", items.size(), status]) \
		+ "1 select  2 lit  3 solid  4 moving  5 spikes  6 goal  7 spawn   RMB/Del delete   Ctrl+D duplicate\n" \
		+ "Drag corner to resize; drag ● on moving platform to set its path   MMB/arrows pan  wheel zoom\n" \
		+ "Ctrl+S save   Ctrl+E export to res://levels   Ctrl+Z undo   P playtest   Esc quit"

func duplicate_selected() -> void:
	if sel >= 0 and items[sel].kind not in ["spawn", "goal"]:
		_push_undo()
		var c: Dictionary = items[sel].duplicate()
		c.r.position += Vector2(GRID, GRID)
		items.append(c)
		sel = items.size() - 1

# ---------- save / playtest ----------

func save(path := SAVE_PATH) -> bool:
	var d := to_dict()
	var ok := Levels.save_file(path, d)
	status = ("Saved " if ok else "FAILED to save ") + path
	if ok and not Levels.has_goal(d):
		status += "  (no goal yet: it won't appear in game)"
	return ok

func playtest() -> void:
	var d := to_dict()
	if not Levels.has_goal(d):
		status = "Place a goal (6) before playtesting"
		return
	Game.editor_data = d
	Game.playtest = d
	get_tree().change_scene_to_file("res://scenes/main.tscn")

# ---------- drawing ----------

func _draw() -> void:
	var vs := get_viewport_rect().size / cam.zoom
	var c := cam.get_screen_center_position()
	var area := Rect2(c - vs / 2.0, vs)
	draw_rect(area, Color(0.05, 0.05, 0.1))
	var step := GRID if cam.zoom.x >= 0.5 else GRID * 4.0
	var x := floorf(area.position.x / step) * step
	while x < area.end.x:
		var major := int(roundf(x / GRID)) % 4 == 0
		draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(1, 1, 1, 0.09 if major else 0.04), 1.0 / cam.zoom.x)
		x += step
	var y := floorf(area.position.y / step) * step
	while y < area.end.y:
		var major := int(roundf(y / GRID)) % 4 == 0
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(1, 1, 1, 0.09 if major else 0.04), 1.0 / cam.zoom.x)
		y += step
	draw_line(Vector2(area.position.x, kill_y), Vector2(area.end.x, kill_y), Color(1, 0.2, 0.2, 0.5), 2.0 / cam.zoom.x)
	var font := ThemeDB.fallback_font
	var w := 1.5 / cam.zoom.x
	for i in items.size():
		var it: Dictionary = items[i]
		var col: Color = COLORS[it.kind]
		var r: Rect2 = it.r
		if it.kind == "moving":
			var end := Rect2(r.position + it.d, r.size)
			draw_rect(end, Color(col, 0.18))
			draw_rect(end, Color(col, 0.5), false, w)
			draw_line(r.get_center(), r.get_center() + it.d, Color(col, 0.6), w)
		draw_rect(r, Color(col, 0.55))
		draw_rect(r, col, false, w)
		var tag: String = {"lit": "", "always": "", "moving": "~", "spikes": "^^^", "goal": "GOAL", "spawn": "S"}[it.kind]
		if tag != "":
			draw_string(font, r.position + Vector2(2, minf(r.size.y - 2, 12)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, 0.8))
		if i == sel:
			draw_rect(r.grow(2), Color.WHITE, false, w)
			if it.kind != "spawn":
				draw_rect(_resize_handle(it), Color.WHITE)
			if it.kind == "moving":
				draw_circle(r.get_center() + it.d, _handle_size() / 2.0, Color.WHITE)
	if mode == "create":
		draw_rect(create_rect, Color(COLORS.get(tool, Color.WHITE), 0.4))
