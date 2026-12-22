class_name Play extends Node3D
## Tout ce qu'on peut toucher. Une seule touche : E.
var world: World; var player: Player; var day: Day; var snd: Sound; var fx: Fx; var cam: Cam
var live := {}                 # case -> {gens, bêtes, extras}
var target := {}; var dot: MeshInstance3D; var key := Label3D.new(); var bus: Bus; var bus_wait := -1.0; var flies: Array = []; var jar := false; var cloud: Node3D; var days := 0; var last_h := 0.0; var scan := 0.0; var ball: MeshInstance3D; var ball_v := Vector3.ZERO; var stones: Array = []; var whale: Critter; var spirit: Critter; var ring_t := 0.0; var seen := {}
func _ready() -> void:
	world.place_added.connect(_add); world.place_removed.connect(_remove); for k in world.places: _add(k, world.places[k])
	dot = fx.light(Color(1, .93, .70), .30); add_child(dot); dot.visible = false
	key.text = "E"; key.font_size = 60; key.pixel_size = .0020; key.outline_size = 22; key.modulate = Color(.30, .2, .18); key.outline_modulate = Color(1, .98, .92); key.billboard = BaseMaterial3D.BILLBOARD_ENABLED; key.no_depth_test = true; add_child(key)
	for i in 26: var m := fx.light(Color(.80, 1, .42), .16); add_child(m); m.visible = false; flies.append({"m": m, "o": Vector3(randf(), randf(), randf()), "p": randf() * 9})
func _add(k: Vector2i, pl: Place) -> void:
	if live.has(k): return
	var o := {"gens": [], "betes": [], "extra": []}; live[k] = o
	for a in pl.d.people: var v := Villager.new(); add_child(v); v.setup(a, world); v.tick(.01, day.hour, day.rain, player.position); o.gens.append(v)
	for a in pl.d.animals: var c := Critter.make(a.k, a.v); add_child(c); c.setup(a, world); if a.has("home"): c.set_meta("barn", a.home)
	for c in get_children(): if c is Critter and not c.has_meta("own"): c.set_meta("own", k); o.betes.append(c)
	for t in pl.d.things:
		if t.k == "esprit": var c := Critter.make("esprit"); c.set_meta("own", k); add_child(c); c.position = t.p; c.look_at(Vector3(player.position.x, c.position.y, player.position.z) + Vector3(.1, 0, .1), Vector3.UP, true); c.set_process(false); o.extra.append(c); t.node = c
		if t.k == "ballon": var b := Place.prop("ball"); add_child(b); b.position = t.p; o.extra.append(b); ball = b
func _remove(k: Vector2i) -> void:
	if not live.has(k): return
	for l in live[k].values(): for n in l: if n == ball: ball = null
	for l in live[k].values(): for n in l: n.queue_free()
	live.erase(k)

func tick(dt: float) -> void:
	if day.hour < last_h: days += 1
	last_h = day.hour; var p := player.position
	for k in live:
		for v in live[k].gens:
			if v.position.distance_to(p) < 95: v.tick(dt, day.hour, day.rain, p)
			else: v.visible = false; v.position = Vector3(v.goal.x, v.position.y, v.goal.y); v.plan(day.hour, day.rain)
		for c in live[k].betes:
			if c.position.distance_to(p) < 80: c.tick(dt, day.hour, day.rain)
			else: c.visible = false
	_bus(dt); world.bus = bus if not player.ride else null; _flies(dt); _ball(dt); _stones(dt); _secrets(dt)
	if cloud: cloud.position = cloud.position.lerp(p + Vector3(sin(day.clock * 30) * .3, 1.75, 0), 1 - exp(-dt * 2))
	scan -= dt
	if scan < 0: scan = .12; target = find() if player.busy < 0 and not player.air else {}
	var show := not target.is_empty() and not cam.photo; dot.visible = show; key.visible = show
	if show: var q2: Vector3 = target.at if not (target.has("n") and is_instance_valid(target.n)) else target.n.global_position + Vector3(0, target.h, 0); q2.y += sin(Time.get_ticks_msec() * .003) * .03; dot.position = q2; key.position = q2 + Vector3(0, .13, 0)

