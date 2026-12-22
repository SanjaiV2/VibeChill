class_name WorldGen
## La carte. Une grille de routes ondulées ; entre les routes, chaque case (150 m) a son propre lieu.
## Fonctions pures du seed : deux joueurs avec le même code voient le même monde.
const R := 150.0
const PLOT := 30.0
class Cell:
	var i := 0; var j := 0; var type := ""
	var c := Vector2.ZERO; var H := 0.0
	var sea := [false, false, false, false]     # voisins gauche, droite, haut, bas
	var corner := [false, false, false, false]  # coins au sec
	var river := false; var yard := 0; var ph := 0.0; var face := 0; var secret := ""
	var kind := [2, 2, 2, 2]                    # route de chaque bord : 0 rien, 1 terre, 2 pavés
var code := ""; var sd := 0
var cont := FastNoiseLite.new(); var hilln := FastNoiseLite.new(); var bump := FastNoiseLite.new()
var sea_dir := Vector2i(0, 1); var river_col := 1; var accent := Color.WHITE; var accent_kind := ""
var fixed := {}; var secrets := {}
var cells := {}; var lock := Mutex.new()

func _init(s: String) -> void:
	code = s; sd = hash(s) & 0xffff
	cont.seed = hash(s); cont.frequency = .0019; cont.fractal_octaves = 2; cont.fractal_gain = .28
	hilln.seed = hash(s) + 1; hilln.frequency = .017; hilln.fractal_octaves = 3; hilln.fractal_gain = .4
	bump.seed = hash(s) + 2; bump.frequency = .10; bump.fractal_octaves = 1
	var r := RandomNumberGenerator.new(); r.seed = hash(s) + 9
	var acc := [["sakura", Color(.93, .55, .64)], ["momiji", Color(.86, .28, .12)], ["ginkgo", Color(.93, .68, .12)], ["ete", Color(.30, .56, .12)]]
	var pick: Array = acc[r.randi() % 4]; accent_kind = pick[0]; accent = pick[1]
	sea_dir = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][r.randi() % 4]
	# Autour du départ : un village au bord de la mer, une rivière, puis un peu de tout
	var side := Vector2i(sea_dir.y, sea_dir.x)
	fixed[Vector2i.ZERO] = "village"
	for k in range(-1, 2):
		fixed[sea_dir + side * k] = "sea"
	for k in range(-2, 3): for q in range(2, 5): fixed[sea_dir * q + side * k] = "sea"
	river_col = -sea_dir.x if sea_dir.x != 0 else (1 if r.randf() < .5 else -1)
	var near := []
	for a in range(-1, 2): for b in range(-1, 2): if not fixed.has(Vector2i(a, b)) and a != river_col: near.append(Vector2i(a, b))
	var kinds := ["paddy", "shrine", "hill"]
	for n in near.size(): fixed[near[n]] = kinds[n % 3]
	var ring := ["pasture", "pond", "forest", "hill", "flowers", "village", "paddy", "shrine"]; var n2 := r.randi() % 8
	for a in range(-2, 3): for b in range(-2, 3):
		var v := Vector2i(a, b)
		if maxi(absi(a), absi(b)) == 2 and not fixed.has(v) and not is_river(a): fixed[v] = ring[n2 % 8]; n2 += 1
	_secrets(r)

func _secrets(r: RandomNumberGenerator) -> void:
	var all := ["esprit", "baleine", "cabine", "chats", "torii", "pasteque"]; var want := {"esprit": ["forest", "shrine"], "torii": ["sea"], "pasteque": ["paddy", "pasture", "flowers"], "cabine": ["hill", "flowers", "forest", "pond"], "chats": ["shrine", "pond", "hill"], "baleine": ["hill", "flowers", "pasture"]}
	for n in 4:
		var k: String = all.pop_at(r.randi() % all.size())
		for t in 200:
			var rad := 1 + t / 30 + (1 if n > 1 else 0); var v := Vector2i(r.randi_range(-rad, rad), r.randi_range(-rad, rad))
			if not secrets.has(v) and type(v.x, v.y) in want[k]: secrets[v] = k; break

