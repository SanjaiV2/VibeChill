class_name WorldGen
## Tout le relief vient d'ici : une fonction pure du seed et de la position.
var seed_text := ""
var hills := FastNoiseLite.new()
var bumps := FastNoiseLite.new()
var woods := FastNoiseLite.new()
func _init(code: String) -> void:
	seed_text = code
	hills.seed = hash(code); hills.frequency = .0062; hills.fractal_octaves = 3; hills.fractal_gain = .35
	bumps.seed = hash(code) + 1; bumps.frequency = .035; bumps.fractal_octaves = 2
	woods.seed = hash(code) + 2; woods.frequency = .011
const GREENS := [Color(.17, .42, .10), Color(.25, .50, .10), Color(.10, .33, .10), Color(.36, .54, .10)]
func things(k: Vector2i) -> Dictionary:
	var o := {}; var r := RandomNumberGenerator.new(); r.seed = hash([seed_text, k])
	var put := func(n: String, p: Vector2, s: float, c: Color) -> void:
		if not o.has(n): o[n] = []
		var l := Vector2(p.x - k.x * Chunk.SIZE, p.y - k.y * Chunk.SIZE)
		o[n].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(.9, 1.12), s)), Vector3(l.x, sample(p.x, p.y).x, l.y))); o[n].append(c)
	for i in 46:
		var p := Vector2(k.x + r.randf(), k.y + r.randf()) * Chunk.SIZE; var w := woods.get_noise_2d(p.x, p.y); var s := sample(p.x, p.y)
		if s.z < 3.5 or p.length() < 26: continue
		var c: Color = GREENS[r.randi() % 4]
		if w > .22: put.call(("cedar%d" % (r.randi() % 2)) if r.randf() < .45 else "broad%d" % (r.randi() % 3), p, r.randf_range(.9, 1.5), c)
		elif w > .05 and r.randf() < .35: put.call("bush%d" % (r.randi() % 2), p, r.randf_range(.8, 1.7), c.lightened(.05))
		elif r.randf() < .012: put.call("broad%d" % (r.randi() % 3), p, r.randf_range(1.0, 1.5), c)
	if k == Vector2i(0, -1): put.call("giant0", Vector2(9.0, -9.5), 1.0, Color(.23, .48, .10))
	return o
# x = hauteur, y = herbe, z = distance au chemin, w = matière
func sample(x: float, z: float) -> Vector4:
	var h := hills.get_noise_2d(x, z) * 20.0 + 7.0
	h += 9.0 * exp(-(x * x + z * z) / 2600.0)
	h += bumps.get_noise_2d(x, z) * .55
	var path := absf(z - 7.0 * sin(x * .045) - 3.0 * sin(x * .11))
	h -= .12 * smoothstep(1.5, .3, path)
	return Vector4(h, smoothstep(.45, 1.25, path), path, 0)
