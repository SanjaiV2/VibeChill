class_name World extends Node3D
## Charge et décharge les carrés de terrain autour du joueur, sur des fils séparés.
var gen: WorldGen
var lib := GrassLib.new()
var chunks := {}
var pending := {}
var done: Array = []
var lock := Mutex.new()
var radius := 7
var _t := 0.0

func start(code: String, at: Vector3) -> void:
	gen = WorldGen.new(code)
	var c := key_at(at)
	for z in range(-1, 2):
		for x in range(-1, 2): _add(c + Vector2i(x, z), Chunk.compute(gen, c + Vector2i(x, z)), gen.things(c + Vector2i(x, z)))
	stream(at)

func key_at(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / Chunk.SIZE), floori(p.z / Chunk.SIZE))

func _add(k: Vector2i, d: PackedFloat32Array, th: Dictionary) -> void:
	var c := Chunk.new(); c.setup(k, d, lib); c.scatter(th, lib); add_child(c); chunks[k] = c

func stream(p: Vector3) -> void:
	var c := key_at(p); var want: Array = []
	for z in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var k := c + Vector2i(x, z)
			if Vector2(x, z).length() <= radius + .3 and not chunks.has(k) and not pending.has(k): want.append(k)
	want.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	for k in want:
		if pending.size() >= 6: break
		pending[k] = WorkerThreadPool.add_task(_work.bind(k))
	for k in chunks.keys():
		if Vector2(k - c).length() > radius + 1.8: chunks[k].queue_free(); chunks.erase(k)

func _work(k: Vector2i) -> void:
	var d := Chunk.compute(gen, k); var th := gen.things(k)
	lock.lock(); done.append([k, d, th]); lock.unlock()

func tick(p: Vector3, dt: float) -> void:
	lock.lock(); var r = done.pop_front(); lock.unlock()
	if r:
		WorkerThreadPool.wait_for_task_completion(pending[r[0]]); pending.erase(r[0]); _add(r[0], r[1], r[2])
		chunks[r[0]].update_grass(p, lib)
	_t -= dt
	if _t < 0 or r:
		_t = .25; stream(p)
		for k in chunks: chunks[k].update_grass(p, lib)

func height(x: float, z: float) -> float:
	var c = chunks.get(key_at(Vector3(x, 0, z)))
	return c.height(x, z) if c else gen.sample(x, z).x

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - .4, z) - height(x + .4, z), .8, height(x, z - .4) - height(x, z + .4)).normalized()

func _exit_tree() -> void:
	for k in pending: WorkerThreadPool.wait_for_task_completion(pending[k])
