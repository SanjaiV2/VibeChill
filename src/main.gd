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
	if opt.has("rain"): day.rain = float(opt.rain); day.wet = day.rain
	world.gen = WorldGen.new(opt.get("seed", "kumo-hana-123"))
	var sd := world.gen.sea_dir; day.azimuth = atan2(-sd.y, sd.x) + .22
	if opt.has("at"): _goto(opt.at)
	var p := _v(opt.get("pos", "0,0")); player.position = Vector3(p.x, 0, p.y)
	world.start(opt.get("seed", "kumo-hana-123"), player.position)
	player.position.y = world.height(p.x, p.y)
	var c := _v3(opt.get("cam", "90,-6,5.2")); cam.yaw = deg_to_rad(c.x); cam.pitch = deg_to_rad(c.y); cam.dist = c.z
	cam.snap(); player.yaw = cam.yaw + PI
	if opt.has("walk"): player.auto = _v(opt.walk); player.yaw = atan2(player.auto.x, player.auto.y); player.auto_run = opt.has("run")
	if opt.has("face"): player.yaw = deg_to_rad(float(opt.face))
	if opt.has("shot"): add_child(load("res://src/shots.gd").new())
## --at=lieu : va au plus proche lieu de ce type, au bon endroit
func _goto(t: String) -> void:
	var g := world.gen; var best := Vector2i.ZERO; var bd := 1e9; var ty: String = {"ruelle": "village", "rue": "village", "pont": "river", "plage": "sea"}.get(t, t)
	for i in range(-6, 7): for j in range(-6, 7):
		var l := Vector2(i, j).length()
		if g.type(i, j) == ty and l < bd: bd = l; best = Vector2i(i, j)
	var c := g.cell(best); var p := c.c; var yaw := 0.0; var f := g.dir_of(c.face)
	match t:
		"ruelle": p = Vector2(c.c.x + 34, g.alley_z(c, c.c.x + 34)); yaw = 90
		"rue": var q := g.roadside(c, 0, 60, 1.0); p = Vector2(q.x, q.y)
		"shrine": p = c.c + f * 56; yaw = rad_to_deg(atan2(f.x, f.y))
		"river": p = Vector2(g.river_x(c.i, c.c.y) + 9, c.c.y)
		"pont": var z := g.line_z(c.j, g.river_x(c.i, c.c.y)); p = Vector2(g.river_x(c.i, z) + 9, z + 9); yaw = 30
		"pond": p = c.c + Vector2(cos(c.ph), sin(c.ph)) * 37; yaw = rad_to_deg(atan2(cos(c.ph), sin(c.ph)))
	if t == "plage":
		for s in 4: if c.kind[s]: var q := g.roadside(c, s, 72, 13); p = Vector2(q.x, q.y); yaw = rad_to_deg(q.z); break
	opt["pos"] = "%f,%f" % [p.x, p.y]
	var a: PackedFloat64Array = str(opt.get("cam", "0,-6,5")).split_floats(","); opt["cam"] = "%f,%f,%f" % [yaw + a[0], a[1], a[2]]
	print(t, " ", best, " ", p)
func _v(s: String) -> Vector2: var a := s.split_floats(","); return Vector2(a[0], a[1])
func _v3(s: String) -> Vector3: var a := s.split_floats(","); return Vector3(a[0], a[1], a[2])
func _process(dt: float) -> void:
	dt = minf(dt, .05)
	player.tick(dt, cam.yaw); cam.tick(dt); world.night = maxf(day.night, day.rain * .3); world.tick(player.position, dt)
