class_name Chunk extends Node3D
## Un carré de terrain de 64 m : le relief et l'herbe lisent la même petite carte de données.
const SIZE := 64.0
const RES := 64
const TILE := 16.0
var data: PackedFloat32Array        # (RES+3)² x 4
var tiles: Array[MultiMeshInstance3D] = []
var key: Vector2i

static func compute(gen: WorldGen, k: Vector2i, places: Array) -> PackedFloat32Array:
	var n := RES + 3; var out := PackedFloat32Array(); out.resize(n * n * 4)
	var step := SIZE / RES; var i := 0; var c: WorldGen.Cell; var last := Vector2i(1 << 30, 0)
	for z in n:
		for x in n:
			var wx := k.x * SIZE + (x - 1) * step; var wz := k.y * SIZE + (z - 1) * step
			var id := gen.index(wx, wz)
			if id != last: c = gen.cell(id); last = id
			var s := gen.sample(wx, wz, c)
			out[i] = s.x; out[i + 1] = s.y; out[i + 2] = s.z; out[i + 3] = s.w; i += 4
	# Pas d'herbe sous les maisons ; des creux pour les flaques
	for p in places:
		for f in p.feet: _stamp(out, k, f[0], f[1], f[2], f[3], 1)
		for f in p.puddles: _stamp(out, k, Vector2(f.x, f.y), 0.0, f.z, f.z, 3)
	return out
static func _stamp(out: PackedFloat32Array, k: Vector2i, c: Vector2, ry: float, hx: float, hz: float, ch: int) -> void:
	var n := RES + 3; var rad := maxf(hx, hz) * 1.42 + 1.5; var o := Vector2(c.x - k.x * SIZE + 1, c.y - k.y * SIZE + 1)
	if o.x < -rad or o.y < -rad or o.x > n + rad or o.y > n + rad: return
	var cs := cos(ry); var sn := sin(ry)
	for z in range(maxi(0, floori(o.y - rad)), mini(n - 1, ceili(o.y + rad)) + 1):
		for x in range(maxi(0, floori(o.x - rad)), mini(n - 1, ceili(o.x + rad)) + 1):
			var dx := x - o.x; var dz := z - o.y; var i := (z * n + x) * 4
			if ch == 1: out[i + 1] = minf(out[i + 1], smoothstep(.0, 1.0, maxf(absf(dx * cs - dz * sn) - hx, absf(dx * sn + dz * cs) - hz)))
			else: out[i + 3] = minf(out[i + 3], -smoothstep(hx * 1.25, hx * .45, sqrt(dx * dx + dz * dz * 1.7)))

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

func update_grass(p: Vector3, lib: GrassLib) -> void:
	for t in tiles:
		var c := t.position + position + Vector3(TILE * .5, 0, TILE * .5)
		var d := Vector2(c.x - p.x, c.z - p.z).length() - TILE * .7
		var l := 0 if d < 14 else 1 if d < 34 else 2 if d < 66 else 3 if d < 110 else -1
		t.visible = l >= 0; t.get_meta("f").visible = d < 62
		if l >= 0 and t.multimesh != lib.levels[l]: t.multimesh = lib.levels[l]

func surface(x: float, z: float) -> Vector4: var n := RES + 3; var a := (clampi(roundi((z - position.z) / SIZE * RES) + 1, 0, n - 1) * n + clampi(roundi((x - position.x) / SIZE * RES) + 1, 0, n - 1)) * 4; return Vector4(data[a], data[a + 1], data[a + 2], data[a + 3])
func height(x: float, z: float) -> float:
	var fx := clampf(x - position.x, 0, SIZE - .001) / SIZE * RES + 1.0; var fz := clampf(z - position.z, 0, SIZE - .001) / SIZE * RES + 1.0
	var ix := int(fx); var iz := int(fz); var n := RES + 3
	var u := fx - ix; var v := fz - iz; var a := (iz * n + ix) * 4
	return lerpf(lerpf(data[a], data[a + 4], u), lerpf(data[a + n * 4], data[a + n * 4 + 4], u), v)
