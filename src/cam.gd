class_name Cam extends Camera3D
var world: World
var target: Player
var yaw := 0.0
var pitch := -.16
var dist := 5.2
var photo := false; var keep := Vector3.ZERO; var lift := 0.0; var attr := CameraAttributesPractical.new()
var near_d := 5.0
var focus := Vector3.ZERO
func _ready() -> void:
	fov = 48; near = .08; far = 5000
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(2, 2); q.mesh = m
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/outline.gdshader"); mat.render_priority = -100; q.material_override = mat
	q.extra_cull_margin = 16000; q.position.z = -1; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q)
func set_photo(on: bool) -> void:
	photo = on; lift = 0
	if on: keep = Vector3(yaw, pitch, dist); yaw = target.body.rotation.y + .35; pitch = -.05; dist = 3.0; attributes = attr
	else: yaw = keep.x; pitch = keep.y; dist = keep.z; fov = 48; attributes = null
func snap() -> void: focus = target.position + Vector3.UP * 1.0; tick(0)
func tick(dt: float) -> void:
	if photo: lift = clampf(lift + dt * (int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S))) * .7, -.7, 1.6); yaw += dt * (int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))) * .8; attr.dof_blur_far_enabled = true; attr.dof_blur_far_distance = dist + 5; attr.dof_blur_far_transition = 14; attr.dof_blur_amount = .06
	var up := 1.0 if target.seat.is_empty() else .75
	focus = focus.lerp(target.position + Vector3.UP * (up + lift), 1 - exp(-dt * 9)); var look := Vector2(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT)), int(Input.is_physical_key_pressed(KEY_UP)) - int(Input.is_physical_key_pressed(KEY_DOWN))); yaw -= look.x * dt * 1.8; pitch = clampf(pitch + look.y * dt * 1.2, -1.2, .5)
	var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	var free := dist; var s := .5
	while s < dist:
		if world.blocked(focus + d * s): free = maxf(.7, s - .35); break
		s += .3
	near_d = minf(free, lerpf(near_d, free, 1 - exp(-dt * 4))) if dt > 0 else free
	var p := focus + d * near_d
	p.y = maxf(p.y, maxf(world.height(p.x, p.z, focus.y), world.water(p.x, p.z)) + .35)
	position = p; look_at(focus)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * .0028; pitch = clampf(pitch - e.relative.y * .0024, -1.2, .5)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(1.6, dist * .93)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(14, dist * 1.07)
	elif e is InputEventPanGesture: dist = clampf(dist * (1 + e.delta.y * .04), 1.6, 14)

