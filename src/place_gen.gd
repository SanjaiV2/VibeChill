class_name PlaceGen
## Meuble une case : maisons, arbres, ponts, lampes, habitants... Tourne sur un fil séparé, ne touche pas à la scène.
class Data:
	var cell: WorldGen.Cell
	var inst := {}; var boxes := []; var feet := []; var lamps := []; var decks := []; var rice := []; var wires := PackedVector3Array()
	var things := []; var people := []; var animals := []; var river := PackedVector3Array(); var puddles := []
static var meta := {}
var g: WorldGen; var c: WorldGen.Cell; var d := Data.new(); var r := RandomNumberGenerator.new(); var taken := []
const ROOFS := [Color("46607e"), Color("5a5f66"), Color("8a4a3c"), Color("3f5c58"), Color("57506e"), Color("6b5a4a"), Color("3d6a86"), Color("a0604a")]
const GREENS := [Color(.17, .42, .10), Color(.25, .50, .10), Color(.10, .33, .10), Color(.36, .54, .10)]

static func make(gen: WorldGen, k: Vector2i) -> Data:
	var p := PlaceGen.new(); p.g = gen; p.c = gen.cell(k); p.d.cell = p.c; p.r.seed = hash([gen.code, k.x, k.y])
	if p.c.secret in ["esprit", "chats"]: p.taken.append([p.c.c + Vector2(17, -13), 6.0])
	p.roads(); p.call(p.c.type); p.secret(); p.puddles(); return p.d

func h(x: float, z: float) -> float: return g.sample(x, z).x
func inside(v: Vector2, m := 6.0) -> bool:
	return v.x - g.line_x(c.i, v.y) > m and g.line_x(c.i + 1, v.y) - v.x > m and v.y - g.line_z(c.j, v.x) > m and g.line_z(c.j + 1, v.x) - v.y > m
func is_free(v: Vector2, rad: float) -> bool:
	for t in taken: if (t[0] as Vector2).distance_to(v) < t[1] + rad: return false
	return true
static func loc(x: float, z: float, ry: float, lx: float, lz: float) -> Vector2: return Vector2(x + lx * cos(ry) + lz * sin(ry), z - lx * sin(ry) + lz * cos(ry))

func put(m: String, x: float, z: float, ry := 0.0, s := 1.0, tint := Color(0, 0, 0, 0), y = null, solid := true) -> Vector3:
	var yy: float = h(x, z) if y == null else y
	if not d.inst.has(m): d.inst[m] = []
	var col := tint; col.a = r.randf()
	d.inst[m].append(Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, yy, z))); d.inst[m].append(col)
	var mt: Dictionary = meta.get(m, {})
	for b in mt.get("boxes", []):
		if solid: d.boxes.append([loc(x, z, ry, b[0] * s, -b[1] * s), ry, b[2] * s, b[3] * s, yy + b[4] * s])
	for l in mt.get("lamps", []): var q := loc(x, z, ry, l[0] * s, -l[1] * s); if m != "toro" or tint.r > .5: d.lamps.append([Vector3(q.x, yy + l[2] * s, q.y), int(l[3])])
	return Vector3(x, yy, z)
func tree(kind: String, v: Vector2, s: float, col = null, solid := true) -> void:
	var y := h(v.x, v.y); var n: String = kind + str(r.randi() % {"broad": 3, "cedar": 2, "pine": 2, "bush": 2, "giant": 1}[kind])
	if not d.inst.has(n): d.inst[n] = []
	var cc: Color = GREENS[r.randi() % 4] if col == null else col
	if kind == "pine": cc = Color(.10, .34, .14)
	if kind == "cedar" and col == null: cc = GREENS[r.randi() % 3]
	d.inst[n].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(.92, 1.12), s)), Vector3(v.x, y, v.y))); d.inst[n].append(cc.lightened(r.randf() * .06))
	if kind != "bush" and solid: d.boxes.append([v, 0.0, .28 * s if kind != "giant" else 1.0, .28 * s if kind != "giant" else 1.0, y + 5.0])
