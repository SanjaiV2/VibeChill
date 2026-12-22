extends Node3D
var day := Day.new(); var world := World.new(); var player := Player.new(); var cam := Cam.new(); var sound := Sound.new(); var fx := Fx.new(); var play := Play.new(); var ui := Ui.new()
var opt := {}; var day_minutes := 20.0; var save_t := 30.0
const SAVE := "user://vibechill.json"
const WORDS := ["kumo", "hana", "yuki", "sora", "umi", "mori", "kaze", "hoshi", "tsuki", "ame", "neko", "kawa", "yama", "hotaru", "momiji", "sakura", "nami", "taiyo", "mikan", "suika", "natsu", "asa", "yoru", "tanuki", "fuji", "matcha", "mochi", "ramune", "furin", "himawari", "semi", "kaeru"]
static var next_code := ""
func random_code() -> String: return "%s-%s-%d" % [WORDS[randi() % WORDS.size()], WORDS[randi() % WORDS.size()], randi_range(100, 999)]
func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("=", true, 1); opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var s := {}
	if not tool() and FileAccess.file_exists(SAVE): var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE)); if j is Dictionary: s = j
	sound.volume = float(s.get("volume", .8)); day_minutes = float(s.get("minutes", 20.0)); day.speed = 24.0 / (day_minutes * 60.0); day.clock = float(s.get("clock", 0.0)); day.hour = float(s.get("hour", 17.6))
	var code: String = opt.get("seed", next_code if next_code != "" else str(s.get("code", random_code()))) if not tool() else opt.get("seed", "kumo-hana-123"); var same: bool = s.get("code", "") == code and next_code == ""; next_code = ""
	world.gen = WorldGen.new(code); day.weather.seed = hash(code); day.weather.frequency = .05
	var sd := world.gen.sea_dir; day.azimuth = atan2(-sd.y, sd.x) + .22
	add_child(day); add_child(world); add_child(player); add_child(cam)
	player.world = world; player.day = day; player.snd = sound; player.fx = fx; cam.world = world; cam.target = player; day.cam = cam
	if opt.has("hour"): day.hour = float(opt.hour)
	if opt.has("rain"): day.rain = float(opt.rain); day.wet = day.rain; day.target = day.rain; day.auto_weather = false
	elif opt.has("shot"): day.auto_weather = false
	if opt.has("at"): _goto(opt.at)
	elif not opt.has("pos"):
		if same and s.has("x"): opt["pos"] = "%f,%f" % [s.x, s.z]
		else: _start()
	var p := _v(opt.pos); player.position = Vector3(p.x, 0, p.y); world.start(code, player.position); player.position.y = world.height(p.x, p.y)
	var c := _v3(opt.get("cam", "0,-7,5.0")); cam.yaw = deg_to_rad(c.x); cam.pitch = deg_to_rad(c.y); cam.dist = c.z; cam.snap(); player.yaw = cam.yaw + PI
	if opt.has("walk"): player.auto = _v(opt.walk); player.yaw = atan2(player.auto.x, player.auto.y); player.auto_run = opt.has("run")
	if opt.has("face"): player.yaw = deg_to_rad(float(opt.face))
	add_child(fx); sound.day = day; sound.world = world; sound.who = player; add_child(sound)
	play.world = world; play.player = player; play.day = day; play.snd = sound; play.fx = fx; play.cam = cam; add_child(play)
	if opt.has("shot"): add_child(load("res://src/shots.gd").new())
	else:
		ui.main = self; add_child(ui)
		if opt.has("tour"): var t: Node = load("res://tests/tour.gd").new(); t.m = self; ui.veil.visible = false; ui.title.visible = false; ui.sub.visible = false; add_child(t)
		else: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func tool() -> bool: return opt.has("shot") or opt.has("tour")
