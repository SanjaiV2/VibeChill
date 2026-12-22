class_name Player extends Node3D
var world: World
var body: Avatar
var vel := Vector3.ZERO
var yaw := 0.0
var auto := Vector2.ZERO        # pour les captures : direction imposée
var auto_run := false
func _ready() -> void:
	body = Avatar.make("boy"); add_child(body)
func tick(dt: float, cam_yaw: float) -> void:
	var i := Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	var dir := Vector3(i.x, 0, i.y).normalized().rotated(Vector3.UP, cam_yaw)
	if auto != Vector2.ZERO: dir = Vector3(auto.x, 0, auto.y).normalized()
	var top := 4.3 if Input.is_physical_key_pressed(KEY_SHIFT) or auto_run else 1.75
	var want := dir * top
	vel.x = lerpf(vel.x, want.x, 1 - exp(-dt * 8)); vel.z = lerpf(vel.z, want.z, 1 - exp(-dt * 8))
	var was := position
	position.x += vel.x * dt; position.z += vel.z * dt; position = world.collide(position, .22)
	var h := world.height(position.x, position.z, position.y)
	if h < world.water(position.x, position.z) - .55: position = was; vel *= .2; h = world.height(position.x, position.z, position.y)   # trop profond
	position.y = lerpf(position.y, h, 1 - exp(-dt * 22)) if absf(position.y - h) < 2 else h
	if dir != Vector3.ZERO: yaw = lerp_angle(yaw, atan2(dir.x, dir.z), 1 - exp(-dt * 9))
	body.rotation.y = yaw
	body.speed = Vector2(vel.x, vel.z).length()
	RenderingServer.global_shader_parameter_set("g_player", position)
