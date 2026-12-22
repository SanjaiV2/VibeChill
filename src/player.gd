class_name Player extends Node3D
var world: World; var day: Day; var snd: Sound; var fx: Fx
var body: Avatar; var vel := Vector3.ZERO; var yaw := 0.0; var auto := Vector2.ZERO; var auto_run := false
var vy := 0.0; var air := false; var float_t := 0.0; var busy := 0.0; var pose := ""; var seat := {}; var moved := false; var step := 0.0; var umbrella := false; var item := ""; var item_tint := Color(0, 0, 0, 0); var ride: Bus
func _ready() -> void: body = Avatar.make("boy"); add_child(body)
func give(n: String, tint := Color(0, 0, 0, 0)) -> void: item = n; item_tint = tint; umbrella = false; body.item_s = 1.25; body.hold(n, tint)
func act(p: String, secs: float) -> void: pose = p; busy = secs
func sit(p: Vector3, ry: float) -> void:
	var from := position; seat = {"p": p, "from": from, "k": 0.0}; yaw = ry; vel = Vector3.ZERO
func stand() -> void:
	if seat.is_empty(): return
	var b: Vector3 = seat.from; seat = {}; position = b; air = false
func tick(dt: float, cam_yaw: float) -> void:
	busy -= dt; float_t -= dt
	if busy < 0 and pose != "": pose = ""
	var i := Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	var dir := Vector3(i.x, 0, i.y).normalized().rotated(Vector3.UP, cam_yaw)
	if auto != Vector2.ZERO: dir = Vector3(auto.x, 0, auto.y).normalized()
	if get_viewport().gui_get_focus_owner(): dir = Vector3.ZERO
	moved = dir != Vector3.ZERO
	if ride:
		position = ride.global_transform * Vector3(-.62, 1.13, .42); yaw = ride.global_rotation.y; body.rotation.y = yaw; body.speed = 0; body.hips_y = -.42; body.set_pose("assis"); RenderingServer.global_shader_parameter_set("g_player", Vector3(0, -99, 0)); return
	if not seat.is_empty():
		seat.k = minf(1, seat.k + dt * (1.6 if (seat.p as Vector3).distance_to(seat.from) < 3 else .9)); var k := smoothstep(0, 1, seat.k); position = (seat.from as Vector3).lerp(seat.p, k) + Vector3.UP * sin(k * PI) * minf(1.2, .2 + absf(seat.p.y - seat.from.y) * .2)
		body.speed = 0; body.rotation.y = lerp_angle(body.rotation.y, yaw, 1 - exp(-dt * 8)); body.set_pose("assis" if k > .7 and pose == "" else pose if pose != "" else "saut"); body.hips_y = lerpf(body.hips_y, -.42 if k > .7 else 0.0, 1 - exp(-dt * 9))
		if moved and seat.k >= 1: stand()
		return
	if busy > 0 and pose not in ["tient"]: dir = Vector3.ZERO
	var top := 4.3 if Input.is_physical_key_pressed(KEY_SHIFT) or auto_run else 1.75; var want := dir * top
	vel.x = lerpf(vel.x, want.x, 1 - exp(-dt * 8)); vel.z = lerpf(vel.z, want.z, 1 - exp(-dt * 8)); var was := position
	position.x += vel.x * dt; position.z += vel.z * dt; position = world.collide(position, .22)
	var h := world.height(position.x, position.z, position.y); var wl := world.water(position.x, position.z)
	if h < wl - .55: position = was; vel *= .2; h = world.height(position.x, position.z, position.y); wl = world.water(position.x, position.z)
	if air:
		vy -= (9.8 if float_t < 0 else 2.2) * dt; position.y += vy * dt
		if position.y <= h: position.y = h; air = false; _land(wl > h + .02)
	else: position.y = lerpf(position.y, h, 1 - exp(-dt * 22)) if absf(position.y - h) < 2 else h
	if dir != Vector3.ZERO: yaw = lerp_angle(yaw, atan2(dir.x, dir.z), 1 - exp(-dt * 9))
	body.rotation.y = lerp_angle(body.rotation.y, yaw, 1 - exp(-dt * 14)); body.speed = Vector2(vel.x, vel.z).length() if not air else 0.0
	if day.rain > .3 and item == "" and busy < 0 and not umbrella: umbrella = true; body.item_s = 1.0; body.hold("umbrella"); snd.play("ouvre", Vector3.INF, -8)
	elif day.rain < .15 and umbrella: umbrella = false; body.hold("")
	body.set_pose("saut" if air else pose if pose != "" else "parapluie" if umbrella else "tient" if item != "" else "idle"); body.hips_y = lerpf(body.hips_y, -.30 if pose == "caresse" else 0.0, 1 - exp(-dt * 9))
	if not air: step += body.speed * dt
	if step > (.62 if body.speed < 2.4 else 1.15): step = 0; _foot(wl > h + .02, h)
	RenderingServer.global_shader_parameter_set("g_player", position)
func jump() -> void:
	if not seat.is_empty(): stand(); return
	if air or busy > 0 or ride: return
	air = true; vy = 3.3
func puddle() -> bool: return day.wet > .3 and world.surface(position.x, position.z).w < -.3
func _land(water: bool) -> void:
	if water or puddle(): fx.splash(position + Vector3(0, .05, 0), 20, 1.0); snd.play("splash", Vector3.INF, -4)
	else: _foot(false, position.y)
func _foot(water: bool, _h: float) -> void:
	var s := world.surface(position.x, position.z); var n := "pas_eau" if water or puddle() else "pas_bois" if position.y > world.ground(position.x, position.z) + .1 else "pas_pierre" if s.z > .4 else "pas_herbe"
	if n == "pas_eau": fx.rings(position + Vector3(0, .06 if not water else world.water(position.x, position.z) - position.y, 0), 1, .5)
	snd.play(n + str(randi() % 3), Vector3.INF, -12 if body.speed < 2.4 else -8)
