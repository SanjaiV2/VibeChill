class_name World extends Node3D
## Charge et décharge le monde autour du joueur, sur des fils séparés.
var gen: WorldGen
var lib := GrassLib.new()
var chunks := {}; var places := {}; var data := {}
var pending := {}; var done: Array = []; var lock := Mutex.new()
var radius := 6; var far_places := 330.0
var lamps: Array[OmniLight3D] = []
var sea := MeshInstance3D.new()
var night := 0.0
var _t := 0.0

func start(code: String, at: Vector3) -> void:
	if not gen or gen.code != code: gen = WorldGen.new(code)
	Place.load_lib(lib.trees)
	var pm := PlaneMesh.new(); pm.size = Vector2(3000, 3000); pm.subdivide_width = 8; pm.subdivide_depth = 8; sea.mesh = pm; sea.material_override = Place.water.mer; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sea)
	for i in 12: var l := OmniLight3D.new(); l.omni_range = 9; l.omni_attenuation = 1.2; l.light_color = Color(1, .70, .38); l.visible = false; add_child(l); lamps.append(l)
	var c := key_at(at); var jobs := []
	for z in range(-1, 2):
		for x in range(-1, 2): jobs.append(WorkerThreadPool.add_task(_chunk.bind(c + Vector2i(x, z)), true))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	while done.size(): _place_done(done.pop_front())
	stream(at)

func key_at(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / Chunk.SIZE), floori(p.z / Chunk.SIZE))
func place_data(k: Vector2i) -> PlaceGen.Data:
	lock.lock(); var d = data.get(k); lock.unlock()
	if d: return d
	d = PlaceGen.make(gen, k)
	lock.lock()
	if data.has(k): d = data[k]
	else: data[k] = d
	lock.unlock(); return d

func _chunk(k: Vector2i) -> void:
	var near := {}; var S := Chunk.SIZE
	for a in [-6.0, S * .5, S + 6]: for b in [-6.0, S * .5, S + 6]: near[gen.index(k.x * S + a, k.y * S + b)] = true
	var pl := []
	for q in near: pl.append(place_data(q))
	var d := Chunk.compute(gen, k, pl)
	lock.lock(); done.append(["c", k, d]); lock.unlock()
func _place(k: Vector2i) -> void:
	var d: PlaceGen.Data = place_data(k)
	lock.lock(); done.append(["p", k, d]); lock.unlock()

func stream(p: Vector3) -> void:
	var c := key_at(p); var want: Array = []
	for z in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var k := c + Vector2i(x, z); var l := Vector2(x, z).length()
			if l <= radius + .3 and not chunks.has(k) and not pending.has(["c", k]): want.append([l * Chunk.SIZE, "c", k])
	var i := gen.index(p.x, p.z); var pp := Vector2(p.x, p.z)
	for z in range(-3, 4):
		for x in range(-3, 4):
			var k := i + Vector2i(x, z); var l := maxf(0, (Vector2(k) + Vector2(.5, .5)).distance_to(pp / WorldGen.R) * WorldGen.R - 75)
			if l < far_places - 75 and not places.has(k) and not pending.has(["p", k]): want.append([l * .8, "p", k])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for w in want:
		if pending.size() >= 6: break
		pending[[w[1], w[2]]] = WorkerThreadPool.add_task((_chunk if w[1] == "c" else _place).bind(w[2]))
	for k in chunks.keys(): if Vector2(k - c).length() > radius + 1.8: chunks[k].queue_free(); chunks.erase(k)
	for k in places.keys():
		if (Vector2(k) + Vector2(.5, .5)).distance_to(pp / WorldGen.R) * WorldGen.R > far_places + 60: places[k].queue_free(); places.erase(k); place_removed.emit(k)
signal place_added(k: Vector2i, pl: Place)
signal place_removed(k: Vector2i)

func _place_done(r: Array) -> void:
	if r[0] == "c": var c := Chunk.new(); c.setup(r[1], r[2], lib); add_child(c); chunks[r[1]] = c
	else: var q := Place.new(); q.setup(r[2]); add_child(q); places[r[1]] = q; place_added.emit(r[1], q)

func tick(p: Vector3, dt: float) -> void:
	lock.lock(); var r = done.pop_front(); lock.unlock()
	if r:
		var id := [r[0], r[1]]; WorkerThreadPool.wait_for_task_completion(pending[id]); pending.erase(id); _place_done(r)
		if r[0] == "c": chunks[r[1]].update_grass(p, lib)
	sea.position = Vector3(snappedf(p.x, 40), 0, snappedf(p.z, 40))
	_t -= dt
	if r and pending.size() < 5: stream(p)
	if _t < 0:
		_t = .25; stream(p); _lights(p)
		for k in chunks: chunks[k].update_grass(p, lib)
	for l in lamps:
		var want: float = l.get_meta("e", 0.0) * smoothstep(.12, .55, night)
		l.light_energy = lerpf(l.light_energy, want, 1 - exp(-dt * 5)); l.visible = l.light_energy > .02

