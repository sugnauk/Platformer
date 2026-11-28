extends SceneTree
## Headless gameplay check: godot --headless --path . --script tests/smoke_test.gd

var failures := 0

func check(cond: bool, msg: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + msg)
	if not cond:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(40)
	var player: Player = main.player
	var lantern: Lantern = main.lantern
	check(player.is_on_floor(), "player lands on the start ground")

	var plats := {}
	for c in main.holder.get_children():
		if c is LightPlatform:
			plats[c.origin] = c
	var a: LightPlatform = plats[Vector2(360, 388)]
	var d: LightPlatform = plats[Vector2(910, 268)]
	player.global_position = Vector2(240, 388)
	await frames(10)
	check(a.solid, "platform A is lit by the carried lantern")
	check(not d.solid, "platform D is dark while lantern is far")

	# Stand on C, throw lantern at D, expect D to become solid.
	player.global_position = Vector2(640, 280)
	player.velocity = Vector2.ZERO
	await frames(30)
	check(player.is_on_floor(), "player stands on platform C")
	lantern.throw_to(Vector2(910, 205))
	await frames(60)
	check(lantern.state == Lantern.State.PLACED, "lantern sticks to D (state=%d)" % lantern.state)
	check(d.solid, "platform D becomes solid when the lantern lights it")

	# Swap teleports the player to the lantern.
	lantern.swap()
	await frames(2)
	check(player.global_position.distance_to(Vector2(910, 250)) < 40.0, "swap moves player next to D (%s)" % player.global_position)
	await frames(30)
	check(player.is_on_floor(), "player stands on D after swap")

	# Jump height sanity (~70px).
	var y0 := player.global_position.y
	player.velocity.y = Player.JUMP_V
	var top := y0
	for i in 60:
		await physics_frame
		top = minf(top, player.global_position.y)
	check(y0 - top > 55.0 and y0 - top < 90.0, "jump height %.0fpx in expected range" % (y0 - top))

	# Falling past kill plane respawns.
	player.global_position = Vector2(700, 800)
	await frames(3)
	check(player.global_position.distance_to(main.spawn) < 60.0, "kill plane respawns the player")

	print("DONE failures=%d" % failures)
	quit(failures)