func house(m: String, x: float, z: float, ry: float, tint = null) -> void:
	var t: Color = ROOFS[r.randi() % ROOFS.size()] if tint == null else tint; var w: float = meta[m].w; var dp: float = meta[m].d
	put(m, x, z, ry, 1.0, t.srgb_to_linear()); d.feet.append([Vector2(x, z), ry, w * .5 + .35, dp * .5 + .35]); taken.append([Vector2(x, z), maxf(w, dp) * .6])
	var rf: Array = meta[m].roof if meta[m].has("roof") else []
	if rf.size() and m != "shrine": var q := loc(x, z, ry, w * .5 + .5, .4); d.things.append({"k": "roof", "p": Vector3(q.x, h(q.x, q.y), q.y), "top": Vector3(x, h(x, z) + rf[2] - .10, z), "ry": ry})
func thing(k: String, p: Vector3, ry := 0.0, extra := {}) -> void: var t := {"k": k, "p": p, "ry": ry}; t.merge(extra); d.things.append(t)
func bench(x: float, z: float, ry: float) -> void: thing("bench", put("bench", x, z, ry), ry); d.feet.append([Vector2(x, z), ry, .9, .5])
func vending(x: float, z: float, ry: float) -> void:
	var t: Color = [Color("c8432f"), Color("f4f2ea"), Color("2f6ac0"), Color("3f8a6a")][r.randi() % 4]; thing("vending", put("vending", x, z, ry, 1.0, t.srgb_to_linear()), ry); d.feet.append([Vector2(x, z), ry, .7, .7])
func toro(x: float, z: float, lit := -1.0) -> void:
	var on := r.randf() < (.35 if lit < 0 else lit); var p := put("toro", x, z, r.randi() % 4 * PI * .5, 1.0, Color(1.0 if on else 0.0, 0, 0)); thing("toro", p, 0, {"i": d.inst.toro.size() / 2 - 1, "on": on})
func cat(x: float, z: float) -> void: d.animals.append({"k": "cat", "p": Vector2(x, z), "v": r.randi() % 5})

func roads() -> void:
	for side in [0, 2]:
		if c.kind[side] == 0: continue
		# poteaux et fils
		if c.kind[side] == 2:
			var prev := []; var n := 5
			for k in n + 1:
				var p := g.roadside(c, side, k * R() / n, 3.75 if k < n else 3.75); var v := Vector2(p.x, p.y); var y := h(v.x, v.y)
				if side == 2 and c.river and absf(p.x - g.river_x(c.i, p.y)) < 8: p.x += 9; v = Vector2(p.x, p.y); y = h(v.x, v.y)
				if k < n: put("pole", v.x, v.y, p.z + PI * .5, 1.0)
				var pts := []
				for o in [[-.7, 7.0], [.7, 7.0], [-.3, 6.4], [.3, 6.4]]: var q := loc(v.x, v.y, p.z, 0, o[0]); pts.append(Vector3(q.x, y + o[1], q.y))
				if prev.size():
					for w in 4:
						for s in 8:
							for t in [s / 8.0, (s + 1) / 8.0]: d.wires.append((prev[w] as Vector3).lerp(pts[w], t) - Vector3(0, .9 * 4 * t * (1 - t), 0))
				prev = pts
			var gap := 15.0 if c.type == "village" else 37.0; var a := 9.0
			while a < 145:
				var p := g.roadside(c, side, a, 3.55); a += gap
				if not (c.river and side == 2 and absf(p.x - g.river_x(c.i, p.y)) < 8): put("lamp", p.x, p.y, p.z)
	# pont là où la route croise la rivière
	if c.river and c.kind[2] > 0:
		var x := (c.i + .5) * R(); var z := 0.0
		for k in 12: z = g.line_z(c.j, x); x = lerpf(x, g.river_x(c.i, z), .8)
		var gg := g.line_z(c.j, x + .5) - g.line_z(c.j, x - .5); var ry := -atan(gg); var y := g.base(x, z); var big: bool = c.kind[2] == 2; var m := "bridge" if big else "bridge_s"
		var a := g.base(x - 8, g.line_z(c.j, x - 8)); var b := g.base(x + 8, g.line_z(c.j, x + 8)); y = maxf(a, b) + .02
		put(m, x, z, ry, 1.0, Color(0, 0, 0), y); var bm: Array = meta[m].bridge; d.decks.append([Vector2(x, z), ry, bm[0] * .5, bm[1] * .5 - .25, y, bm[2]]); d.boxes.append_array([[loc(x, z, ry, 0, bm[1] * .5 - .05), ry, bm[0] * .5, .1, y + 1.6], [loc(x, z, ry, 0, -bm[1] * .5 + .05), ry, bm[0] * .5, .1, y + 1.6]])
		thing("eau", Vector3(x, y + bm[2], z), 0, {"r": 2.2})
	if c.kind[0] == 2 and (c.i == 0 or g.rnd(c.i, c.j, 51) < .45) and c.type != "sea" or (c.i == 0 and c.j == 0):
		var p := g.roadside(c, 0, 46.0, 4.9); var v := put("busstop", p.x, p.y, p.z); thing("bus", v, p.z, {"line": c.i}); d.feet.append([Vector2(p.x, p.y), p.z, 2.4, 1.6]); taken.append([Vector2(p.x, p.y), 3.0])
	if c.river: # surface de la rivière
		var z0 := g.cross(c.i, c.j).y - 14; var z1 := g.cross(c.i, c.j + 1).y + 14
		for k in 61:
			var z := lerpf(z0, z1, k / 60.0); var x := g.river_x(c.i, z); var w := g.river_w(c.i, z)
			if c.type == "sea": var e := g.sample(x - 8, z); w = lerpf(w, -.25, smoothstep(0.0, 16.0, _sea_d(x, z)))
			d.river.append(Vector3(x, w, z))
