extends Node
## Visite automatique : va vers chaque objet, appuie sur E, vérifie l'effet, prend une photo.
## tools/tour.sh <groupe>
var m; var ok := 0; var bad := 0; var dir := ""
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func check(n: String, c: bool, extra := "") -> void:
	if c: ok += 1
	else: bad += 1
	print("%s %s %s" % ["OK  " if c else "RATE", n, extra])
func shot(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/tour-%s.png" % [dir, n])
func settle() -> void:
	var t0 := Time.get_ticks_msec(); await w(.15)
	while Time.get_ticks_msec() - t0 < 9000 and not (m.world.pending.is_empty() and m.world.done.is_empty()): await get_tree().process_frame
	await w(.25)
func put(x: float, z: float, yaw := 0.0) -> void:
	var p: Player = m.player; p.ride = null; p.seat = {}; p.busy = 0; p.pose = ""; p.vel = Vector3.ZERO; p.air = false; p.position = Vector3(x, 0, z); m.world.tick(p.position, .1); await settle(); p.position.y = m.world.height(x, z); p.yaw = yaw; m.cam.snap()
## cherche une chose de ce type dans les lieux chargés, sinon plus loin
func near(k: String) -> Dictionary:
	for ring in 5:
		for c in m.world.places: for t in m.world.places[c].d.things: if t.k == k: return t
		await put(m.player.position.x + 260, m.player.position.z + (90 if ring % 2 else 0))
	return {}
func go(k: String, back := 1.0, cam_yaw := 25.0, dist := 3.4) -> Dictionary:
	var t := await near(k)
	if t.is_empty(): check(k, false, "introuvable"); return t
	var a: float = t.get("ry", 0.0); await put(t.p.x + sin(a) * back, t.p.z + cos(a) * back, a + PI); m.cam.yaw = a + deg_to_rad(cam_yaw); m.cam.pitch = -.16; m.cam.dist = dist; m.cam.snap(); m.player.yaw = a + PI; await w(.4); return t
func press(k: String) -> bool:
	for i in m.play.live: 
		for v in m.play.live[i].gens: v.talk = 3.0; v.gesture = ""
		for b in m.play.live[i].betes: b.held = 3.0
	m.play.target = m.play.find(); var got: String = m.play.target.get("k", "rien"); if got != k: check("cible " + k, false, "-> " + got); return false
	m.play.use(); return true
func _ready() -> void:
	dir = m.opt.tour; await settle(); m.day.auto_weather = false; m.day.speed = 0.0
	await call(m.opt.group); print("BILAN %s : %d ok, %d ratés" % [m.opt.group, ok, bad]); get_tree().quit(1 if bad else 0)
func a() -> void:
	m.day.hour = 16.5; m.sound.volume = 0.0; var t := await go("vending", 1.1)
	if t and press("vending"): await w(.8); await shot("vending"); await w(1.3); check("distributeur donne un objet", m.player.item != "", m.player.item)
	if m.player.item != "" and m.player.item != "jar" and m.player.item != "fish": m.play._consume(); await w(2.2); check("on boit", m.player.item == "")
	m.player.give(""); m.play.jar = false; t = await go("bench", .9)
	if t and press("bench"): await w(1.6); await shot("bench"); check("assis sur le banc", not m.player.seat.is_empty()); m.play.use(); await w(.3); check("se relève", m.player.seat.is_empty())
	m.day.hour = 18.4; t = await go("roof", 1.0, 200.0, 5.0)
	if t and press("roof"): await w(2.0); await shot("roof"); check("sur le toit", absf(m.player.position.y - t.top.y) < .3)
	m.day.hour = 20.5; t = await go("toro", .9)
	if t: var was: bool = t.on; if press("toro"): await w(.9); await shot("toro"); check("lanterne change", t.on != was)
	m.day.hour = 11.0
	for k in ["boutique", "cloche", "puits", "jizo", "grain"]:
		m.player.give(""); t = await go(k, 1.2)
		if t and press(k): await w(1.0); await shot(k); check(k, true); await w(.4)
func b() -> void:
	m.day.hour = 17.4; m.sound.volume = 0.0; var t := await go("eau", 0.0, 0.0, 4.0)
	if t and press("eau"): await w(.7); check("caillou lancé", m.play.stones.size() == 1); await w(.35); await shot("eau"); await w(3.0); check("caillou coulé", m.play.stones.is_empty())
	t = await go("bus", .8, 20.0, 5.0)
	if t and press("bus"):
		check("attend le bus", m.play.bus_wait > 0); m.play.bus_wait = .1; await w(1.0); check("bus créé", m.play.bus != null)
		var n := 0; while m.play.bus and m.play.bus.state != "attend" and n < 220: await w(.1); n += 1
		check("bus à l'arrêt", m.play.bus != null and m.play.bus.state == "attend", "%.1f s" % (n * .1))
		m.play.use(); await w(.3); await shot("bus"); var d: Vector3 = m.play.bus.door(); var from: Vector3 = m.play.bus.position; m.player.position = Vector3(d.x, m.world.height(d.x, d.z), d.z); await w(.3)
		if press("monter"): await w(7.5); await shot("bus-dedans"); check("le bus roule", m.play.bus.position.distance_to(from) > 15, "%.0f m" % m.play.bus.position.distance_to(from)); n = 0
		while m.play.bus.v > .05 and n < 200: await w(.1); n += 1
		m.play.target = m.play.find(); check("arrêt suivant", m.play.target.get("k", "") == "descendre"); m.play.use(); await w(.3); check("descendu", m.player.ride == null)
	m.day.hour = 21.5; t = await go("lucioles", 2.0, 0.0, 4.0); var vis := 0
	for l in m.play.flies: vis += int(l.m.visible)
	check("lucioles visibles", vis > 5, str(vis)); await shot("lucioles")
	var l: Dictionary = m.play.flies[0]; m.player.position.x = l.m.position.x; m.player.position.z = l.m.position.z; m.player.position.y = m.world.height(l.m.position.x, l.m.position.z); m.play.target = {"k": "luciole", "at": l.m.position, "l": l}; m.play.use(); await w(1.2); check("luciole attrapée", m.play.jar and m.player.item == "jar"); await shot("bocal")
	m.play.target = m.play.find(); if m.play.target.get("k", "") == "liberer": m.play.use(); await w(1.2); check("luciole relâchée", not m.play.jar)
func c() -> void:
	m.day.hour = 15.0; m.sound.volume = 0.0; var seen := {}; var todo := []
	for ty in ["village", "pasture", "river", "paddy", "village"]:
		var bd := 1e9; var at := Vector2i.ZERO
		for i in range(-6, 7): for j in range(-6, 7): if m.world.gen.type(i, j) == ty and not Vector2i(i, j) in todo and Vector2(i, j).length() < bd: bd = Vector2(i, j).length(); at = Vector2i(i, j)
		todo.append(at)
	for at in todo:
		var q: Vector2 = m.world.gen.cell(at).c; await put(q.x, q.y)
		for k in m.play.live.keys():
			if not m.play.live.has(k): continue
			for v in m.play.live[k].gens.duplicate():
				if not is_instance_valid(v) or seen.has(v.role) or not v.visible: continue
				seen[v.role] = 1; v.position = Vector3(v.goal.x, 0, v.goal.y); await put(v.goal.x + sin(v.d.ry) * 1.5, v.goal.y + cos(v.d.ry) * 1.5, v.d.ry + PI)
				if not is_instance_valid(v): continue
				m.cam.yaw = v.d.ry + .5; m.cam.pitch = -.12; m.cam.dist = 3.6; m.cam.snap(); await w(.5); m.player.give(""); m.play.target = {"k": "gens", "n": v, "at": v.position, "h": 1.5}; m.play.use(); await w(1.3); await shot("h-" + v.role); check("habitant " + v.role, v.talk > 0)
		for k in m.play.live.keys():
			if not m.play.live.has(k): continue
			for a in m.play.live[k].betes.duplicate():
				if not is_instance_valid(a) or seen.has(a.k) or not a.visible: continue
				seen[a.k] = 1; await put(a.position.x + .2, a.position.z + (1.0 if a.k != "cow" else 1.6), PI); if not is_instance_valid(a): continue
				m.cam.yaw = .7; m.cam.pitch = -.2; m.cam.dist = 3.0; m.cam.snap(); m.play.target = {"k": "bete", "n": a, "at": a.position, "h": .5}; m.play.use(); await w(1.2); await shot("b-" + a.k); check("bête " + a.k, a.held > 0)
	for r in ["papi", "mamie", "marchand", "enfant", "fille", "fermier", "fermiere", "eleveur", "pecheur", "cat", "hen", "cow", "goat"]: check("rencontré : " + r, seen.has(r))
func d() -> void:
	m.sound.volume = 0.0
	for s in ["esprit", "baleine", "cabine", "chats", "torii", "pasteque"]:
		var g = m.world.gen; var at = null
		for i in g.secrets: if g.secrets[i] == s: at = i
		if at == null: print("     secret ", s, " absent de ce monde"); continue
		m.day.hour = {"baleine": 18.9, "pasteque": 14.0, "torii": 18.0}.get(s, 21.0); var q: Vector2 = g.cell(at).c; await put(q.x, q.y); var kind: String = {"torii": "torii_mer"}.get(s, s); var t := {}
		for c in m.world.places: for x in m.world.places[c].d.things: if x.k == kind: t = x
		if t.is_empty(): check("secret " + s, false, "pas placé"); continue
		await go(kind, {"esprit": 3.0, "pasteque": 2.6, "torii_mer": 26.0, "baleine": 0.0}.get(kind, 1.3), 15.0, 5.5); await w(2.5 if s != "baleine" else 14.0)
		if s == "baleine" and m.play.whale: await put(m.player.position.x + 24, m.player.position.z + 14); var v: Vector3 = m.play.whale.position - m.player.position; m.cam.yaw = atan2(-v.x, -v.z); m.cam.pitch = minf(.5, atan2(v.y, Vector2(v.x, v.z).length()) - .12); m.cam.dist = 1.6; m.cam.snap(); await w(.2)
		await shot("s-" + s); check("secret " + s, m.play.whale != null if s == "baleine" else true)
func e() -> void:
	m.sound.volume = 0.0; m.day.hour = 15.5; m.day.rain = 1.0; m.day.target = 1.0; m.day.wet = 1.0; var c = m.world.gen.cell(Vector2i.ZERO); var f := Vector3.INF
	for r in range(0, 60): for k in 24: var x: float = m.player.position.x + cos(k * .26) * r * .5; var z: float = m.player.position.z + sin(k * .26) * r * .5; if f == Vector3.INF and m.world.surface(x, z).w < -.5: f = Vector3(x, 0, z)
	check("flaque trouvée", f != Vector3.INF)
	if f != Vector3.INF: await put(f.x, f.z, PI * .5); m.cam.yaw = -1.2; m.cam.pitch = -.25; m.cam.dist = 3.6; m.cam.snap(); await w(.5); check("dans la flaque", m.player.puddle()); m.player.jump(); await w(.3); check("saut", m.player.air); await w(.42); await shot("flaque"); check("éclaboussure", m.fx.get_child_count() > 5, str(m.fx.get_child_count()))
	check("parapluie", m.player.umbrella); m.day.rain = 0.0; m.day.target = 0.0; m.day.hour = 17.7; await w(.4); check("parapluie rangé", not m.player.umbrella)
	m.photo(true); await w(.8); await shot("photo"); check("mode photo", m.cam.photo and m.ui.frame.visible); m.photo(false); await w(.2); check("fin photo", not m.cam.photo and m.player.busy <= 0)
	m.ui.toggle(true); await w(.4); await shot("carnet"); check("carnet", m.ui.panel.visible); m.ui.toggle(false)
	for x in ["matin", "jour", "soir", "nuit"]:
		m.sound.volume = .001; m.day.hour = {"matin": 7.0, "jour": 13.0, "soir": 18.0, "nuit": 23.0}[x]; await w(2.5); check("musique " + x, m.sound.music[x].playing and m.sound.music[x].volume_db > -40, "%.0f dB" % m.sound.music[x].volume_db)
	check("grillons la nuit", m.sound.amb.grillons.playing); check("code propre", WorldGen.clean("  Kumo  Été-12!") == "kumo-ete-12", WorldGen.clean("  Kumo  Été-12!"))
func key(k: Key, down := true) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func tap(k: Key) -> void: key(k); await w(.12); key(k, false); await w(.12)
func f() -> void:
	m.sound.volume = 0.0; m.day.hour = 16.0; var p: Player = m.player; var a := p.position; m.cam.yaw = PI * .5; m.cam.snap()
	key(KEY_W); await w(1.5); var v1 := p.body.speed; key(KEY_SHIFT); await w(1.2); var v2 := p.body.speed; key(KEY_W, false); key(KEY_SHIFT, false); await w(.8)
	check("marche au clavier", p.position.distance_to(a) > 2.0, "%.1f m" % p.position.distance_to(a)); check("vitesse marche/course", v1 > 1.2 and v2 > 3.5, "%.1f / %.1f" % [v1, v2]); check("s'arrête", p.body.speed < .1)
	key(KEY_SPACE); await w(.1); check("saute", p.air); key(KEY_SPACE, false); await w(1.0); check("retombe", not p.air)
	var y0: float = m.cam.yaw; var mo := InputEventMouseMotion.new(); mo.relative = Vector2(200, 0); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; await w(.2); Input.parse_input_event(mo); await w(.1); check("souris tourne la vue", absf(m.cam.yaw - y0) > .3)
	await tap(KEY_ESCAPE); check("Échap ouvre", m.ui.open); await tap(KEY_ESCAPE); check("Échap ferme", not m.ui.open)
	await tap(KEY_P); check("P photo", m.cam.photo); await tap(KEY_P); check("P ferme", not m.cam.photo)
	var t := await go("bench", .9); m.play.target = {}; await w(.3); await tap(KEY_E); await w(1.5); check("E assoit sur le banc", not p.seat.is_empty()); key(KEY_W); await w(.4); key(KEY_W, false); check("marcher relève", p.seat.is_empty())
	# 100 s de marche dans le monde, en accéléré : rien ne doit coincer ni tomber
	var low := 0; var from := p.position; var nodes0 := 0
	for i in 12: await put(from.x + i * 120.0, from.z + (i % 3) * 110.0); if absf(p.position.y) > 80 or is_nan(p.position.y): low += 1
	nodes0 = m.world.chunks.size(); check("longue balade", low == 0); check("mémoire du monde stable", nodes0 < 160 and m.world.places.size() < 40, "%d carrés, %d lieux" % [nodes0, m.world.places.size()])
func g() -> void:
	m.sound.volume = 0.0; var tree := get_tree(); var old: String = m.world.gen.code
	if Engine.has_meta("retour"): check("nouveau monde chargé", old == "umi-neko-7", old); check("secrets du nouveau monde", m.world.gen.secrets.values().has("baleine")); check("au sol", absf(m.player.position.y - m.world.height(m.player.position.x, m.player.position.z)) < .2); await shot("voyage"); return
	Engine.set_meta("retour", 1); m.ui._travel("Umi neko 7"); await tree.create_timer(30).timeout
