extends Node2D
## Builds the current level from Levels data and runs the play loop.

var level_index := 0
var levels: Array = []
var holder: Node2D
var player: Player
var lantern: Lantern
var spawn := Vector2.ZERO
var kill_y := 700.0
var deaths := 0
var time := 0.0
var finished := false
var hud: Label

func _ready() -> void:
	var layer := CanvasLayer.new()
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	layer.add_child(hud)
	add_child(layer)
	levels = [Levels.normalize(Game.playtest)] if not Game.playtest.is_empty() else Levels.all()
	load_level(0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var in_test := not Game.playtest.is_empty()
		if event.keycode == KEY_F2 or (in_test and event.keycode == KEY_ESCAPE):
			if not in_test:
				Game.editor_data = levels[level_index].duplicate(true)
			Game.playtest = {}
			get_tree().change_scene_to_file("res://scenes/editor.tscn")

func load_level(i: int) -> void:
	level_index = i % levels.size()
	finished = false
	time = 0.0
	if holder:
		holder.queue_free()
		await holder.tree_exited
	holder = Node2D.new()
	add_child(holder)
	var d: Dictionary = levels[level_index]
	spawn = d["spawn"]
	kill_y = d["kill_y"]
	for r in d["always"]:
		_platform(r, LightPlatform.Mode.ALWAYS)
	for r in d["lit"]:
		_platform(r, LightPlatform.Mode.LIT)
	for r in d["moving"]:
		_platform(r, LightPlatform.Mode.LIT, Vector2(r[4], r[5]))
	for r in d["spikes"]:
		_spikes(r)
	_goal(d["goal"])
	player = Player.new()
	holder.add_child(player)
	lantern = Lantern.new()
	lantern.player = player
	lantern.kill_y = kill_y
	player.lantern = lantern
	holder.add_child(lantern)
	respawn()

func _platform(r: Array, mode: LightPlatform.Mode, delta := Vector2.ZERO) -> void:
	var p := LightPlatform.new()
	p.setup(Vector2(r[0], r[1]), Vector2(r[2], r[3]), mode, delta)
	holder.add_child(p)

func _area(r: Array, color: Color, depth: float, on_enter: Callable) -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	a.position = Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(r[2], r[3])
	cs.shape = rs
	a.add_child(cs)
	a.body_entered.connect(func(_b): on_enter.call())
	holder.add_child(a)
	var m := Game.box(Vector3(r[2], r[3], depth), color)
	Game.place(m, a.position)
	Game.bind(a, m)

func _spikes(r: Array) -> void:
	_area(r, Color(0.9, 0.2, 0.25), 12.0, respawn)

func _goal(r: Array) -> void:
	_area(r, Color(1.0, 0.85, 0.3), 8.0, _on_goal)

func _on_goal() -> void:
	if finished:
		return
	finished = true
	await get_tree().create_timer(1.0).timeout
	load_level(level_index + 1)

func respawn() -> void:
	if not is_instance_valid(player):
		return
	deaths += 1 if time > 0.0 else 0
	player.global_position = spawn
	player.velocity = Vector2.ZERO
	lantern.reset()
	lantern.global_position = spawn

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player):
		return
	time += dt
	if player.global_position.y > kill_y or Input.is_action_just_pressed("restart"):
		respawn()
	hud.text = "%s\nDeaths %d   Time %.1f\nA/D move  Space jump  LMB throw  Q recall  E swap  F flare  R restart  F2 editor" % [
		levels[level_index]["name"], deaths, time]