func R() -> float: return WorldGen.R
func _sea_d(x: float, z: float) -> float:
	var a := 99.0 if c.sea[2] else z - g.line_z(c.j, x); var b := 99.0 if c.sea[3] else g.line_z(c.j + 1, x) - z; return minf(a, b)

func village() -> void:
	var az := func(x: float) -> float: return g.alley_z(c, x)
	var homes := []
	# le long des routes
	for side in 4:
		if c.kind[side] == 0: continue
		var t := 9.0
		while t < 141.0:
			var shop := r.randf() < (.30 if side < 2 else .12); var m: String = "shop%d" % (r.randi() % 4) if shop else "house%d" % (r.randi() % 5); var w: float = meta[m].w + r.randf_range(1.5, 2.6)
			var p := g.roadside(c, side, t + w * .5, 5.1 + meta[m].d * .5); var v := Vector2(p.x, p.y); t += w
			if t > 146 or (side < 2 and absf(v.y - az.call(v.x)) < 3.6 + w * .5) or (side > 1 and (t - w < 12 or t > 138)) or not is_free(v, w * .52): continue
			if g.dir_of(side) == Vector2(g.sea_dir) and r.randf() < .55 and c.i == 0 and c.j == 0: # vue sur la mer
				if r.randf() < .5: var q := g.roadside(c, side, t - w * .5, 5.0); bench(q.x, q.y, q.z)
				else: tree("pine", v, r.randf_range(.9, 1.2))
				continue
			if r.randf() < .17:
				var q := g.roadside(c, side, t - w * .5, 5.4); var k := r.randi() % 3
				if k == 0: vending(q.x, q.y, q.z); var b := g.roadside(c, side, t - w * .5 + 1.9, 5.4); bench(b.x, b.y, b.z)
				elif k == 1: tree("broad", v, r.randf_range(.9, 1.3), g.accent if r.randf() < .6 else null); put("wall", q.x, q.y, q.z)
				else: put("laundry", v.x, v.y, p.z); put("fence", q.x, q.y, q.z); put("pots", q.x + .4, q.y + .6, p.z)
				taken.append([v, 3.0]); continue
			house(m, v.x, v.y, p.z); homes.append([m, v, p.z]); _front(m, v, p.z)
	# la ruelle, ses lanternes suspendues
	var x := g.line_x(c.i, c.c.y) + 17.0; var xe := g.line_x(c.i + 1, c.c.y) - 17.0; var k := 0
	while x < xe:
		var z: float = az.call(x); put("string", x, z, PI * .5 + atan(-(az.call(x + 1) - z)), .62); k += 1; x += 13.0
	for s in [-1.0, 1.0]:
		x = g.line_x(c.i, c.c.y) + 15.0
		while x < xe:
			var shop := r.randf() < .38; var m: String = "shop%d" % (r.randi() % 4) if shop else "house%d" % (r.randi() % 5); var w: float = meta[m].w + r.randf_range(1.2, 2.4)
			var cx := x + w * .5; var v := Vector2(cx, az.call(cx) + s * (3.5 + meta[m].d * .5)); var ry: float = atan2(-(az.call(cx + 1) - az.call(cx)) * -s, -s); x += w
			if absf(cx - c.c.x) < 6 and s > 0: # petite place
				tree("broad", v, 1.7, g.accent); bench(cx - 3, v.y - 1.6, PI if s > 0 else 0.0); vending(cx + 3.2, v.y - 1.8, PI if s > 0 else 0.0); toro(cx + 1.6, v.y - 2.4, 1.0); taken.append([v, 4.0]); cat(cx - 1.2, v.y - 3.0); continue
			if not is_free(v, w * .5): continue
			house(m, v.x, v.y, ry); homes.append([m, v, ry]); _front(m, v, ry)
	# jardins derrière
	for n in 60:
		var v := Vector2(r.randf_range(-62, 62), r.randf_range(-62, 62)) + c.c
		if not inside(v, 14) or not is_free(v, 2.6) or absf(v.y - az.call(v.x)) < 8: continue
		if n % 3 == 0: tree("broad", v, r.randf_range(.8, 1.25), g.accent if r.randf() < .35 else null)
		elif n % 7 == 1: put("laundry", v.x, v.y, r.randf() * TAU)
		else: tree("bush", v, r.randf_range(.8, 1.4), Color(.42, .46, .85) if r.randf() < .3 else null)
		taken.append([v, 2.2])
	var pw := c.c + Vector2(r.randf_range(-20, 20), -24)
	if is_free(pw, 2): thing("puits", put("well", pw.x, pw.y))
	# habitants : quelques-uns seulement
	var elders := ["papi", "mamie"]
	for q in homes:
		if d.people.size() >= 6: break
		var m: String = q[0]; var v: Vector2 = q[1]; var ry: float = q[2]; var door := loc(v.x, v.y, ry, -1.4, meta[m].d * .5 + 1.0)
		if m.begins_with("shop") and r.randf() < .75: d.people.append({"role": "marchand", "shop": m, "home": door, "work": loc(v.x, v.y, ry, .6, meta[m].d * .5 + .75), "ry": ry})
		elif elders.size() and r.randf() < .35: d.people.append({"role": elders.pop_front(), "home": door, "work": loc(v.x, v.y, ry, 1.5, meta[m].d * .5 + .85), "ry": ry})
	var sq := Vector2(c.c.x, az.call(c.c.x))
	d.people.append({"role": "enfant", "home": sq + Vector2(-9, 0), "work": sq + Vector2(-2.5, .6), "ry": 0.0}); d.people.append({"role": "fille", "home": sq + Vector2(9, 0), "work": sq + Vector2(2.5, -.6), "ry": 0.0})
	thing("ballon", Vector3(sq.x, c.H + .1, sq.y)); var ip := g.roadside(c, 0, 62, 4.0); d.people.append({"role": "glacier", "home": Vector2(ip.x, ip.y), "work": Vector2(ip.x, ip.y), "ry": ip.z})
	for n in 3: if homes.size(): var q = homes[r.randi() % homes.size()]; var v := loc(q[1].x, q[1].y, q[2], r.randf_range(-2, 2), meta[q[0]].d * .5 + 1.2); cat(v.x, v.y)