var best := {}; var bd := 1e9
## garde la chose la plus proche, en préférant ce qu'on regarde
func _near(k: String, at: Vector3, r: float, h: float, e: Dictionary) -> void:
	var v := at - player.position; v.y *= .5; var l := v.length()
	if l > r: return
	l -= Vector3(sin(player.yaw), 0, cos(player.yaw)).dot(v.normalized()) * .5
	if l < bd: bd = l; best = {"k": k, "at": at + Vector3(0, h, 0), "h": h}; best.merge(e)

func find() -> Dictionary:
	var p := player.position; best = {}; bd = 1e9
	if player.ride: return {"k": "descendre", "at": p + Vector3(0, 1.3, 0)} if player.ride.v < .1 else {}
	if not player.seat.is_empty(): return {}
	if bus and bus.state == "attend" and bus.door().distance_to(p) < 3.4: return {"k": "monter", "at": bus.door() + Vector3(0, 1.4, 0)}
	for k in live:
		for v in live[k].gens: if v.visible and v.talk < 0: _near("gens", v.position, 1.9, v.tall + .15 - (.35 if v.act.begins_with("assis") else 0.0), {"n": v})
		for c in live[k].betes: if c.visible and c.held < 0: _near("bete", c.position, 1.5 if c.k != "cow" else 2.0, {"cat": .45, "hen": .55, "goat": 1.1, "cow": 1.65}[c.k], {"n": c})
	for k in world._around(p.x, p.z):
		for t in world.places[k].d.things:
			var r: float = {"eau": t.get("r", 2.0), "lucioles": 0.0, "bus": 2.4, "ballon": 0.0, "vending": 1.5, "roof": 1.3, "pasteque": 3.2, "esprit": 3.4, "baleine": 0.0, "torii_mer": 0.0, "chats": 0.0, "cabine": 1.5}.get(t.k, 1.6)
			if r <= 0: continue
			if t.k == "eau" and stones.size(): continue
			_near(t.k, t.p + (Vector3(sin(t.ry), 0, cos(t.ry)) * .5 if t.k in ["vending", "bench"] else Vector3.ZERO), r, {"vending": 1.5, "bench": .9, "roof": 1.3, "bus": 1.3, "toro": 1.65, "cloche": 1.7, "puits": 1.2, "jizo": 1.0, "eau": .7, "boutique": 1.5, "grain": .6, "cabine": 1.6, "pasteque": 2.4, "esprit": 2.0}.get(t.k, 1.0), {"t": t, "pl": world.places[k]})
	if day.night > .4 and bd > 1.2:
		if jar: return {"k": "liberer", "at": p + Vector3(0, 1.5, 0)} if best.is_empty() else best
		for l in flies: if l.m.visible and l.m.position.distance_to(p + Vector3(0, .9, 0)) < 1.5: return {"k": "luciole", "at": l.m.position, "l": l}
	if best.is_empty() and player.item != "": return {"k": "boire", "at": p + Vector3(0, 1.5, 0)}
	return best

