class_name Bus extends Node3D
## Un bus vide. Il arrive, il attend un peu, il repart. On peut monter dedans.
var w: World; var line := 0; var dir := 1.0; var stop_z := 0.0; var state := "arrive"; var v := 13.0; var wait := 0.0; var riding := false; var gone := false; var snd: Sound; var t := 0.0
static func stop_of(g: WorldGen, i: int, j: int) -> float: var c := g.cell(Vector2i(i, j)); return g.roadside(c, 0, 46.0, 0.0).y
func setup(world: World, i: int, z: float, s: Sound) -> void:
	w = world; line = i; snd = s; var j := w.gen.index(w.gen.line_x(i, z) + 1, z).y; stop_z = stop_of(w.gen, i, j)
	dir = 1.0 if w.gen.cell(Vector2i(i, j + 1)).kind[0] > 0 else -1.0
	if dir > 0 and w.gen.cell(Vector2i(i, j + 1)).kind[0] == 0: dir = -1.0
	position = Vector3(0, 0, stop_z - dir * 85); add_child(Place.prop("bus")); _put()
func _put() -> void:
	var x := func(z: float) -> float: return w.gen.line_x(line, z) + 1.0
	var a := position.z - 2.4; var b := position.z + 2.4; position.x = x.call(position.z); var ya := w.height(x.call(a), a, 1e9); var yb := w.height(x.call(b), b, 1e9); position.y = (ya + yb) * .5 + sin(t * 24) * .006
	var f := Vector3(x.call(b) - x.call(a), yb - ya, b - a) * dir; look_at(global_position - f, Vector3.UP)
func tick(dt: float, p: Vector3) -> void:
	t += dt; var left := (stop_z - position.z) * dir
	match state:
		"arrive":
			v = minf(move_toward(v, 13.0, dt * 2.2), sqrt(maxf(left, 0.0) * 5.2) + .15)
			if left < .3: state = "attend"; wait = 14.0; v = 0; snd.play("porte", position)
		"attend":
			wait -= dt
			if wait < 0: snd.play("porte", position); _next()
		"part": v = move_toward(v, 13.0, dt * 2.2); if not riding and position.distance_to(p) > 130: gone = true
	position.z += v * dt * dir; _put()
	snd.bus_l = maxf(0, 1 - position.distance_to(p) / 45.0) * .5
func _next() -> void:
	if not riding: state = "part"; return
	var j := w.gen.index(w.gen.line_x(line, stop_z) + 1, stop_z).y + int(dir)
	if w.gen.cell(Vector2i(line, j)).kind[0] == 0: dir = -dir; j += int(dir) * 2
	stop_z = stop_of(w.gen, line, j); state = "arrive"; v = .5; set_meta("run", true)
func door() -> Vector3: return global_transform * Vector3(-1.9 * 1.0, .1, 2.4)