func _front(m: String, v: Vector2, ry: float) -> void:
	var w: float = meta[m].w; var f: float = meta[m].d * .5
	if m.begins_with("shop"):
		if m == "shop1": for s in [-1.2, 1.0]: var q := loc(v.x, v.y, ry, s, f + 1.05); put("crates", q.x, q.y, ry)
		if m == "shop2": for s in [-1.4, 1.2]: var q := loc(v.x, v.y, ry, s, f + 1.0); put("bike", q.x, q.y, ry + .15)
		var q := loc(v.x, v.y, ry, -.5, f + 1.3); thing("boutique", Vector3(q.x, h(q.x, q.y), q.y), ry, {"shop": m})
	for n in 2: if r.randf() < .6: var q := loc(v.x, v.y, ry, w * .5 * (1 if n else -1) - (.5 if n else -.5), f + .55); put("pots", q.x, q.y, ry + r.randf_range(-.3, .3))
	if r.randf() < .12 and not m.begins_with("shop"): var q := loc(v.x, v.y, ry, w * .5 - .8, f + .9); put("bike", q.x, q.y, ry + .1)

func paddy() -> void:
	var gold := g.rnd(c.i, c.j, 61) < .35; var greens := [Color("8fc44a"), Color("a6cf52"), Color("79b84a")]
	for a in 3: for b in 3:
		var v := c.c + Vector2(a - 1, b - 1) * WorldGen.PLOT
		if a + b * 3 == c.yard: _farm(v); continue
		d.rice.append([Vector3(v.x, c.H - .30, v.y), Color("dcb84e") if gold and r.randf() < .6 else greens[r.randi() % 3]])
		if r.randf() < .3: put("scarecrow", v.x + r.randf_range(-8, 8), v.y + r.randf_range(-8, 8), r.randf() * TAU)
	thing("eau", Vector3(c.c.x + 15, c.H, c.c.y + 15), 0, {"r": 3.0}); thing("lucioles", Vector3(c.c.x, c.H, c.c.y), 0, {"r": 40.0})
	_edge_trees(12, "broad")