func turn(at: Vector3) -> void: var v := at - player.position; if Vector2(v.x, v.z).length() > .1: player.yaw = atan2(v.x, v.z)
func later(s: float, f: Callable) -> void: var t := create_tween(); t.tween_interval(s); t.tween_callback(f)
func use() -> void:
	if not player.seat.is_empty(): player.stand(); return
	if player.busy > 0 or target.is_empty(): return
	var g := target; var at: Vector3 = g.at; target = {}; scan = .4
	if g.k not in ["boire", "liberer", "descendre", "monter"]: turn(at)
	if player.umbrella and g.k in ["vending", "boutique", "luciole", "gens"]: player.umbrella = false; player.body.hold("")
	match g.k:
		"vending": _vending(g.t)
		"boire": _consume()
		"bench": var t: Dictionary = g.t; player.sit(t.p + Vector3(0, .44, 0) + Vector3(sin(t.ry), 0, cos(t.ry)) * .05, t.ry)
		"bus": var t: Dictionary = g.t; player.sit(t.p + Vector3(0, .46, 0), t.ry); if not bus and bus_wait < 0: bus_wait = randf_range(7, 16); set_meta("line", t.line); set_meta("bz", t.p.z)
		"monter": player.ride = bus; bus.riding = true; bus.wait = minf(bus.wait, 1.5); snd.play("piece")
		"descendre": var q := bus.door(); player.ride = null; bus.riding = false; player.position = Vector3(q.x, world.height(q.x, q.z), q.z); bus.wait = minf(bus.wait, 3.0)
		"roof": var t: Dictionary = g.t; var a := atan2(day.sun_dir().x, day.sun_dir().z) if day.hour > 16 and day.hour < 19.5 else atan2(world.gen.sea_dir.x, world.gen.sea_dir.y); snd.play("pas_bois1"); player.sit(t.top + Vector3(0, .0, 0), a)
		"toro":
			var t: Dictionary = g.t; t.on = not t.on; player.act("donne", .7); snd.play("lumiere", t.p); var mm: MultiMesh = g.pl.toro_mm; var c := mm.get_instance_custom_data(t.i); c.r = 1.0 if t.on else 0.0; mm.set_instance_custom_data(t.i, c); var l: Vector3 = t.p + Vector3(0, 1.12, 0)
			if t.on: g.pl.d.lamps.append([l, 0]); fx.sparkle(l, Color(1, .8, .4), 7)
			else: g.pl.d.lamps = g.pl.d.lamps.filter(func(q): return (q[0] as Vector3).distance_to(l) > .2)
		"cloche": player.act("prie", 3.2); snd.play("cloche", g.t.p + Vector3(0, 3, 0), 2); later(1.2, func(): fx.sparkle(player.position + Vector3(0, 1.3, 0), Color(1, .9, .6), 8))
		"jizo": player.act("prie", 2.2); snd.play("furin", g.t.p); later(1.0, func(): fx.hearts(g.t.p + Vector3(0, .9, 0), 2, "✿", Color(1, .62, .72)))
		"puits": player.act("penche", 1.8); later(.8, func(): snd.play("ricochet", g.t.p, 2, .6))
		"boutique": _shop(g.t)
		"grain": player.act("nourrit", 2.4); snd.play("cot", g.t.p); for k in live: for c in live[k].betes: if c.k == "hen" and c.position.distance_to(player.position) < 14: c.follow = player; c.held = 9.0
		"eau": _throw(g.t)
		"luciole": player.act("attrape", .9); var l: Dictionary = g.l; later(.45, func(): l.m.visible = false; jar = true; player.give("jar"); snd.play("lumiere"))
		"liberer": player.act("attrape", 1.0); later(.4, func(): jar = false; player.give(""); fx.sparkle(player.position + Vector3(0, 1.5, 0), Color(.8, 1, .4), 16); snd.play("furin"))
		"gens": _talk(g.n)
		"bete": _pet(g.n)
		"cabine": player.act("tient", 2.5); ring_t = -999; later(.6, func(): fx.say(player, ["… on entend la mer.", "… quelqu'un fredonne.", "« Tu rentres quand tu veux. »", "… juste la pluie, très loin."][randi() % 4]))
		"pasteque": player.act("donne", .8); later(.25, func(): snd.play("frappe", at)); later(.7, func(): fx.say(player, "Bien mûre."))
		"esprit": player.act("caresse", 3.6); snd.play("ronron", at, 4, .55); later(1.0, func(): fx.hearts(at + Vector3(0, .8, 0), 4)); later(3.2, func(): snd.play("cadeau"); player.give("fruit"))
func _vending(t: Dictionary) -> void:
	player.act("donne", 1.7); snd.play("distributeur", t.p); var n := randi() % 12; var at: Vector3 = t.p + Vector3(0, 1.2, 0)
	later(1.35, _vend.bind(n, at))
