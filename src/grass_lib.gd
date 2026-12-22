class_name GrassLib
## Les touffes d'herbe : 4 densités partagées par tous les carrés du monde.
var levels: Array[MultiMesh] = []
var ground := PlaneMesh.new()
var ground_mat := ShaderMaterial.new()
var grass_mat := ShaderMaterial.new()
var flower_mat := ShaderMaterial.new()
var flowers := MultiMesh.new()
var trees := TreeLib.new()

func _init() -> void:
	ground.size = Vector2(Chunk.SIZE, Chunk.SIZE); ground.subdivide_width = Chunk.RES - 1; ground.subdivide_depth = Chunk.RES - 1
	ground.center_offset = Vector3(Chunk.SIZE * .5, 0, Chunk.SIZE * .5)
	ground_mat.shader = load("res://shaders/terrain.gdshader")
	grass_mat.shader = load("res://shaders/grass.gdshader")
	var r := RandomNumberGenerator.new(); r.seed = 7
	var xf: Array[Transform3D] = []
	for i in 2600:
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.85, 1.2))
		xf.append(Transform3D(b, Vector3(r.randf() * Chunk.TILE, 0, r.randf() * Chunk.TILE)))
	var clump := _clump(r, 9, .30)
	for n in [2300, 950, 360, 150]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = clump; mm.instance_count = n
		for i in n: mm.set_instance_transform(i, xf[i])
		levels.append(mm)

	flower_mat.shader = load("res://shaders/flower.gdshader")
	flowers.transform_format = MultiMesh.TRANSFORM_3D; flowers.mesh = _flower(); flowers.instance_count = 420
	for i in 420:
		var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-.35, .35)); b = b.scaled(Vector3.ONE * r.randf_range(.75, 1.25))
		flowers.set_instance_transform(i, Transform3D(b, Vector3(r.randf() * Chunk.TILE, 0, r.randf() * Chunk.TILE)))

func _flower() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := .46
	st.set_color(Color(0, 0, 0)); for q in [Vector3(-.006, 0, 0), Vector3(.006, 0, 0), Vector3(0, h, 0)]: st.add_vertex(q)
	for i in 6:
		var a := TAU * i / 6.0; var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x) * .019; var u := Vector3(0, h, 0)
		st.set_color(Color(1, 0, float(i % 2)))
		for q in [u, u + d * .036 - s + Vector3(0, .012, 0), u + d * .062 + Vector3(0, .008, 0), u, u + d * .062 + Vector3(0, .008, 0), u + d * .036 + s + Vector3(0, .012, 0)]: st.add_vertex(q)
	st.set_color(Color(0, 1, 0))
	for i in 5: var a := TAU * i / 5.0; var b := TAU * (i + 1) / 5.0; for q in [Vector3(0, h + .016, 0), Vector3(cos(a) * .016, h + .008, sin(a) * .016), Vector3(cos(b) * .016, h + .008, sin(b) * .016)]: st.add_vertex(q)
	return st.commit()

func _clump(r: RandomNumberGenerator, blades: int, rad: float) -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array()
	for b in blades:
		var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * rad * sqrt(r.randf())
		var f := r.randf() * TAU; var side := Vector3(cos(f), 0, sin(f)); var lean := Vector3(-side.z, 0, side.x) * r.randf_range(-.16, .16) + o * .35
		var h := r.randf_range(.26, .52); var w := r.randf_range(.011, .020); var c := r.randf(); var s := v.size()
		for k in 3:
			var t := k / 3.0; var p := o + lean * t * t + Vector3.UP * h * t; var ww := w * (1.0 - t * .55)
			v.append(p - side * ww); v.append(p + side * ww); uv.append(Vector2(c, t)); uv.append(Vector2(c, t))
		v.append(o + lean + Vector3.UP * h * .96); uv.append(Vector2(c, 1))
		for k in 7: nn.append(Vector3.UP)
		for q in [0, 2, 1, 1, 2, 3, 2, 4, 3, 3, 4, 5, 4, 6, 5]: idx.append(s + q)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