func _farm(v: Vector2) -> void:
	var to := (c.c - v).normalized(); var ry := 0.0 if to.y > 0 else PI
	house("farm", v.x, v.y - to.y * 5, ry, Color("8b7350")); var q := v + Vector2(9, to.y * 3); put("tractor", q.x, q.y, ry + .5); put("hay", v.x - 10, v.y + to.y * 4, .4); put("hay", v.x - 11, v.y + to.y * 1.5, 1.2); put("laundry", v.x - 6, v.y + to.y * 5, .2)
	tree("broad", v + Vector2(11, -to.y * 8), 1.3); tree("bush", v + Vector2(-11, -to.y * 7), 1.2)
	d.people.append({"role": "fermier", "home": v + Vector2(-2, to.y * .2), "work": c.c + Vector2(4, 4), "ry": ry}); d.people.append({"role": "fermiere", "home": v + Vector2(0, to.y * .4), "work": c.c + Vector2(-5, 6), "ry": ry})
	for n in 5: d.animals.append({"k": "hen", "p": v + Vector2(r.randf_range(-4, 6), to.y * r.randf_range(2, 7)), "v": r.randi() % 3})
	thing("grain", Vector3(v.x + 1, h(v.x + 1, v.y + to.y * 5), v.y + to.y * 5)); cat(v.x + 4, v.y + to.y)
func _edge_trees(n: int, kind: String) -> void:
	for k in n:
		var p := g.roadside(c, r.randi() % 4, r.randf_range(10, 140), r.randf_range(7, 13)); var v := Vector2(p.x, p.y)
		if c.type == "paddy" and g.plot(c, v.x, v.y).x >= 0 or not is_free(v, 2.5) or (c.river and absf(v.x - g.river_x(c.i, v.y)) < 7): continue
		tree(kind if r.randf() < .6 else "bush", v, r.randf_range(.8, 1.3), g.accent if r.randf() < .15 else null); taken.append([v, 2.5])
func _wood(n: int, m: float, cedar: float, sz := 1.0, keep := Callable()) -> void:
	for k in n:
		var v := g.point(c.i, c.j, r.randf(), r.randf())
		if not inside(v, m) or not is_free(v, 1.5) or (keep.is_valid() and not keep.call(v)): continue
		var q := r.randf()
		if q < .22: tree("bush", v, r.randf_range(.8, 1.5))
		elif q < .22 + cedar: tree("cedar", v, r.randf_range(.9, 1.5) * sz)
		else: tree("broad", v, r.randf_range(1.0, 1.6) * sz, g.accent if r.randf() < .07 else null)
		taken.append([v, 1.6])