func _vend(n: int, at: Vector3) -> void:
	snd.play("cadeau", Vector3.INF, -8); jar = false
	match n:
		0: player.give("cup"); player.set_meta("fx", "chaud")
		1: player.give("cup"); player.set_meta("fx", "chaud")
		2: player.give("fish"); fx.say(player, "… un poisson ?"); player.set_meta("fx", "poisson")
		3: player.give("can", Color("b9a5f0")); player.set_meta("fx", "lune"); fx.sparkle(at, Color(.75, .65, 1))
		4: player.give("can", Color("f4f7fb")); player.set_meta("fx", "nuage")
		5: player.give("bowl"); player.set_meta("fx", "chaud"); fx.say(player, "Des ramen. En canette. Enfin, presque.")
		6: player.give("jar"); jar = true; fx.say(player, "Ça brille.")
		_: player.give("can", [Color("d8402f"), Color("2f7d4f"), Color("3b6ac0"), Color("f0b03a"), Color("5bb5c9")][n % 5]); player.set_meta("fx", "")
func _shop(t: Dictionary) -> void:
	player.act("donne", 1.1); snd.play("piece"); later(.7, _sold.bind(t))
func _sold(t: Dictionary) -> void:
	jar = false; player.set_meta("fx", "")
	match t.shop:
		"shop0": player.give("bowl"); player.set_meta("fx", "chaud")
		"shop1": player.give("fruit")
		"shop2": snd.play("furin", t.p, 0, 1.3)
		"shop3": player.give("dango")
func _consume() -> void:
	if jar: return
	var e: String = player.get_meta("fx", ""); var food := player.item in ["fruit", "dango", "candy", "ice", "bowl"]
	if e == "poisson":
		for a in 8: var q := player.position + Vector3(cos(a * .8), 0, sin(a * .8)) * 5; if world.water(q.x, q.z) > world.ground(q.x, q.z) + .2: player.act("lance", .8); turn(q); q.y = world.water(q.x, q.z); player.give(""); player.set_meta("fx", ""); later(.5, func(): fx.splash(q); snd.play("splash", q, -6)); return
		fx.say(player, "Il aimerait bien un peu d'eau."); return
	player.act("boit", 1.8); snd.play("mange" if food else "ouvre"); later(1.7, _drunk.bind(e))
func _drunk(e: String) -> void:
	player.give(""); player.set_meta("fx", "")
	match e:
		"chaud": fx.hearts(player.position + Vector3(0, 1.35, 0), 3, "〜", Color(.95, .93, .9))
		"lune": player.float_t = 45; fx.sparkle(player.position + Vector3(0, .8, 0), Color(.75, .65, 1), 20); snd.play("lumiere")
		"nuage": _cloud()
func _cloud() -> void:
	if cloud: cloud.queue_free()
	cloud = Node3D.new(); var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 1, 1); m.emission_enabled = true; m.emission = Color(.35, .37, .42)
	for i in 6: var s := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = .13 - .012 * i; q.height = q.radius * 1.7; s.mesh = q; s.material_override = m; s.position = Vector3((i - 2.5) * .09, sin(i * 2.0) * .03, cos(i * 3.0) * .05); cloud.add_child(s)
	add_child(cloud); cloud.position = player.position + Vector3(0, 1.4, 0); fx.sparkle(cloud.position, Color(1, 1, 1), 8); get_tree().create_timer(150).timeout.connect(func(): if cloud: cloud.queue_free(); cloud = null)