static func clean(s: String) -> String:
	var o := ""
	for ch in s.strip_edges().to_lower().replace("é", "e").replace("è", "e").replace("ê", "e").replace("à", "a").replace("ç", "c"): o += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "-"
	while o.contains("--"): o = o.replace("--", "-")
	return o.trim_prefix("-").trim_suffix("-").left(40)
func rnd(a: int, b: int, c := 0) -> float: return fposmod(sin(a * 127.1 + b * 311.7 + c * 74.7 + sd * .0137) * 43758.5453, 1.0)
func is_river(i: int) -> bool: return posmod(i - river_col, 5) == 0
func type(i: int, j: int) -> String:
	var f = fixed.get(Vector2i(i, j))
	if f: return f
	if cont.get_noise_2d((i + .5) * R, (j + .5) * R) < -.30: return "sea"
	if is_river(i): return "river"
	var p := rnd(i, j, 5)
	return "village" if p < .24 else "paddy" if p < .44 else "forest" if p < .60 else "hill" if p < .72 else "pasture" if p < .82 else "pond" if p < .89 else "shrine" if p < .94 else "flowers"
func line_x(i: int, z: float) -> float: return i * R + 9.0 * sin(z * .021 + rnd(i, 0, 1) * TAU) + 4.0 * sin(z * .043 + rnd(i, 1, 1) * TAU)
func line_z(j: int, x: float) -> float: return j * R + 9.0 * sin(x * .021 + rnd(j, 0, 2) * TAU) + 4.0 * sin(x * .043 + rnd(j, 1, 2) * TAU)
func river_x(i: int, z: float) -> float: return line_x(i, z) + R * .5 + 13.0 * sin(z * .018 + rnd(i, 2, 1) * TAU)
func base(x: float, z: float) -> float: return 1.7 + maxf(0.0, cont.get_noise_2d(x, z) + .12) * 8.0
func river_w(i: int, z: float) -> float: return base(river_x(i, z), z) - .95
func cross(i: int, j: int) -> Vector2:
	var x := i * R; var z := j * R
	for k in 7: x = line_x(i, z); z = line_z(j, x)
	return Vector2(x, z)
func point(i: int, j: int, s: float, t: float) -> Vector2:
	var x := (i + s) * R; var z := (j + t) * R
	for k in 6: x = lerpf(line_x(i, z), line_x(i + 1, z), s); z = lerpf(line_z(j, x), line_z(j + 1, x), t)
	return Vector2(x, z)
func index(x: float, z: float) -> Vector2i:
	var i := floori(x / R); var j := floori(z / R)
	while x < line_x(i, z): i -= 1
	while x >= line_x(i + 1, z): i += 1
	while z < line_z(j, x): j -= 1
	while z >= line_z(j + 1, x): j += 1
	return Vector2i(i, j)
func cell(k: Vector2i) -> Cell:
	lock.lock(); var c: Cell = cells.get(k); lock.unlock()
	if c: return c
	c = Cell.new(); c.i = k.x; c.j = k.y; c.type = type(k.x, k.y); c.c = point(k.x, k.y, .5, .5); c.H = base(c.c.x, c.c.y)
	var s := func(a: int, b: int) -> bool: return type(k.x + a, k.y + b) == "sea"
	c.sea = [s.call(-1, 0), s.call(1, 0), s.call(0, -1), s.call(0, 1)]
	for q in 4:
		var a := q & 1; var b := q >> 1
		c.corner[q] = not (s.call(a - 1, b - 1) and s.call(a, b - 1) and s.call(a - 1, b) and s.call(a, b))
	var me := c.type == "sea"
	for q in 4:
		var road: bool = not (me and c.sea[q]); var line := k.x + q if q < 2 else k.y + q - 2
		c.kind[q] = 0 if not road else 2 if line == 0 or line == 1 or rnd(line, 7, 3 + q / 2) < .4 or me else 1
	c.river = is_river(k.x); c.yard = [0, 2, 6, 8][int(rnd(k.x, k.y, 21) * 4)]; c.ph = rnd(k.x, k.y, 31) * TAU; c.face = int(rnd(k.x, k.y, 41) * 4); c.secret = secrets.get(k, "")
	lock.lock(); cells[k] = c; lock.unlock()
	return c

