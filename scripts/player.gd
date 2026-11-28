extends CharacterBody2D
class_name Player
## Fast, forgiving platformer controller (coyote time, jump buffer, variable jump).

const SPEED := 190.0
const ACCEL := 1500.0
const FRICTION := 1900.0
const AIR_CONTROL := 0.75
const JUMP_V := -380.0
const GRAVITY := 1000.0
const FALL_MULT := 1.5
const JUMP_CUT := 0.45
const MAX_FALL := 620.0
const COYOTE := 0.10
const BUFFER := 0.12
const SIZE := Vector2(12, 22)

var lantern: Lantern
var coyote := 0.0
var buffer := 0.0
var mesh: MeshInstance3D
var cam: Camera2D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = SIZE
	cs.shape = rs
	add_child(cs)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	mesh = Game.box(Vector3(SIZE.x, SIZE.y, 10), Color(0.95, 0.55, 0.3))
	Game.bind(self, mesh)

func _process(_dt: float) -> void:
	cam.zoom = Vector2.ONE * (get_viewport_rect().size.y / Game.PX_H)
	Game.place(mesh, global_position, 0.0)

func _physics_process(dt: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var grounded := is_on_floor()
	coyote = COYOTE if grounded else coyote - dt
	buffer = BUFFER if Input.is_action_just_pressed("jump") else buffer - dt

	var accel := ACCEL if grounded else ACCEL * AIR_CONTROL
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * SPEED, accel * dt)
	else:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION if grounded else FRICTION * 0.3) * dt)

	var g := GRAVITY * (FALL_MULT if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * dt, MAX_FALL)

	if buffer > 0.0 and coyote > 0.0:
		velocity.y = JUMP_V
		buffer = 0.0
		coyote = 0.0
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	move_and_slide()

	if lantern:
		if Input.is_action_just_pressed("throw"):
			lantern.throw_to(get_global_mouse_position())
		if Input.is_action_just_pressed("recall"):
			lantern.recall()
		if Input.is_action_just_pressed("swap"):
			lantern.swap()
		lantern.flare_hold = Input.is_action_pressed("flare")

## Move to a free spot near `target` (used by lantern swap). Keeps velocity.
func teleport_near(target: Vector2, normal: Vector2) -> void:
	for k in [0.0, 6.0, 10.0, 14.0, 18.0, 24.0, 32.0]:
		var p: Vector2 = target + normal * k
		if not test_move(Transform2D(0.0, p), Vector2.ZERO):
			global_position = p
			return
	global_position = target + normal * 32.0