func _talk(v: Villager) -> void:
	var late := day.hour > 19.8; var lines: Array = v.LINES[v.role]; v.talk = 3.4; v.gesture = "coucou"; v.greeted = -1; player.act("coucou", 1.3)
	var old := v.role in ["papi", "mamie", "fermiere", "glacier"]
	if old and v.gift_day != days and player.item == "":
		v.gift_day = days; v.gesture = "donne"; var g: String = "ice" if v.role == "glacier" else ["fruit", "candy", "dango"][randi() % 3]; later(.7, func(): player.act("donne", .8); player.give(g); player.set_meta("fx", ""); snd.play("cadeau", Vector3.INF, -4); fx.hearts(v.position + Vector3(0, v.tall, 0), 2)); fx.say(v, {"ice": "Tiens, avant que ça fonde.", "fruit": "Tiens, une mandarine.", "candy": "Un bonbon. Chut.", "dango": "J'en ai fait trop."}[g], v.tall + .3)
	else: fx.say(v, NIGHTS[randi() % 3] if late and randf() < .6 else lines[randi() % lines.size()], v.tall + .3)
const NIGHTS := ["Bonne nuit.", "Rentre bien.", "Regarde, les étoiles."]
func _pet(c: Critter) -> void:
	c.held = 4.6; c.follow = null; c.sit = c.k == "cat"; var h: float = {"cat": .5, "hen": .5, "goat": 1.0, "cow": 1.5}[c.k]; player.act("caresse" if c.k in ["cat", "hen"] else "donne", 3.0); c.yaw = atan2(player.position.x - c.position.x, player.position.z - c.position.z)
	snd.play({"cat": "miaou%d" % (randi() % 2), "hen": "cot", "goat": "beeh", "cow": "meuh"}[c.k], c.position); if c.k == "cat": later(.7, func(): snd.play("ronron", c.position, 3))
	later(.6, func(): if is_instance_valid(c): fx.hearts(c.position + Vector3(0, h, 0)))
	if c.k == "cat" and randf() < .4: later(4.7, func(): if is_instance_valid(c): c.follow = player; c.held = 40)

# ---- ricochets
func _throw(t: Dictionary) -> void:
	player.act("lance", .8); var f := Vector3(-sin(cam.yaw), 0, -cos(cam.yaw)); var best := f; var bd := -9.0
	for a in 16: var q := Vector3(cos(a * TAU / 16), 0, sin(a * TAU / 16)); var e := player.position + q * 8; if world.water(e.x, e.z) > world.ground(e.x, e.z) + .1 and q.dot(f) > bd: bd = q.dot(f); best = q
	var s := f if world.water(player.position.x + f.x * 8, player.position.z + f.z * 8) > world.ground(player.position.x + f.x * 8, player.position.z + f.z * 8) + .1 else best
	player.yaw = atan2(s.x, s.z); later(.32, func(): var m := Place.prop("stone"); add_child(m); m.position = player.body.hand(); stones.append({"m": m, "v": s * randf_range(8.5, 11.5) + Vector3(0, .9, 0), "n": randi_range(2, 7)}))
func _stones(dt: float) -> void:
	for s in stones.duplicate():
		var m: MeshInstance3D = s.m; s.v.y -= 9.8 * dt; m.position += s.v * dt; m.rotation.y += dt * 25; var wl := world.water(m.position.x, m.position.z); var g := world.ground(m.position.x, m.position.z)
		if wl > g and m.position.y < wl:
			m.position.y = wl; fx.rings(m.position, 2, .9); s.n -= 1
			if s.n < 0: fx.splash(m.position, 8, .8); snd.play("splash", m.position, -8, 1.3); m.queue_free(); stones.erase(s)
			else: snd.play("ricochet", m.position, 4, 1.0 + (6 - s.n) * .06); s.v.y = absf(s.v.y) * .62 + .5; s.v.x *= .80; s.v.z *= .80
		elif m.position.y < g: m.queue_free(); stones.erase(s)