func pond_d(c: Cell, x: float, z: float) -> float:
	var a := atan2(z - c.c.y, x - c.c.x); return Vector2(x - c.c.x, z - c.c.y).length() - (30.0 + 5.0 * sin(a * 2 + c.ph) + 3.0 * sin(a * 3 + c.ph * 2))
func alley_z(c: Cell, x: float) -> float: return c.c.y + 5.0 * sin((x - c.c.x) * .035 + c.ph)
## Parcelle de rizière : (colonne, ligne, distance au bord, 1 si c'est la cour)
func plot(c: Cell, x: float, z: float) -> Vector4:
	var px := (x - c.c.x) / PLOT + 1.5; var pz := (z - c.c.y) / PLOT + 1.5
	if px < 0 or pz < 0 or px >= 3 or pz >= 3: return Vector4(-1, 0, 0, 0)
	var a := floorf(px); var b := floorf(pz)
	return Vector4(a, b, minf(minf(px - a, 1 - px + a), minf(pz - b, 1 - pz + b)) * PLOT, 1.0 if int(a + b * 3) == c.yard else 0.0)
func dir_of(face: int) -> Vector2: return [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)][face]

## x hauteur, y herbe, z pavés, w sable
func sample(x: float, z: float, c: Cell = null) -> Vector4:
	if not c: c = cell(index(x, z))
	var e0 := x - line_x(c.i, z); var e1 := line_x(c.i + 1, z) - x; var e2 := z - line_z(c.j, x); var e3 := line_z(c.j + 1, x) - z
	var d := maxf(0.0, minf(minf(e0, e1), minf(e2, e3)))
	var b := base(x, z); var h := b; var g := 1.0; var pave := 0.0; var sand := 0.0
	match c.type:
		"sea":
			var l := 1e9
			if not c.sea[0]: l = minf(l, e0)
			if not c.sea[1]: l = minf(l, e1)
			if not c.sea[2]: l = minf(l, e2)
			if not c.sea[3]: l = minf(l, e3)
			if c.corner[0]: l = minf(l, maxf(e0, e2))
			if c.corner[1]: l = minf(l, maxf(e1, e2))
			if c.corner[2]: l = minf(l, maxf(e0, e3))
			if c.corner[3]: l = minf(l, maxf(e1, e3))
			var k := smoothstep(6.0, 54.0, l); h = lerpf(b, -5.0, pow(k, 1.25)); sand = smoothstep(6.0, 9.5, l); g = 1.0 - sand
			if c.river: h = _carve(c, x, z, h, lerpf(river_w(c.i, z), -.4, smoothstep(0.0, 14.0, l)))
		"hill":
			h = b + smoothstep(7.0, 62.0, d) * (10.0 + 9.0 * hilln.get_noise_2d(x * .8, z * .8)) + bump.get_noise_2d(x, z) * .35 * smoothstep(5.0, 15.0, d)
			var t := absf(_along(c, x, z)); g = smoothstep(.5, 1.2, t) if _toward(c, x, z) > 0 else 1.0
		"forest":
			h = b + smoothstep(7.0, 50.0, d) * (3.0 + 6.0 * hilln.get_noise_2d(x, z)) + bump.get_noise_2d(x, z) * .4 * smoothstep(5.0, 15.0, d)
			g = smoothstep(.5, 1.2, absf(z - alley_z(c, x)))
		"pasture", "flowers": h = b + smoothstep(7.0, 50.0, d) * (1.8 + 3.0 * hilln.get_noise_2d(x * .7, z * .7))
		"shrine":
			var q := Vector2(x, z).distance_to(c.c); h = lerpf(b, c.H, smoothstep(7.0, 25.0, d)) + 8.0 * smoothstep(50.0, 20.0, q)
			pave = maxf(smoothstep(2.1, 1.5, absf(_along(c, x, z))) if _toward(c, x, z) > 0 else 0.0, smoothstep(9.5, 8.5, q)); g = 1.0 - pave
		"pond":
			h = lerpf(b, c.H, smoothstep(5.0, 16.0, d)); var q := pond_d(c, x, z); h -= 2.6 * smoothstep(3.0, -9.0, q); sand = smoothstep(2.2, .6, q); g = smoothstep(1.8, 4.5, q)
			g = minf(g, smoothstep(.5, 1.2, absf(q - 7.5)))
		"paddy":
			h = lerpf(b, c.H, smoothstep(5.0, 16.0, d)); var p := plot(c, x, z)
			if p.x >= 0:
				if p.w > .5: g = 0.0
				elif p.z < .9: h = c.H + .16; g = .75
				else: h = c.H - .30; g = 0.0
		"river":
			h = b + smoothstep(7.0, 40.0, d) * .8 * hilln.get_noise_2d(x, z); var q := absf(x - river_x(c.i, z)); g = smoothstep(4.6, 6.4, q); g = minf(g, smoothstep(.5, 1.2, absf(q - 10.0))); sand = smoothstep(5.6, 4.6, q)
			h = _carve(c, x, z, h, river_w(c.i, z))
		"village":
			h = lerpf(b, c.H, smoothstep(5.0, 14.0, d)); pave = smoothstep(2.6, 2.1, absf(z - alley_z(c, x))); g = 1.0 - pave
			g = minf(g, smoothstep(.40, .58, hilln.get_noise_2d(x * 3.0, z * 3.0) + .55))
	# Routes
	for q in 4:
		if c.kind[q] == 0: continue
		var e := e0 if q == 0 else e1 if q == 1 else e2 if q == 2 else e3
		if e > 6.0: continue
		if c.river and q > 1 and absf(x - river_x(c.i, z)) < 5.6: continue
		if c.kind[q] == 2: pave = maxf(pave, smoothstep(3.3, 2.7, e)); g = minf(g, smoothstep(2.9, 3.9, e))
		else: g = minf(g, smoothstep(1.3, 2.2, e)); 
		sand *= smoothstep(3.0, 5.0, e)
	return Vector4(h, g, pave, sand)
