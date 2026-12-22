class_name Place extends Node3D
## Une case meublée, posée dans la scène.
var d: PlaceGen.Data
var grid := {}
var toro_mm: MultiMesh
static var lib := {}
static var trees: TreeLib
static var prop_mat: ShaderMaterial
static var wire_mat: StandardMaterial3D
static var rice_mm: MultiMesh
static var rice_mat: ShaderMaterial
static var water := {}
const SMALL := ["pots", "crates", "bike", "step", "jizo", "rock2", "rock0", "laundry", "bench", "vending", "toro", "scarecrow", "fence", "bush0", "bush1", "lamp", "well", "wall"]

static func load_lib(t: TreeLib) -> void:
	trees = t
	PlaceGen.meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/props.json"))
	var s: Node = load("res://assets/models/props.glb").instantiate()
	for n in s.find_children("*", "MeshInstance3D", true, false): lib[String(n.name)] = n.mesh
	s.free()
	prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader")
	wire_mat = StandardMaterial3D.new(); wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wire_mat.albedo_color = Color(.13, .11, .15)
	for w in [["mer", 0.0, Color(.42, .80, .74), Color(.10, .36, .55)], ["etang", 1.0, Color(.45, .66, .50), Color(.12, .33, .38)], ["riviere", .8, Color(.50, .82, .76), Color(.13, .42, .52)], ["riz", 1.0, Color(.52, .55, .38), Color(.30, .40, .34)]]:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("calm", w[1]); m.set_shader_parameter("shallow", w[2]); m.set_shader_parameter("deep", w[3]); m.set_shader_parameter("flow", Vector2(0, -.8) if w[0] == "riviere" else Vector2.ZERO); m.set_shader_parameter("paddy", 1.0 if w[0] == "riz" else 0.0); water[w[0]] = m
	rice_mat = ShaderMaterial.new(); rice_mat.shader = load("res://shaders/rice.gdshader")
	var r := RandomNumberGenerator.new(); r.seed = 3; var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for b in 7:
		var a := b * .9 + r.randf(); var o := Vector3(cos(a), 0, sin(a)); var side := Vector3(-o.z, 0, o.x) * .013; var hh := r.randf_range(.55, .82); var n := v.size()
		for q in [[-side, 0.0], [side, 0.0], [o * .05 + Vector3(0, hh * .6, 0) - side, .6], [o * .05 + Vector3(0, hh * .6, 0) + side, .6], [o * .17 + Vector3(0, hh, 0), 1.0]]: v.append(q[0]); uv.append(Vector2(0, q[1]))
		for q in [0, 2, 1, 1, 2, 3, 2, 4, 3]: ix.append(n + q)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	rice_mm = MultiMesh.new(); rice_mm.transform_format = MultiMesh.TRANSFORM_3D; rice_mm.mesh = am; var N := 54; rice_mm.instance_count = N * N; var k := 0
	for a in N: for b in N: rice_mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.85, 1.15)), Vector3(lerpf(-13.7, 13.7, a / (N - 1.0)) + r.randf_range(-.08, .08), 0, lerpf(-13.7, 13.7, b / (N - 1.0)) + r.randf_range(-.08, .08)))); k += 1

static func prop(n: String, tint := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = lib[n]; var mt := prop_mat
	if tint.a > .5: mt = prop_mat.duplicate(); mt.set_shader_parameter("tint2", tint)
	m.material_override = mt; return m

func setup(data: PlaceGen.Data) -> void:
	d = data
	for m in d.inst:
		var a: Array = d.inst[m]; var is_tree: bool = trees.meshes.has(m); var quads := {}
		for i in range(0, a.size(), 2):
			var q := Vector2i(floori(a[i].origin.x / 50.0), floori(a[i].origin.z / 50.0)) if m != "toro" else Vector2i.ZERO
			if not quads.has(q): quads[q] = []
			quads[q].append(i)
		for q in quads:
			var near := _mm(m, a, quads[q], trees.meshes[m] if is_tree else lib[m], is_tree)
			if m == "toro": toro_mm = near.multimesh
			if is_tree:
				near.visibility_range_end = 75; near.visibility_range_end_margin = 4
				var far := _mm(m, a, quads[q], trees.far[m], true); far.visibility_range_begin = 75; far.visibility_range_begin_margin = 4; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif m in SMALL: near.visibility_range_end = 120.0 if m not in ["pots", "crates", "bike", "jizo", "rock2"] else 65.0
	for b in d.boxes:
		var rad: float = maxf(b[2], b[3]) * 1.42 + .6
		for x in range(floori((b[0].x - rad) / 8), floori((b[0].x + rad) / 8) + 1):
			for z in range(floori((b[0].y - rad) / 8), floori((b[0].y + rad) / 8) + 1):
				var k := Vector2i(x, z); if not grid.has(k): grid[k] = []
				grid[k].append(b)
	if d.wires.size(): _mesh(_arr(d.wires), Mesh.PRIMITIVE_LINES, wire_mat).visibility_range_end = 140
	for r in d.rice:
		var m := MultiMeshInstance3D.new(); m.multimesh = rice_mm; m.material_override = rice_mat; m.position = r[0]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_instance_shader_parameter("tint", r[1]); m.visibility_range_end = 150; add_child(m)
		var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(28.6, 28.6); w.mesh = pm; w.material_override = water.riz; w.position = r[0] + Vector3(0, .17, 0); w.cast_shadow = m.cast_shadow; add_child(w)
	if d.cell.type == "pond": var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(82, 82); w.mesh = pm; w.material_override = water.etang; w.position = Vector3(d.cell.c.x, d.cell.H - .55, d.cell.c.y); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)
	if d.river.size():
		var v := PackedVector3Array()
		for i in d.river.size() - 1:
			var a := d.river[i]; var b := d.river[i + 1]; var o := Vector3(6.4, 0, 0)
			for q in [a - o, a + o, b + o, a - o, b + o, b - o]: v.append(q)
		_mesh(_arr(v), Mesh.PRIMITIVE_TRIANGLES, water.riviere).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _arr(v: PackedVector3Array) -> Array: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; var n := PackedVector3Array(); n.resize(v.size()); n.fill(Vector3.UP); a[Mesh.ARRAY_NORMAL] = n; return a
func _mesh(a: Array, prim: int, mat: Material) -> MeshInstance3D:
	var m := ArrayMesh.new(); m.add_surface_from_arrays(prim, a); var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; add_child(i); return i
func _mm(m: String, a: Array, ids: Array, mesh: Mesh, is_tree: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = is_tree; mm.use_custom_data = not is_tree; mm.mesh = mesh; mm.instance_count = ids.size()
	var o := Vector3.ZERO
	for i in ids: o += a[i].origin
	o /= ids.size()
	for k in ids.size():
		var t: Transform3D = a[ids[k]]; t.origin -= o; mm.set_instance_transform(k, t)
		if is_tree: mm.set_instance_color(k, a[ids[k] + 1])
		else: mm.set_instance_custom_data(k, a[ids[k] + 1])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = o; if not is_tree: n.material_override = prop_mat
	add_child(n); return n
