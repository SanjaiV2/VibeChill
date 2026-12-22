class_name TreeLib
## Les arbres : un tronc courbe et des bouquets de feuilles posés sur des boules invisibles.
var meshes := {}
var far := {}
var bark := ShaderMaterial.new()
var leaves := ShaderMaterial.new()
var _r := RandomNumberGenerator.new()

func _init() -> void:
	bark.shader = load("res://shaders/toon.gdshader"); bark.set_shader_parameter("rim", .12)
	leaves.shader = load("res://shaders/leaves.gdshader")
	leaves.set_shader_parameter("tex", load("res://assets/leaves.png"))
	_r.seed = 99
	for v in 3: meshes["broad%d" % v] = _broad(v)
	for v in 2: meshes["cedar%d" % v] = _cedar()
	for v in 2: meshes["pine%d" % v] = _pine()
	for v in 2: meshes["bush%d" % v] = _bush()
	meshes["giant0"] = _giant()
	for n in meshes: far[n] = _simplify(meshes[n])

## Version lointaine : un bouquet sur quatre, plus gros.
func _simplify(m: ArrayMesh) -> ArrayMesh:
	var o := ArrayMesh.new(); var li := m.get_surface_count() - 1
	if li == 1: o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0)); o.surface_set_material(0, bark)
	var a := m.surface_get_arrays(li); var n: int = a[Mesh.ARRAY_VERTEX].size() / 4; var idx := PackedInt32Array(); var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in range(0, n, 4):
		for q in [0, 1, 2, 0, 2, 3]: idx.append(i * 4 + q)
		for q in 4: u2[i * 4 + q].y *= 1.75
	a[Mesh.ARRAY_INDEX] = idx; a[Mesh.ARRAY_TEX_UV2] = u2
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); o.surface_set_material(o.get_surface_count() - 1, leaves)
	return o

class Parts:
	var tv := PackedVector3Array(); var tn := PackedVector3Array(); var tc := PackedColorArray(); var ti := PackedInt32Array()
	var lv := PackedVector3Array(); var ln := PackedVector3Array(); var lu := PackedVector2Array(); var l2 := PackedVector2Array(); var l0 := PackedFloat32Array(); var li := PackedInt32Array()
	func limb(pts: Array, r0: float, r1: float, col: Color, seg := 8) -> void:
		var s := tv.size(); var n := pts.size()
		for i in n:
			var d: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized(); var x := d.cross(Vector3(.3, .1, 1)).normalized(); var z := x.cross(d)
			var k := i / float(n - 1); var r := lerpf(r0, r1, k) * (1.0 + .55 * exp(-k * 14.0))
			for j in seg:
				var a := TAU * j / seg; var o := x * cos(a) + z * sin(a)
				tv.append(pts[i] + o * r); tn.append(o); tc.append(col.darkened(.12 if j % 3 == 0 else 0.0))
		for i in n - 1:
			for j in seg:
				var a := s + i * seg + j; var b := s + i * seg + (j + 1) % seg
				for q in [a, b, a + seg, b, b + seg, a + seg]: ti.append(q)
	func card(p: Vector3, n: Vector3, size: float, id: float, needle: float, shade: float) -> void:
		var s := lv.size()
		for u in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			lv.append(p); ln.append(n); lu.append(u); l2.append(Vector2(id, size)); l0.append(needle); l0.append(shade)
		for q in [0, 1, 2, 0, 2, 3]: li.append(s + q)

func _blob(p: Parts, c: Vector3, r: Vector3, n: int, size: float, needle := 0.0, lo := 0.0, hi := 1.0) -> void:
	for i in n:
		var y := 1.0 - 2.0 * (i + .5) / n; var a := i * 2.39996 + _r.randf() * .5; var k := sqrt(1 - y * y)
		var d := Vector3(cos(a) * k, y, sin(a) * k)
		var q := c + d * r * _r.randf_range(.72, 1.0)
		p.card(q, (d + Vector3(0, .25, 0)).normalized(), size * _r.randf_range(.8, 1.2), _r.randf(), needle, clampf((q.y - lo) / (hi - lo), 0, 1) * .6 + (d.y * .5 + .5) * .4)

func _mesh(p: Parts) -> ArrayMesh:
	var m := ArrayMesh.new()
	if p.tv.size():
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p.tv; a[Mesh.ARRAY_NORMAL] = p.tn; a[Mesh.ARRAY_COLOR] = p.tc; a[Mesh.ARRAY_INDEX] = p.ti
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, bark)
	var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = p.lv; b[Mesh.ARRAY_NORMAL] = p.ln; b[Mesh.ARRAY_TEX_UV] = p.lu; b[Mesh.ARRAY_TEX_UV2] = p.l2; b[Mesh.ARRAY_CUSTOM0] = p.l0; b[Mesh.ARRAY_INDEX] = p.li
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.surface_set_material(m.get_surface_count() - 1, leaves)
	return m

