extends AnimatableBody2D
class_name LightPlatform
## A platform that is solid only while lit (mode LIT) or always (mode ALWAYS).
## Optionally patrols between its origin and origin + move_delta.

enum Mode { LIT, ALWAYS }

const GRACE := 0.15 # stays solid briefly after losing light

var size := Vector2(64, 16)
var mode := Mode.LIT
var move_delta := Vector2.ZERO
var move_speed := 1.2 # radians/sec of the sine patrol
var origin := Vector2.ZERO
var solid := false
var grace := 0.0
var glow := 0.0
var _t := 0.0
var shape: CollisionShape2D
var mesh: MeshInstance3D

## top_left: level coordinates of the rect's top-left corner.
func setup(top_left: Vector2, sz: Vector2, m: Mode, delta := Vector2.ZERO) -> void:
	size = sz
	mode = m
	move_delta = delta
	origin = top_left + sz / 2.0
	position = origin

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	shape.shape = rs
	add_child(shape)
	# Always-on "ghost" body so the lantern can stick to dark platforms.
	var ghost := StaticBody2D.new()
	ghost.collision_layer = 8
	ghost.collision_mask = 0
	var gs := CollisionShape2D.new()
	gs.shape = rs
	ghost.add_child(gs)
	add_child(ghost)
	var col := Color(0.5, 0.55, 0.6) if mode == Mode.ALWAYS else Color(0.85, 0.78, 0.62)
	mesh = Game.box(Vector3(size.x, size.y, 16), col)
	Game.bind(self, mesh)
	solid = mode == Mode.ALWAYS
	glow = 1.0 if solid else 0.0
	_update_visual()

func _physics_process(dt: float) -> void:
	if move_delta != Vector2.ZERO:
		_t += dt * move_speed
		global_position = origin + move_delta * (0.5 + 0.5 * sin(_t))
	var lit := mode == Mode.ALWAYS or Lights.is_lit(global_position, size / 2.0)
	if lit:
		grace = GRACE
	else:
		grace = maxf(0.0, grace - dt)
	solid = lit or grace > 0.0
	shape.set_deferred("disabled", not solid)
	glow = move_toward(glow, 1.0 if solid else 0.0, dt * 6.0)

func _process(_dt: float) -> void:
	_update_visual()

func _update_visual() -> void:
	Game.place(mesh, global_position, 0.0)
	var mat: StandardMaterial3D = mesh.material_override
	mat.albedo_color.a = lerpf(0.10, 1.0, glow)
