extends Node3D
var day := Day.new()
var world := World.new()
var player := Player.new()
var cam := Cam.new()
var opt := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("=", true, 1); opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	add_child(day); add_child(world); add_child(player); add_child(cam)
	player.world = world; cam.world = world; cam.target = player; day.cam = cam
	day.hour = float(opt.get("hour", "18.35"))
	var p := _v(opt.get("pos", "0,0")); player.position = Vector3(p.x, 0, p.y)
	world.start(opt.get("seed", "kumo-hana-123"), player.position)
	player.position.y = world.height(p.x, p.y)
	var c := _v3(opt.get("cam", "90,-6,5.2")); cam.yaw = deg_to_rad(c.x); cam.pitch = deg_to_rad(c.y); cam.dist = c.z
	cam.snap()
	if opt.has("walk"): player.auto = _v(opt.walk); player.yaw = atan2(player.auto.x, player.auto.y); player.auto_run = opt.has("run")
	if opt.has("face"): player.yaw = deg_to_rad(float(opt.face))
	if opt.has("shot"): add_child(load("res://src/shots.gd").new())
func _v(s: String) -> Vector2: var a := s.split_floats(","); return Vector2(a[0], a[1])
func _v3(s: String) -> Vector3: var a := s.split_floats(","); return Vector3(a[0], a[1], a[2])
func _process(dt: float) -> void:
	dt = minf(dt, .05)
	player.tick(dt, cam.yaw); cam.tick(dt); world.tick(player.position, dt)