const BARK := Color(.20, .115, .075)
func _broad(_v: int) -> ArrayMesh:
	var p := Parts.new(); var h := _r.randf_range(2.3, 2.9); var b := Vector3(_r.randf_range(-.3, .3), h, _r.randf_range(-.3, .3))
	p.limb([Vector3(0, -.4, 0), Vector3(.05, h * .35, 0), b * Vector3(.6, .7, .6), b], .23, .13, BARK)
	var n := 6
	for i in n:
		var a := TAU * i / n + _r.randf() * .6; var o := Vector3(cos(a) * 1.35, h + _r.randf_range(.35, 1.1), sin(a) * 1.35)
		p.limb([b * Vector3(.8, .85, .8), b.lerp(o, .5) + Vector3(0, -.12, 0), o], .09, .03, BARK, 5)
		_blob(p, o, Vector3(1.25, 1.0, 1.25) * _r.randf_range(.85, 1.1), 26, .62, 0, h - .6, h + 3.2)
	_blob(p, b + Vector3(0, 1.75, 0), Vector3(1.55, 1.25, 1.55), 40, .66, 0, h - .6, h + 3.2)
	return _mesh(p)
func _giant() -> ArrayMesh:
	var p := Parts.new(); var h := 6.0
	p.limb([Vector3(0, -.8, 0), Vector3(.2, 1.6, .1), Vector3(-.2, 3.6, 0), Vector3(.1, h, .2)], .95, .5, BARK, 12)
	for i in 5: var a := i * 1.256; p.limb([Vector3(cos(a) * 1.9, -.5, sin(a) * 1.9), Vector3(cos(a) * 1.0, .25, sin(a) * 1.0), Vector3(cos(a) * .4, 1.5, sin(a) * .4)], .16, .32, BARK, 6)
	for i in 11:
		var a := i * 2.4; var rr := 4.6 if i < 7 else 2.5; var o := Vector3(cos(a) * rr, h + (_r.randf_range(-.4, 1.0) if i < 7 else _r.randf_range(2.0, 3.0)), sin(a) * rr)
		p.limb([Vector3(0, h * .72, 0), Vector3(o.x * .5, lerpf(h * .8, o.y, .5) - .3, o.z * .5), o], .28, .07, BARK, 6)
		_blob(p, o, Vector3(2.5, 1.75, 2.5) * _r.randf_range(.9, 1.12), 52, .95, 0, h - 1.4, h + 6)
	_blob(p, Vector3(0, h + 3.8, 0), Vector3(3.2, 2.2, 3.2), 70, 1.0, 0, h - 1.4, h + 6)
	return _mesh(p)
func _cedar() -> ArrayMesh:
	var p := Parts.new(); var h := _r.randf_range(7.5, 9.5)
	p.limb([Vector3(0, -.4, 0), Vector3(0, h * .5, 0), Vector3(.05, h * .96, 0)], .24, .04, Color(.23, .12, .08))
	for i in 10:
		var t := i / 9.0; var r := lerpf(2.1, .30, pow(t, .8)); _blob(p, Vector3(0, lerpf(h * .20, h, t), 0), Vector3(r, .62, r), int(lerpf(24, 7, t)), lerpf(.80, .46, t), 1.0, 0, h)
	return _mesh(p)
func _pine() -> ArrayMesh:
	var p := Parts.new(); var h := _r.randf_range(4.2, 5.4); var k := _r.randf_range(.5, .9)
	var pts := [Vector3(0, -.4, 0), Vector3(k * .5, h * .3, .1), Vector3(-k * .3, h * .62, -.1), Vector3(k * .35, h, 0)]
	p.limb(pts, .24, .08, Color(.27, .14, .10))
	for i in 7:
		var t := .42 + i * .095; var a := i * 2.5; var c: Vector3 = pts[1].lerp(pts[2], clampf(t * 1.5 - .4, 0, 1)); c.y = h * t; var rr := lerpf(1.7, .3, (t - .42) / .57); var o := c + Vector3(cos(a) * rr, .15, sin(a) * rr)
		p.limb([c, c.lerp(o, .5) + Vector3(0, .06, 0), o], .07, .03, Color(.27, .14, .10), 5)
		_blob(p, o, Vector3(1.15, .36, 1.15) * lerpf(1.1, .85, (t - .42) / .57), 18, .55, 1.0, h * .3, h * 1.05)
	return _mesh(p)
func _bush() -> ArrayMesh:
	var p := Parts.new()
	for i in 3: var a := i * 2.1; _blob(p, Vector3(cos(a) * .4, .38, sin(a) * .4), Vector3(.55, .45, .55), 14, .36, 0, 0, .95)
	return _mesh(p)