func _lights(p: Vector3) -> void:
	var near := []
	for k in places:
		for l in places[k].d.lamps: var q: float = l[0].distance_squared_to(p); if q < 1500: near.append([q, l])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var want := near.slice(0, lamps.size()).map(func(a): return a[1]); var free := []
	for l in lamps:
		if l.has_meta("l") and want.has(l.get_meta("l")): want.erase(l.get_meta("l"))
		else: free.append(l)
	for l in free:
		if want.size(): var w: Array = want.pop_front(); l.set_meta("l", w); l.position = w[0]; l.light_energy = 0; l.set_meta("e", [1.5, 1.5, 1.2][w[1]]); l.light_color = [Color(1, .70, .38), Color(1, .50, .30), Color(.80, .92, 1)][w[1]]
		else:
			l.set_meta("e", 0.0)
			if l.has_meta("l"): l.remove_meta("l")

func ground(x: float, z: float) -> float:
	var c = chunks.get(key_at(Vector3(x, 0, z))); return c.height(x, z) if c else gen.sample(x, z).x
func surface(x: float, z: float) -> Vector4: var c = chunks.get(key_at(Vector3(x, 0, z))); return c.surface(x, z) if c else gen.sample(x, z)
## Là où l'on pose le pied : terrain, pont ou ponton
func height(x: float, z: float, y := 1e9) -> float:
	var h := ground(x, z)
	for k in _around(x, z):
		for d in places[k].d.decks:
			var v := Vector2(x, z) - (d[0] as Vector2)
			if absf(v.x) > 11 or absf(v.y) > 11: continue
			var lx := v.x * cos(d[1]) - v.y * sin(d[1]); var lz := v.x * sin(d[1]) + v.y * cos(d[1])
			if absf(lx) < d[2] and absf(lz) < d[3]: var q: float = d[4] + d[5] * (1 - pow(lx / d[2], 2)); if q < y + 1.2: h = maxf(h, q)
	return h
func _around(x: float, z: float) -> Array:
	var i := gen.index(x, z); var o := []
	for a in range(-1, 2): for b in range(-1, 2): var k := i + Vector2i(a, b); if places.has(k): o.append(k)
	return o
func water(x: float, z: float) -> float:
	var i := gen.index(x, z); var c := gen.cell(i)
	if c.river and absf(x - gen.river_x(c.i, z)) < 6.5 and c.type != "sea": return gen.river_w(c.i, z)
	return 0.0 if c.type == "sea" else c.H - .55 if c.type == "pond" else c.H - .13 if c.type == "paddy" else -99.0
func boxes(x: float, z: float) -> Array:
	var o := []; var g := Vector2i(floori(x / 8), floori(z / 8))
	for k in _around(x, z): o.append_array(places[k].grid.get(g, []))
	return o
## Repousse un cercle hors des murs
var bus: Node3D
func _in_bus(p: Vector3, rad: float) -> bool: return bus != null and absf((bus.global_transform.affine_inverse() * p).x) < 1.2 + rad and absf((bus.global_transform.affine_inverse() * p).z) < 3.75 + rad and p.y < bus.position.y + 2.9
func collide(p: Vector3, rad: float) -> Vector3:
	if _in_bus(p, rad): var q := bus.global_transform.affine_inverse() * p; q.x = (1.21 + rad) * (1.0 if q.x > 0 else -1.0); var o := bus.global_transform * q; p.x = o.x; p.z = o.z
	for b in boxes(p.x, p.z):
		if p.y > b[4] - .25: continue
		var v := Vector2(p.x, p.z) - (b[0] as Vector2); var cs := cos(b[1]); var sn := sin(b[1]); var lx := v.x * cs - v.y * sn; var lz := v.x * sn + v.y * cs
		var ox: float = b[2] + rad - absf(lx); var oz: float = b[3] + rad - absf(lz)
		if ox <= 0 or oz <= 0: continue
		if ox < oz: lx = signf(lx) * (b[2] + rad)
		else: lz = signf(lz) * (b[3] + rad)
		p.x = b[0].x + lx * cs + lz * sn; p.z = b[0].y - lx * sn + lz * cs
	return p
func blocked(p: Vector3) -> bool:
	if _in_bus(p, .2): return true
	for b in boxes(p.x, p.z):
		if p.y > b[4]: continue
		var v := Vector2(p.x, p.z) - (b[0] as Vector2); if absf(v.x * cos(b[1]) - v.y * sin(b[1])) < b[2] + .15 and absf(v.x * sin(b[1]) + v.y * cos(b[1])) < b[3] + .15 and maxf(b[2], b[3]) > .6: return true
	return false
func _exit_tree() -> void:
	for k in pending: WorkerThreadPool.wait_for_task_completion(pending[k])