func forest() -> void:
	_wood(210, 8, .42, 1.15, func(v: Vector2) -> bool: return absf(v.y - g.alley_z(c, v.x)) > 2.6)
	for k in 5: var x := c.c.x - 50 + k * 24; var z := g.alley_z(c, x); toro(x, z + 1.8, .25)
	var jx := c.c.x + 8; var jz := g.alley_z(c, jx) - 2.0; for n in 3: thing("jizo", put("jizo", jx + n * .62, jz, 0.0)); d.feet.append([Vector2(jx + .6, jz), 0.0, 1.4, .5])
	put("torii_s", c.c.x - 24, g.alley_z(c, c.c.x - 24), PI * .5); for n in 14: var v := g.point(c.i, c.j, r.randf(), r.randf()); if inside(v, 9): put("rock%d" % (r.randi() % 3), v.x, v.y, r.randf() * TAU, r.randf_range(.6, 1.3))
	thing("lucioles", Vector3(c.c.x, h(c.c.x, c.c.y), c.c.y), 0, {"r": 30.0})
func hill() -> void:
	var best := c.c; var bh := -99.0
	for a in range(-3, 4): for b in range(-3, 4): var v := c.c + Vector2(a, b) * 6; if h(v.x, v.y) > bh: bh = h(v.x, v.y); best = v
	tree("giant", best, 1.0, g.accent if g.accent_kind != "ete" and g.rnd(c.i, c.j, 71) < .5 else null); taken.append([best, 9]); var f := g.dir_of(c.face); var b2 := best + Vector2(g.sea_dir) * 5.5; bench(b2.x, b2.y, atan2(g.sea_dir.x, g.sea_dir.y))
	_wood(34, 9, .15, 1.0, func(v: Vector2) -> bool: return v.distance_to(best) > 24 and absf(g._along(c, v.x, v.y)) > 3); for n in 10: var v := g.point(c.i, c.j, r.randf(), r.randf()); if inside(v, 9) and is_free(v, 1.5): put("rock%d" % (r.randi() % 3), v.x, v.y, r.randf() * TAU, r.randf_range(.6, 1.4))
	if r.randf() < .6: var v := best - f * 14.0; cat(v.x, v.y)
func pasture() -> void:
	var v := c.c + Vector2(-24, -20); house("barn", v.x, v.y, .5, Color("6b6f76")); put("hay", v.x + 8, v.y + 3, .3); put("hay", v.x + 9.5, v.y + 5, 1.0); put("hay", v.x + 8.4, v.y + 4, .6, .9, Color(0, 0, 0), h(v.x + 8, v.y + 3) + 1.35)
	var n := 40
	for k in n:
		var a := TAU * k / n; var q := c.c + Vector2(cos(a) * 37, sin(a) * 33) + Vector2(8, 6)
		if k == 30 or k == 31 or not inside(q, 7) or not is_free(q, 2): continue
		if k % 9 != 4: put("fence", q.x, q.y, -atan2(cos(a) * 33, -sin(a) * 37), 1.0)
	for k in 4: d.animals.append({"k": "cow", "p": c.c + Vector2(r.randf_range(-12, 28), r.randf_range(-14, 24)), "v": k % 3, "home": v + Vector2(6, 9)})
	for k in 3: d.animals.append({"k": "goat", "p": c.c + Vector2(r.randf_range(-10, 22), r.randf_range(-10, 20)), "v": k, "home": v + Vector2(3, 10)})
	for k in 4: d.animals.append({"k": "hen", "p": v + Vector2(r.randf_range(0, 8), r.randf_range(6, 11)), "v": k % 3})
	d.people.append({"role": "eleveur", "home": v + Vector2(3, 5), "work": c.c + Vector2(6, 4), "ry": .5}); thing("grain", Vector3(v.x + 4, h(v.x + 4, v.y + 8), v.y + 8)); _wood(40, 7, .1, 1.0, func(q: Vector2) -> bool: return q.distance_to(c.c) > 52)
