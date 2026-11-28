extends Node2D
class_name Lantern
## The light source. Held, thrown, stuck to a surface, or recalled.
## Light radius shrinks with distance from the player (the tether).

enum State { HELD, FLYING, PLACED, RECALLING }

const BASE_RADIUS := 150.0
const TETHER_LEN := 600.0
const MIN_FRAC := 0.35
const THROW_SPEED := 720.0
const THROW_GRAVITY := 700.0
const RECALL_SPEED := 900.0
const FLARE_PULSE_TIME := 0.25
const FLARE_COOLDOWN := 2.0

var state := State.HELD
var player: Player
var kill_y := 700.0
var vel := Vector2.ZERO
var fly_time := 0.0
var attached: Node2D
var attach_offset := Vector2.ZERO
var surface_normal := Vector2.UP
var flare_hold := false
var _prev_flare := false
var flare_pulse := 0.0
var flare_cd := 0.0

var mesh: MeshInstance3D
var light: OmniLight3D

func _ready() -> void:
	Lights.register(self)
	tree_exiting.connect(func(): Lights.unregister(self))
	mesh = Game.box(Vector3(8, 8, 8), Color(1.0, 0.9, 0.55))
	var mat: StandardMaterial3D = mesh.material_override
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.4)
	mat.emission_energy_multiplier = 2.0
	Game.bind(self, mesh)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.5)
	light.omni_attenuation = 1.2
	Game.view_root.add_child(light)
	Game.bind(self, light)

func light_radius() -> float:
	var d := global_position.distance_to(player.global_position)
	var f := lerpf(1.0, MIN_FRAC, clampf(d / TETHER_LEN, 0.0, 1.0))
	var m := 1.0
	if flare_pulse > 0.0:
		m = 1.7
	elif flare_hold and flare_cd <= 0.0:
		m = 0.55
	return BASE_RADIUS * f * m

func throw_to(target: Vector2) -> void:
	if state != State.HELD:
		return
	var dir := (target - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	vel = dir * THROW_SPEED
	fly_time = 0.0
	attached = null
	state = State.FLYING

func recall() -> void:
	if state == State.PLACED or state == State.FLYING:
		state = State.RECALLING

func swap() -> void:
	if state != State.PLACED:
		return
	player.teleport_near(global_position, surface_normal)
	state = State.HELD
	attached = null

func reset() -> void:
	state = State.HELD
	attached = null
	vel = Vector2.ZERO

func _physics_process(dt: float) -> void:
	flare_cd = maxf(0.0, flare_cd - dt)
	if flare_pulse > 0.0:
		flare_pulse -= dt
	# Releasing flare after holding it fires a wide pulse.
	if _prev_flare and not flare_hold and flare_cd <= 0.0:
		flare_pulse = FLARE_PULSE_TIME
		flare_cd = FLARE_COOLDOWN
	_prev_flare = flare_hold and flare_cd <= 0.0

	match state:
		State.HELD:
			global_position = player.global_position + Vector2(0, -4)
		State.FLYING:
			fly_time += dt
			vel.y += THROW_GRAVITY * dt
			var from := global_position
			var to := from + vel * dt
			var q := PhysicsRayQueryParameters2D.create(from, to, 8)
			var hit := get_world_2d().direct_space_state.intersect_ray(q)
			if hit:
				surface_normal = hit.normal
				global_position = hit.position + hit.normal * 5.0
				attached = (hit.collider as Node).get_parent() as Node2D
				attach_offset = global_position - attached.global_position
				state = State.PLACED
			else:
				global_position = to
				if to.y > kill_y or fly_time > 3.0:
					state = State.RECALLING
		State.PLACED:
			if is_instance_valid(attached):
				global_position = attached.global_position + attach_offset
		State.RECALLING:
			var target := player.global_position + Vector2(0, -4)
			global_position = global_position.move_toward(target, RECALL_SPEED * dt)
			if global_position.distance_to(target) < 14.0:
				state = State.HELD

func _process(_dt: float) -> void:
	var r := light_radius()
	Game.place(mesh, global_position, 1.0)
	Game.place(light, global_position, 2.5)
	light.omni_range = r / Game.U * 1.1 + 2.5
	light.light_energy = 1.6 + (1.0 if flare_pulse > 0.0 else 0.0)
	queue_redraw()

func _draw() -> void:
	# Crisp 2D overlay: light ring and throw preview.
	var r := light_radius()
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(1.0, 0.85, 0.5, 0.22), 1.0)
	if state == State.HELD:
		var aim := get_global_mouse_position()
		var dir := (aim - global_position).normalized()
		var p := global_position
		var v := dir * THROW_SPEED
		var space := get_world_2d().direct_space_state
		for i in 28:
			v.y += THROW_GRAVITY * 0.03
			var np := p + v * 0.03
			var q := PhysicsRayQueryParameters2D.create(p, np, 8)
			var hit := space.intersect_ray(q)
			if hit:
				draw_circle(hit.position - global_position, 3.0, Color(1, 1, 1, 0.7))
				break
			if i % 2 == 0:
				draw_circle(np - global_position, 1.5, Color(1, 1, 1, 0.35))
			p = np
