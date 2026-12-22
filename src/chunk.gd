class_name Chunk extends Node3D
## Un carré de terrain de 64 m : le relief et l'herbe lisent la même petite carte de données.
const SIZE := 64.0
const RES := 64
const TILE := 16.0
var data: PackedFloat32Array        # (RES+3)² x 4
var tiles: Array[MultiMeshInstance3D] = []
var key: Vector2i
var woods: Array[MultiMeshInstance3D] = []
var is_far := false

static func compute(gen, k: Vector2i) -> PackedFloat32Array:
	var n := RES + 3; var out := PackedFloat32Array(); out.resize(n * n * 4)
	var step := SIZE / RES; var i := 0
	for z in n:
		for x in n:
			var s: Vector4 = gen.sample(k.x * SIZE + (x - 1) * step, k.y * SIZE + (z - 1) * step)
			out[i] = s.x; out[i + 1] = s.y; out[i + 2] = s.z; out[i + 3] = s.w; i += 4
	return out

func setup(k: Vector2i, d: PackedFloat32Array, lib: GrassLib) -> void:
	key = k; data = d
	position = Vector3(k.x * SIZE, 0, k.y * SIZE)
	var n := RES + 3
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGBAF, d.to_byte_array()); img.convert(Image.FORMAT_RGBAH)
	var tex := ImageTexture.create_from_image(img)
	var lo := 1e9; var hi := -1e9; var green := false
	for i in range(0, d.size(), 4):
		lo = minf(lo, d[i]); hi = maxf(hi, d[i])
		if d[i + 1] > .5: green = true
	var m := MeshInstance3D.new(); m.mesh = lib.ground
	var gm: ShaderMaterial = lib.ground_mat.duplicate(); gm.set_shader_parameter("data", tex); m.material_override = gm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(0, lo - 1, 0), Vector3(SIZE, hi - lo + 2, SIZE))
	add_child(m)
	if not green: return
	var am: ShaderMaterial = lib.grass_mat.duplicate(); am.set_shader_parameter("data", tex); am.set_shader_parameter("origin", Vector2(position.x, position.z))
	var fm: ShaderMaterial = lib.flower_mat.duplicate(); fm.set_shader_parameter("data", tex); fm.set_shader_parameter("origin", Vector2(position.x, position.z))
	for tz in int(SIZE / TILE):
		for tx in int(SIZE / TILE):
			var t := MultiMeshInstance3D.new(); t.multimesh = lib.levels[3]; t.material_override = am
			t.position = Vector3(tx * TILE, 0, tz * TILE)
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			t.custom_aabb = AABB(Vector3(-1, lo - 1, -1), Vector3(TILE + 2, hi - lo + 3, TILE + 2))
			t.visible = false
			add_child(t); tiles.append(t)
			var f := MultiMeshInstance3D.new(); f.multimesh = lib.flowers; f.material_override = fm; f.position = t.position; f.cast_shadow = t.cast_shadow; f.custom_aabb = t.custom_aabb; f.visible = false
			add_child(f); t.set_meta("f", f)

## things : nom du modèle -> [Transform3D, Color, Transform3D, Color...]
func scatter(things: Dictionary, lib: GrassLib) -> void:
	for n in things:
		var a: Array = things[n]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = lib.trees.meshes[n]; mm.instance_count = a.size() / 2
		for i in mm.instance_count: mm.set_instance_transform(i, a[i * 2]); mm.set_instance_color(i, a[i * 2 + 1])
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.extra_cull_margin = 2.0; add_child(m); m.set_meta("n", n); woods.append(m)

func update_grass(p: Vector3, lib: GrassLib) -> void:
	var q := Vector2(maxf(absf(p.x - position.x - SIZE * .5) - SIZE * .5, 0), maxf(absf(p.z - position.z - SIZE * .5) - SIZE * .5, 0)).length()
	var f := q > (44.0 if is_far else 52.0)
	if f != is_far:
		is_far = f
		for w in woods: w.multimesh.mesh = (lib.trees.far if f else lib.trees.meshes)[w.get_meta("n")]; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q < 90 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for t in tiles:
		var c := t.position + position + Vector3(TILE * .5, 0, TILE * .5)
		var d := Vector2(c.x - p.x, c.z - p.z).length() - TILE * .7
		var l := 0 if d < 14 else 1 if d < 34 else 2 if d < 66 else 3 if d < 110 else -1
		t.visible = l >= 0; t.get_meta("f").visible = d < 62
		if l >= 0 and t.multimesh != lib.levels[l]: t.multimesh = lib.levels[l]

func height(x: float, z: float) -> float:
	var fx := clampf(x - position.x, 0, SIZE - .001) / SIZE * RES + 1.0; var fz := clampf(z - position.z, 0, SIZE - .001) / SIZE * RES + 1.0
	var ix := int(fx); var iz := int(fz); var n := RES + 3
	var u := fx - ix; var v := fz - iz; var a := (iz * n + ix) * 4
	return lerpf(lerpf(data[a], data[a + 4], u), lerpf(data[a + n * 4], data[a + n * 4 + 4], u), v)