## Premier pas : dans la ruelle, face à la mer du soir quand c'est possible
func _start() -> void: var g := world.gen; var c := g.cell(Vector2i.ZERO); var x := c.c.x + 24; opt["pos"] = "%f,%f" % [x, g.alley_z(c, x)]; opt["cam"] = "90,-6,4.6"
## --at=lieu : va au plus proche lieu de ce type (captures)
func _goto(t: String) -> void:
	var g := world.gen; var best := Vector2i.ZERO; var bd := 1e9; var ty: String = {"ruelle": "village", "rue": "village", "place": "village", "arret": "village", "pont": "river", "plage": "sea", "yard": "paddy"}.get(t, t)
	for i in range(-6, 7): for j in range(-6, 7):
		var l := Vector2(i, j).length(); var ok: bool = g.type(i, j) == ty if not t.begins_with("secret") else g.secrets.get(Vector2i(i, j), "") == t.trim_prefix("secret-")
		if ok and l < bd: bd = l; best = Vector2i(i, j)
	var c := g.cell(best); var p := c.c; var yaw := 0.0; var f := g.dir_of(c.face)
	match t:
		"ruelle": p = Vector2(c.c.x + 34, g.alley_z(c, c.c.x + 34)); yaw = 90
		"place": p = Vector2(c.c.x + 5, g.alley_z(c, c.c.x + 5)); yaw = 90
		"rue": var q := g.roadside(c, 0, 60, 1.0); p = Vector2(q.x, q.y)
		"arret": var q := g.roadside(c, 0, 46, 2.6); p = Vector2(q.x, q.y); yaw = rad_to_deg(q.z)
		"yard": var v := c.c + Vector2(c.yard % 3 - 1, c.yard / 3 - 1) * 30.0; p = v + Vector2(1, 5 * signf(c.c.y - v.y)); yaw = 0.0 if c.c.y > v.y else 180.0
		"plage":
			for s in 4: if c.kind[s]: var q := g.roadside(c, s, 72, 13); p = Vector2(q.x, q.y); yaw = rad_to_deg(q.z); break
		"shrine": p = c.c + f * 56; yaw = rad_to_deg(atan2(f.x, f.y))
		"river": p = Vector2(g.river_x(c.i, c.c.y) + 9, c.c.y + 6)
		"pont": var z := g.line_z(c.j, g.river_x(c.i, c.c.y)); p = Vector2(g.river_x(c.i, z) + 9, z + 9); yaw = 30
		"pond": p = c.c + Vector2(cos(c.ph), sin(c.ph)) * 37; yaw = rad_to_deg(atan2(cos(c.ph), sin(c.ph)))
		_: if t.begins_with("secret"): p = c.c + Vector2(17, -8.5)
	opt["pos"] = "%f,%f" % [p.x, p.y]; var a := _v3(opt.get("cam", "0,-6,5")); opt["cam"] = "%f,%f,%f" % [yaw + a.x, a.y, a.z]; print(t, " ", best, " ", p)
func _v(s: String) -> Vector2: var a := s.split_floats(","); return Vector2(a[0], a[1])
func _v3(s: String) -> Vector3: var a := s.split_floats(","); return Vector3(a[0], a[1], a[2])
func _process(dt: float) -> void:
	dt = minf(dt, .05); player.tick(dt, cam.yaw); cam.tick(dt); world.night = maxf(day.night, day.rain * .3); world.tick(player.position, dt); play.tick(dt)
	save_t -= dt; if save_t < 0: save_t = 30; save()
func save() -> void:
	if tool(): return
	var p := player.position if player.seat.is_empty() else player.seat.from as Vector3
	var f := FileAccess.open(SAVE, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"code": world.gen.code, "x": p.x, "z": p.z, "hour": day.hour, "clock": day.clock, "volume": sound.volume, "minutes": day_minutes}))
func travel(c: String) -> void: save(); next_code = c; get_tree().reload_current_scene()
func _notification(w: int) -> void: if w == NOTIFICATION_WM_CLOSE_REQUEST: save()
func _unhandled_input(e: InputEvent) -> void:
	if opt.has("shot") or not (e is InputEventKey) or not e.pressed or e.echo: return
	match e.physical_keycode:
		KEY_ESCAPE:
			if cam.photo: photo(false)
			else: ui.toggle(not ui.open)
		KEY_E:
			if ui.open: pass
			elif cam.photo: snap()
			else: play.use()
		KEY_SPACE: if not ui.open and not cam.photo: player.jump()
		KEY_P: if not ui.open: photo(not cam.photo)
		KEY_ENTER: if cam.photo: snap()
		KEY_F: var w := get_window(); w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
func photo(on: bool) -> void:
	cam.set_photo(on); ui.frame.visible = on
	if not on: player.busy = 0
	elif player.seat.is_empty() and not player.ride: player.act("photo", 9999)
func snap() -> void:
	ui.visible = false; play.dot.visible = false; play.key.visible = false; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); ui.visible = true; sound.play("photo"); ui.shutter()
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) + "/VibeChill"; DirAccess.make_dir_recursive_absolute(dir); var n := "%s/%s %s.png" % [dir, world.gen.code, Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")]
	ui.say("Photo rangée dans Images › VibeChill" if im.save_png(n) == OK else "La photo n'a pas pu être enregistrée")