func _carve(c: Cell, x: float, z: float, h: float, w: float) -> float: return lerpf(h, minf(h, w - 1.2), smoothstep(6.6, 2.4, absf(x - river_x(c.i, z))))
func _toward(c: Cell, x: float, z: float) -> float: return (Vector2(x, z) - c.c).dot(dir_of(c.face))
func _along(c: Cell, x: float, z: float) -> float:
	var v := Vector2(x, z) - c.c; var f := dir_of(c.face); return v.x * f.y - v.y * f.x + (2.5 * sin(v.dot(f) * .09 + c.ph) if c.type == "hill" else 0.0)
## Point au bord d'une route : [x, z, orientation vers la route]
func roadside(c: Cell, side: int, along: float, off: float) -> Vector3:
	if side < 2:
		var z := lerpf(cross(c.i, c.j).y, cross(c.i, c.j + 1).y, along / R); var s := -1.0 if side == 1 else 1.0
		var g := line_x(c.i + side, z + .5) - line_x(c.i + side, z - .5); var n := sqrt(1 + g * g)
		return Vector3(line_x(c.i + side, z) + s * off / n, z - s * off * g / n, atan2(-s / n, s * g / n))
	var x := lerpf(cross(c.i, c.j).x, cross(c.i + 1, c.j).x, along / R); var s := -1.0 if side == 3 else 1.0; var l := c.j + side - 2
	var g := line_z(l, x + .5) - line_z(l, x - .5); var n := sqrt(1 + g * g)
	return Vector3(x - s * off * g / n, line_z(l, x) + s * off / n, atan2(s * g / n, -s / n))
