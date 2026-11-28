extends SceneTree
## godot --headless --path . --script tests/editor_test.gd

var failures := 0
func check(cond: bool, msg: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + msg)
	if not cond:
		failures += 1

func _initialize() -> void:
	var ed: Node = load("res://scenes/editor.tscn").instantiate()
	root.add_child(ed)
	await process_frame
	check(ed.items.size() == 3, "default level loads (ground, goal, spawn): %d" % ed.items.size())

	# create a lit platform by dragging with the lit tool
	ed.tool = "lit"
	ed.mouse_down(Vector2(301, 383))
	ed.mouse_move(Vector2(400, 399))
	ed.mouse_up(Vector2(400, 399))
	var it: Dictionary = ed.items[ed.sel]
	check(it.kind == "lit" and it.r == Rect2(304, 384, 96, 16), "drag creates snapped lit platform %s" % it.r)
	check(ed.tool == "select", "tool returns to select")

	# move it
	ed.mouse_down(Vector2(350, 392))
	ed.mouse_move(Vector2(350 + 32, 392 - 16))
	ed.mouse_up(Vector2.ZERO)
	check(ed.items[ed.sel].r.position == Vector2(336, 368), "drag moves item %s" % ed.items[ed.sel].r.position)

	# resize via corner handle
	var end: Vector2 = ed.items[ed.sel].r.end
	ed.mouse_down(end)
	ed.mouse_move(end + Vector2(32, 0))
	ed.mouse_up(Vector2.ZERO)
	check(ed.items[ed.sel].r.size.x == 128, "corner drag resizes to %s" % ed.items[ed.sel].r.size)

	# moving platform + path handle
	ed.tool = "moving"
	ed.mouse_down(Vector2(700, 300))
	ed.mouse_up(Vector2(700, 300))
	var mi: Dictionary = ed.items[ed.sel]
	check(mi.kind == "moving" and mi.d == Vector2(0, -80), "moving platform default path")
	var h: Vector2 = mi.r.get_center() + mi.d
	ed.mouse_down(h)
	ed.mouse_move(h + Vector2(64, 0))
	ed.mouse_up(Vector2.ZERO)
	check(ed.items[ed.sel].d == Vector2(64, -80), "path handle edits travel %s" % ed.items[ed.sel].d)

	# undo / delete
	var n: int = ed.items.size()
	ed.delete_selected()
	check(ed.items.size() == n - 1, "delete removes item")
	ed.undo()
	check(ed.items.size() == n, "undo restores item")

	# round trip through JSON file
	var d: Dictionary = ed.to_dict()
	check(Levels.has_goal(d), "to_dict has goal")
	var path := "user://levels/test_roundtrip.json"
	check(Levels.save_file(path, d), "save_file ok")
	var back := Levels.load_file(path)
	check(back["moving"].size() == 1 and back["lit"].size() == 1 and back["spawn"] is Vector2, "JSON round-trips")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	# playtest level builds in the game
	root.get_node("Game").playtest = d
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20:
		await physics_frame
	var plats: Array = main.holder.get_children().filter(func(c): return c is LightPlatform)
	check(plats.size() == 3, "playtest builds 3 platforms (ground, lit, moving): %d" % plats.size())
	check(main.player.is_on_floor(), "player stands at editor spawn")

	print("DONE failures=%d" % failures)
	quit(failures)