func _ball(dt: float) -> void:
	if not ball: return
	var b := ball; var hit := func(q: Vector3, v: Vector3, p: float) -> void: var d := b.position - q; d.y = 0; if d.length() < .42: ball_v = d.normalized() * p + v * .6 + Vector3(0, p * .35, 0); snd.play("frappe", b.position, -10, 1.6)
	hit.call(player.position, player.vel, 2.4 + player.vel.length() * .6)
	for k in live: for v in live[k].gens: if v.act == "joue" and v.visible: hit.call(v.position, Vector3.ZERO, 2.2)
	ball_v.y -= 9.8 * dt; b.position += ball_v * dt; var g := world.height(b.position.x, b.position.z, b.position.y + 1) + .11
	if b.position.y < g: b.position.y = g; ball_v.y = -ball_v.y * .5 if ball_v.y < -1 else 0.0; ball_v.x *= exp(-dt * 1.6); ball_v.z *= exp(-dt * 1.6)
	b.position = world.collide(b.position, .12); b.rotate(Vector3(ball_v.z, 0, -ball_v.x).normalized() if ball_v.length() > .1 else Vector3.UP, ball_v.length() * dt / .11 if ball_v.length() > .1 else 0.0)
func _bus(dt: float) -> void:
	if bus_wait > 0: bus_wait -= dt; if bus_wait <= 0: bus = Bus.new(); add_child(bus); bus.setup(world, get_meta("line"), get_meta("bz"), snd)
	if bus: bus.tick(dt, player.position); if bus.gone: bus.queue_free(); bus = null; snd.bus_l = 0; bus_wait = -1
func _flies(dt: float) -> void:
	var on := smoothstep(.45, .9, day.night) * (1 - day.rain); var c := Vector3.INF
	if on > .05: for k in world._around(player.position.x, player.position.z): for t in world.places[k].d.things: if t.k == "lucioles" and Vector2(t.p.x - player.position.x, t.p.z - player.position.z).length() < t.r + 14: c = player.position
	var tm := Time.get_ticks_msec() * .001
	for l in flies:
		var m: MeshInstance3D = l.m; if c == Vector3.INF: m.visible = false; continue
		var o: Vector3 = l.o; var q := Vector3(o.x * 24 + sin(tm * .3 + l.p) * 1.3, 0, o.z * 24 + cos(tm * .26 + l.p * 2) * 1.3); var x := c.x + fposmod(q.x - c.x, 24.0) - 12; var z := c.z + fposmod(q.z - c.z, 24.0) - 12
		m.visible = true; m.position = Vector3(x, maxf(world.ground(x, z), world.water(x, z)) + .35 + o.y * 1.3 + sin(tm * .8 + l.p) * .2, z); m.set_instance_shader_parameter("col", Color(.80, 1, .42, on * smoothstep(-.2, .7, sin(tm * 1.5 + l.p * 3))))
func _secrets(dt: float) -> void:
	for k in world._around(player.position.x, player.position.z): for t in world.places[k].d.things:
		var d: float = t.p.distance_to(player.position)
		match t.k:
			"esprit":
				if not (t.has("node") and is_instance_valid(t.node)): continue
				var n: Critter = t.node; n.visible = day.night > .3 or day.rain > .5; var to := player.position - n.position
				if d < 40: n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), 1 - exp(-dt * .8))
				var b := 1 + sin(Time.get_ticks_msec() * .0011) * .025; n.parts.body.scale = Vector3(1, b, 1); n.parts.head.position.y = n.parts.head.get_meta("p").y * b
			"cabine": ring_t += dt; if day.night > .5 and d < 26 and ring_t > 5: ring_t = 0; snd.play("sonnerie", t.p, -4)
			"baleine":
				var on := (day.hour > 18.2 and day.hour < 20.2) or (day.hour > 4.6 and day.hour < 6.2)
				if on and d < 130 and not whale: whale = Critter.make("baleine"); whale.set_meta("own", k); add_child(whale); whale.position = t.p + Vector3(-90, 46, 30); snd.play("baleine", player.position, 0); whale.scale = Vector3.ONE * 1.6
	if whale: var tm := Time.get_ticks_msec() * .001; whale.position += Vector3(2.4, cos(tm * .4) * .5, -.7) * dt; whale.rotation = Vector3(-cos(tm * .4) * .08, atan2(2.4, -.7), sin(tm * .3) * .06); whale.parts.tail.rotation.x = sin(tm * .9) * .25; if whale.position.distance_to(player.position) > 230: whale.queue_free(); whale = null
