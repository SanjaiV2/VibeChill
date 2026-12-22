class_name Critter extends Node3D
## Chat, vache, chèvre, poule : un corps, une tête, des pattes, et une petite vie tranquille.
static var lib := {}; static var piv := {}
const COATS := {"cat": ["f2a65a", "4a4446", "f7f1e6", "b9b3ad", "c98a5a"], "cow": ["faf5ea", "e8c9a4", "f2ece2"], "goat": ["f5efe2", "c9ab88", "8d7b6c"], "hen": ["faf4e6", "c9774a", "5a4a44"]}
var k := ""; var w: World; var home := Vector2.ZERO; var spot := Vector2.ZERO; var goal := Vector2.ZERO; var parts := {}; var t := randf() * 9; var wait := randf() * 6; var speed := 0.0; var ph := 0.0; var sit := false; var held := 0.0; var follow: Node3D; var yaw := randf() * TAU; var rad := 6.0; var night_only := false
static func make(kind: String, v := 0) -> Critter:
	if lib.is_empty():
		piv = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/animals.json")); var s: Node = load("res://assets/models/animals.glb").instantiate()
		for n in s.find_children("*", "MeshInstance3D", true, false): lib[String(n.name)] = n.mesh
		s.free()
	var c := Critter.new(); c.k = kind; var m := Place.prop_mat
	if COATS.has(kind): m = Place.prop_mat.duplicate(); m.set_shader_parameter("tint2", Color(COATS[kind][v % COATS[kind].size()]))
	for n in piv[kind]: var i := MeshInstance3D.new(); i.mesh = lib["%s_%s" % [kind, n]]; i.material_override = m; var a: Array = piv[kind][n]; i.position = Vector3(a[0], a[1], a[2]); i.set_meta("p", i.position); c.add_child(i); c.parts[n] = i
	return c
func setup(a: Dictionary, world: World) -> void: w = world; home = a.p; spot = a.p; goal = a.p; night_only = a.has("night"); rad = {"cat": 5.0, "cow": 9.0, "goat": 8.0, "hen": 3.0}[k]; position = Vector3(home.x, w.height(home.x, home.y), home.y); rotation.y = yaw
func tick(dt: float, hour: float, rain: float) -> void:
	t += dt; wait -= dt; held -= dt; var top: float = {"cat": .9, "cow": .55, "goat": .7, "hen": .6}[k]; var here := Vector2(position.x, position.z)
	var away := hour < 5.5 or hour > 20.0; visible = not (k in ["cow", "goat", "hen"] and (hour < 5 or hour > 21.2)) and not (night_only and hour > 6 and hour < 19.8)
	if follow and held > 0:
		goal = Vector2(follow.position.x, follow.position.z); sit = false
		if here.distance_to(goal) < 1.1: goal = here
	elif held > 0: goal = here
	elif wait < 0:
		wait = randf_range(4, 13); sit = k == "cat" and randf() < .6
		if not sit: var a := randf() * TAU; goal = home + Vector2(cos(a), sin(a)) * randf() * rad
		if randf() < .5 and k != "cat": goal = here
	if away and k in ["cow", "goat", "hen"] and has_meta("barn"): goal = get_meta("barn") + Vector2(randf_range(-.2, .2), 0)
	var d := goal - here; var go := d.length() > .25 and not sit; speed = move_toward(speed, top * (2.2 if follow and held > 0 else 1.0) if go else 0.0, dt * 2)
	if go: yaw = lerp_angle(yaw, atan2(d.x, d.y), 1 - exp(-dt * 3))
	if speed > .01:
		var p := position + Vector3(sin(yaw), 0, cos(yaw)) * speed * dt; p = w.collide(p, .2)
		if w.height(p.x, p.z, p.y) > w.water(p.x, p.z) - .1: position = p
		else: goal = here
		position.y = w.height(position.x, position.z, position.y)
	rotation.y = yaw; ph += speed * dt * (9.0 / {"cat": .5, "cow": 1.6, "goat": .9, "hen": .35}[k]); var g := clampf(speed / top, 0, 1)
	for i in 4: if parts.has("leg%d" % i): parts["leg%d" % i].rotation.x = sin(ph + (PI if i in [1, 2] else 0.0)) * .45 * g
	var eat := k != "cat" and not go and fmod(t, 11) < 6
	var hd: Vector3 = parts.head.get_meta("p"); var low: float = {"cat": 0.0, "cow": .62, "goat": .50, "hen": .17}[k]; var e := .0 if not eat else (absf(sin(t * 5)) if k == "hen" else 1.0)
	parts.head.position = parts.head.position.lerp(hd + Vector3(0, -low * e + sin(ph * 2) * .01, .05 * e), 1 - exp(-dt * 6)); parts.head.rotation = Vector3(e * .5 + sin(t * .9) * .04, sin(t * .6) * .22 * (1 - e), 0)
	if parts.has("tail"): parts.tail.rotation = Vector3(0, 0, sin(t * (3.4 if held > 0 else 1.6)) * (.30 if k != "goat" else .6))
	if k == "cat":
		var s := 1.0 if sit else 0.0; var q := 1 - exp(-dt * 6); parts.body.rotation.x = lerpf(parts.body.rotation.x, -.75 * s, q); parts.body.position.y = lerpf(parts.body.position.y, .17 - .005 * s, q); parts.head.position.y = lerpf(parts.head.position.y, hd.y + .08 * s, q); parts.head.position.z = lerpf(parts.head.position.z, hd.z - .07 * s, q)
		parts.leg2.rotation.x = lerpf(parts.leg2.rotation.x, -1.35 * s, q * s); parts.leg3.rotation.x = lerpf(parts.leg3.rotation.x, -1.35 * s, q * s); parts.leg2.position.y = .15 - .10 * s; parts.leg3.position.y = .15 - .10 * s; parts.tail.position.y = .20 - .15 * s
	if parts.has("body"): parts.body.scale.y = 1 + sin(t * 2.2) * .012