func flowers() -> void: _wood(16, 9, .1); var v := c.c; bench(v.x, v.y, c.ph); tree("broad", v + Vector2(2.5, -1.5), 1.6, g.accent); thing("lucioles", Vector3(v.x, h(v.x, v.y), v.y), 0, {"r": 30.0})
func pond() -> void:
	var a := c.ph; var dir := Vector2(cos(a), sin(a)); var v := c.c + dir * 26; var y := c.H - .55
	put("pier", v.x, v.y, atan2(dir.x, dir.y), 1.0, Color(0, 0, 0), y - .12); d.decks.append([v, atan2(dir.x, dir.y), 1.05, 5.0, y + .42, 0.0]); var e := c.c + dir * 21.6; thing("eau", Vector3(e.x, y + .4, e.y), 0, {"r": 1.8}); put("boat", v.x - dir.y * 2.6 - dir.x * 3, v.y + dir.x * 2.6 - dir.y * 3, a, 1.0, Color(0, 0, 0), y - .05)
	for k in 7:
		var b := a + .7 + k * .8; var q := c.c + Vector2(cos(b), sin(b)) * 41.5
		if k % 3 == 0: bench(q.x, q.y, atan2(-cos(b), -sin(b)))
		else: thing("eau", Vector3(c.c.x + cos(b) * 35.0, y, c.c.y + sin(b) * 35.0), 0, {"r": 2.6})
	_wood(90, 7, .2, 1.0, func(q: Vector2) -> bool: return g.pond_d(c, q.x, q.y) > 10); for k in 12: var b := k * .52; var q := c.c + Vector2(cos(b), sin(b)) * 33.5; put("rock%d" % (k % 3), q.x, q.y, b, .8)
	d.people.append({"role": "pecheur", "home": c.c + dir * 40, "work": c.c + dir * 21.7, "ry": atan2(-dir.x, -dir.y)}); thing("lucioles", Vector3(c.c.x, c.H, c.c.y), 0, {"r": 42.0}); cat(c.c.x + dir.x * 37 + 1, c.c.y + dir.y * 37)
func river() -> void:
	for k in 46:
		var z := c.c.y + r.randf_range(-66, 66); var s := 1.0 if r.randf() < .5 else -1.0; var v := Vector2(g.river_x(c.i, z) + s * r.randf_range(12, 44), z)
		if not inside(v, 7) or not is_free(v, 3): continue
		tree("broad" if r.randf() < .7 else "bush", v, r.randf_range(.9, 1.5), g.accent if g.accent_kind != "ete" and absf(v.x - g.river_x(c.i, z)) < 17 and r.randf() < .8 else null); taken.append([v, 3])
	for k in 16: var z := c.c.y + r.randf_range(-66, 66); var x := g.river_x(c.i, z) + (1 if k % 2 else -1) * r.randf_range(4.3, 5.6); put("rock%d" % (k % 3), x, z, r.randf() * TAU, r.randf_range(.5, 1.1))
	for k in 4: var z := c.c.y - 48 + k * 32; thing("eau", Vector3(g.river_x(c.i, z) + 4.6, g.river_w(c.i, z), z), 0, {"r": 2.6}); if k % 2: bench(g.river_x(c.i, z) + 11.4, z, -PI * .5)
	var pz := c.c.y + 10; d.people.append({"role": "pecheur", "home": Vector2(g.river_x(c.i, pz) + 14, pz), "work": Vector2(g.river_x(c.i, pz) + 5.2, pz), "ry": -PI * .5}); thing("lucioles", Vector3(g.river_x(c.i, pz), h(c.c.x, pz), pz), 0, {"r": 34.0})
func shrine() -> void:
	var f := g.dir_of(c.face); var ry := atan2(f.x, f.y); var y := h(c.c.x, c.c.y); var v := c.c - f * 3.5; put("shrine", v.x, v.y, ry); d.feet.append([v, ry, 3.6, 3.2]); taken.append([c.c, 10]); var b := c.c + f * 1.2; thing("cloche", Vector3(b.x, y, b.y), ry)
	# escalier et rangée de torii
	var q := 20.0; var last := y
	while q < 52:
		var p := c.c + f * q; var hh := h(p.x, p.y)
		if last - hh >= .17: put("step", p.x, p.y, ry, 1.0, Color(0, 0, 0), hh + .10, false); last = hh
		q += .12
	for k in 9: var p := c.c + f * (22 + k * 3.4); put("torii_s", p.x, p.y, ry, 1.22)
	var p2 := c.c + f * 58; put("torii", p2.x, p2.y, ry); var s := Vector2(-f.y, f.x)
	for k in 4: for t: float in [-1.0, 1.0]: var p: Vector2 = c.c + f * (12 + k * 15) + s * t * 2.9; toro(p.x, p.y, .4)
	var bb := c.c + s * 7 + f * 2; bench(bb.x, bb.y, atan2(-s.x, -s.y)); tree("broad", c.c - s * 8 + f * 3, 1.9, g.accent); taken.append([c.c - s * 8 + f * 3, 4]); cat(c.c.x + s.x * 3, c.c.y + s.y * 3)
	_wood(190, 8, .62, 1.2, func(w: Vector2) -> bool: return w.distance_to(c.c) > 13 and not (g._toward(c, w.x, w.y) > 0 and absf(g._along(c, w.x, w.y)) < 4.2))
