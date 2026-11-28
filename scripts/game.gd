extends Node
## Autoload. Owns input bindings and the "pixel view": a low-res 3D scene
## that mirrors the 2D gameplay world and is upscaled with nearest filtering.

const PX_W := 480
const PX_H := 270
const U := 16.0 # 2D pixels per 3D unit

var view_root: Node3D
var cam3d: Camera3D
var sub: SubViewport
## Level handoff between the game and the editor (empty = none).
var editor_data: Dictionary = {}
var playtest: Dictionary = {}

func _ready() -> void:
	_setup_inputs()
	_setup_view()

func _setup_inputs() -> void:
	_bind("move_left", [_key(KEY_A), _key(KEY_LEFT)])
	_bind("move_right", [_key(KEY_D), _key(KEY_RIGHT)])
	_bind("jump", [_key(KEY_SPACE), _key(KEY_W), _key(KEY_UP)])
	_bind("throw", [_mouse(MOUSE_BUTTON_LEFT)])
	_bind("recall", [_key(KEY_Q), _mouse(MOUSE_BUTTON_RIGHT)])
	_bind("swap", [_key(KEY_E)])
	_bind("flare", [_key(KEY_F), _key(KEY_SHIFT)])
	_bind("restart", [_key(KEY_R)])

func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e

func _mouse(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e

func _bind(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in events:
		InputMap.action_add_event(action, e)

func _setup_view() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)

	sub = SubViewport.new()
	sub.size = Vector2i(PX_W, PX_H)
	sub.own_world_3d = true
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	layer.add_child(sub)

	view_root = Node3D.new()
	sub.add_child(view_root)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.7)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	view_root.add_child(we)

	cam3d = Camera3D.new()
	cam3d.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam3d.size = PX_H / U
	cam3d.near = 0.1
	cam3d.far = 100.0
	cam3d.position = Vector3(0, 0, 30)
	view_root.add_child(cam3d)

	var tr := TextureRect.new()
	tr.texture = sub.get_texture()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/pixel_post.gdshader")
	tr.material = mat
	layer.add_child(tr)

func _process(_dt: float) -> void:
	var cam2d := get_viewport().get_camera_2d()
	if cam2d and cam3d:
		var c := cam2d.get_screen_center_position()
		# Snap to the pixel grid to avoid shimmer.
		cam3d.position = Vector3(roundf(c.x) / U, -roundf(c.y) / U, 30.0)

## Create a box mesh (size in 2D pixels) in the pixel view.
func box(size_px: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size_px / U
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	view_root.add_child(m)
	return m

## Free the 3D mirror when its gameplay node leaves the tree.
func bind(node: Node, thing: Node3D) -> void:
	node.tree_exiting.connect(thing.queue_free)

func place(m: Node3D, pos2: Vector2, z := 0.0) -> void:
	m.position = Vector3(pos2.x / U, -pos2.y / U, z)