func sea() -> void:
	for side in 4:
		if c.kind[side] == 0: continue
		for k in 5: var p := g.roadside(c, side, 16 + k * 29 + r.randf_range(-6, 6), 6.6); var v := Vector2(p.x, p.y); if is_free(v, 3) and not (c.river and absf(v.x - g.river_x(c.i, v.y)) < 9): tree("pine", v, r.randf_range(.9, 1.35)); taken.append([v, 3])
		var b := g.roadside(c, side, 58, 7.5); bench(b.x, b.y, b.z + PI)
		var a := 88.0; var p := g.roadside(c, side, a, 31); put("pier", p.x, p.y, p.z, 1.0, Color(0, 0, 0), .35); put("pier", g.roadside(c, side, a, 21.2).x, g.roadside(c, side, a, 21.2).y, p.z, 1.0, Color(0, 0, 0), .35)
		for o in [31.0, 21.2]: var w := g.roadside(c, side, a, o); d.decks.append([Vector2(w.x, w.y), p.z, 1.05, 5.0, .9, 0.0])
		var e := g.roadside(c, side, a, 35.4); thing("eau", Vector3(e.x, .9, e.y), 0, {"r": 1.8}); var bt := g.roadside(c, side, a + 3.2, 33); put("boat", bt.x, bt.y, p.z + .3, 1.2, Color(0, 0, 0), -.12); var s2 := g.roadside(c, side, a + 12, 17.5); put("boat", s2.x, s2.y, p.z + 1.2, 1.2)
		for k in 4: var w := g.roadside(c, side, 24 + k * 30, 23.5); thing("eau", Vector3(w.x, .3, w.y), 0, {"r": 3.4})
		for k in 7: var w := g.roadside(c, side, r.randf_range(8, 142), r.randf_range(20, 34)); put("rock%d" % (k % 3), w.x, w.y, r.randf() * TAU, r.randf_range(.7, 1.8))
		if d.people.is_empty(): d.people.append({"role": "pecheur", "home": Vector2(p.x, p.y), "work": Vector2(e.x, e.y), "ry": p.z + PI})
func secret() -> void:
	var v := c.c + Vector2(17, -13)
	match c.secret:
		"cabine": thing("cabine", put("phone", v.x, v.y, c.ph), c.ph); d.feet.append([v, c.ph, .8, .8])
		"pasteque": var w := c.c + Vector2(0, 0) if c.type != "paddy" else c.c + Vector2(15, 0); thing("pasteque", put("melon", w.x, w.y, 0.0))
		"torii": put("torii", c.c.x, c.c.y, atan2(-g.sea_dir.x, -g.sea_dir.y), 2.6, Color(0, 0, 0), -2.2); thing("torii_mer", Vector3(c.c.x, 0, c.c.y))
		"esprit": thing("esprit", Vector3(v.x, h(v.x, v.y), v.y))
		"chats": thing("chats", Vector3(v.x, h(v.x, v.y), v.y)); for k in 6: var a := k * TAU / 6; d.animals.append({"k": "cat", "p": v + Vector2(cos(a), sin(a)) * 2.0, "v": k % 5, "night": true})
		"baleine": thing("baleine", Vector3(c.c.x, h(c.c.x, c.c.y), c.c.y))
func puddles() -> void:
	for side in [0, 2]:
		if c.kind[side] == 0: continue
		for k in 13: var p := g.roadside(c, side, r.randf_range(6, 144), r.randf_range(-2.1, 2.1)); if not (c.river and side == 2 and absf(p.x - g.river_x(c.i, p.y)) < 9): d.puddles.append(Vector3(p.x, p.y, r.randf_range(.75, 1.5)))
	if c.type == "village": for k in 12: var x := c.c.x + r.randf_range(-58, 58); d.puddles.append(Vector3(x, g.alley_z(c, x) + r.randf_range(-1.4, 1.4), r.randf_range(.7, 1.3)))
