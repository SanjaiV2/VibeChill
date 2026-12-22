class_name Day extends Node3D
## Le ciel, le soleil, la lune, les nuages, le brouillard.
var hour := 18.35
var speed := 24.0 / (20.0 * 60.0)   # une journée = 20 minutes
var rain := 0.0
var wet := 0.0
var azimuth := 0.0                  # direction du couchant
var night := 0.0
var sun := DirectionalLight3D.new()
var env := Environment.new()
var clouds: Array[MeshInstance3D] = []
var cam: Camera3D
var _rs := RenderingServer

func _ready() -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 100.0
	sun.directional_shadow_split_1 = .2
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .04; sun.shadow_normal_bias = 1.2; sun.shadow_blur = .8
	add_child(sun); get_viewport().size_changed.connect(_fit); _fit()
	var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sm; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL; sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.tonemap_exposure = .93
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_strength = 1.05; env.glow_bloom = .03
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; env.glow_hdr_threshold = 1.0; env.glow_hdr_scale = 1.6
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.0
	env.fog_depth_curve = 1.15; env.fog_density = 1.0
	env.adjustment_enabled = true; env.adjustment_saturation = 1.08; env.adjustment_contrast = 1.02
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	_make_rain(); _make_clouds(); _make_mountains()
	apply()

## Sur un écran Retina, la 3D est calculée plus petit puis agrandie proprement : 60 images/s partout
## Résolution 3D : baisse toute seule si le Mac ne tient pas 60 images par seconde
var budget := 1.75e6; var _ft := 0.0; var _fn := 0; var _warm := 8.0
func _adapt(dt: float) -> void:
	_warm -= dt
	if _warm > 0: return
	_ft += dt; _fn += 1
	if _ft < 1.5: return
	var ms := _ft / _fn * 1000.0; _ft = 0; _fn = 0
	if ms > 17.6 and budget > .8e6: budget *= .86; _fit()
func _fit() -> void:
	var v := get_viewport(); var px := float(DisplayServer.window_get_size().x * DisplayServer.window_get_size().y); var s := clampf(sqrt(budget / maxf(px, 1)), .5, 1.0)
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if s < .99 else Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = s

func _make_clouds() -> void:
	if not ResourceLoader.exists("res://assets/clouds.png"): return
	var r := RandomNumberGenerator.new(); r.seed = 42
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/cloud.gdshader")
	mat.set_shader_parameter("atlas", load("res://assets/clouds.png"))
	mat.render_priority = -20
	var spots := []
	for k in 13: spots.append([k / 13.0 * TAU + r.randf_range(-.16, .16), r.randf_range(-20, 40), r.randf_range(1000, 1900), 2600.0, .10])   # grands cumulus à l'horizon
	for k in 11: spots.append([k / 11.0 * TAU + r.randf_range(-.2, .2), r.randf_range(560, 1100), r.randf_range(620, 1150), 2300.0, .04])
	for k in 5: spots.append([k / 5.0 * TAU + .4, r.randf_range(1500, 2100), r.randf_range(700, 1100), 1900.0, .0])
	for s in spots:
		var q := QuadMesh.new(); q.size = Vector2(s[2], s[2] * .5); q.center_offset = Vector3(0, s[2] * .12, 0)
		var m := MeshInstance3D.new(); m.mesh = q; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_meta("a", s[0]); m.set_meta("y", s[1]); m.set_meta("d", s[3]); m.set_meta("v", r.randf_range(.0006, .0014) * (2600.0 / s[3]))
		m.sorting_offset = -s[3]
		m.set_instance_shader_parameter("region", Vector4(r.randi_range(0, 1) * .5, r.randi_range(0, 3) * .25, .5, .25))
		m.set_instance_shader_parameter("haze", s[4])
		m.extra_cull_margin = 200.0
		add_child(m); clouds.append(m)

func _make_rain() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); q.size = Vector2(.014, .9); mm.mesh = q; mm.instance_count = 4200; var r := RandomNumberGenerator.new()
	for i in 4200: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r.randf(), r.randf(), r.randf()) * Vector3(26, 14, 26) - Vector3(13, 7, 13)))
	streaks = MultiMeshInstance3D.new(); streaks.multimesh = mm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/rain.gdshader"); streaks.material_override = m; streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; streaks.custom_aabb = AABB(Vector3(-14, -9, -14), Vector3(28, 18, 28)); streaks.visible = false; add_child(streaks)

var ridges := MeshInstance3D.new()
func _make_mountains() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := FastNoiseLite.new(); n.seed = 3; n.fractal_octaves = 5; n.fractal_gain = .42; n.frequency = .0016
	for l in 3:
		var rad: float = [1750.0, 1450.0, 1150.0][l]; var hh: float = [330.0, 210.0, 120.0][l]; var seg := 420
		for i in seg:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a: float = TAU * ((i + q[0]) % seg) / seg; var x := cos(a) * rad; var z := sin(a) * rad
				var y := maxf(.12, .42 + n.get_noise_3d(x, z, l * 900.0) * 1.35) * hh * (1.0 - .86 * smoothstep(.45, .93, cos(a)))
				st.set_color(Color(l * .5, 0, 0)); st.set_uv(Vector2(a / TAU, q[1])); st.add_vertex(Vector3(x, y if q[1] else -90.0, z))
	ridges.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/mountain.gdshader"); ridges.material_override = m
	ridges.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ridges.extra_cull_margin = 3000; add_child(ridges)

var clock := 0.0; var weather := FastNoiseLite.new(); var auto_weather := true; var target := 0.0; var streaks: MultiMeshInstance3D
func _process(dt: float) -> void:
	_adapt(dt); hour = fposmod(hour + speed * dt, 24.0); clock += speed * dt
	if auto_weather: target = smoothstep(.24, .42, weather.get_noise_1d(clock * 14.0))
	rain = move_toward(rain, target, dt * .07); wet = move_toward(wet, 1.0 if rain > .15 else 0.0, dt * (.09 if rain > .15 else .012))
	_rs.global_shader_parameter_set("g_wind", .85 + .5 * weather.get_noise_1d(clock * 60.0 + 900.0) + rain * .6)
	if streaks: streaks.visible = rain > .03; streaks.global_position = cam.global_position.snappedf(1.0); (streaks.material_override as ShaderMaterial).set_shader_parameter("origin", streaks.global_position); streaks.multimesh.visible_instance_count = int(streaks.multimesh.instance_count * rain)
	for c in clouds: c.set_meta("a", c.get_meta("a") + c.get_meta("v") * dt)
	apply()

func sun_dir() -> Vector3:
	# Lever 5h, coucher 19h15
	var t := (hour - 5.0) / 14.25
	var a := t * PI
	if hour < 5.0 or hour > 19.25:
		var n := fposmod(hour - 19.25, 24.0) / 9.75
		a = PI + n * PI
	var e := sin(a); var c := -cos(a)
	return Vector3(c, e * .92, .42 * (1.0 - absf(c)) + .08).normalized().rotated(Vector3.UP, azimuth)

func apply() -> void:
	var p := Palette.at(hour)
	var d := sun_dir()
	night = smoothstep(.02, -.16, d.y)
	var g: float = rain
	var grey := func(c: Color, k: float) -> Color:
		var l := c.get_luminance(); return c.lerp(Color(l * .86, l * .92, l * 1.02), k * g)
	for k in Palette.KEYS: p[k] = grey.call(p[k], .72)
	p.zenith = p.zenith.lerp(p.mid, g * .7)
	var ld := d if night < .5 else Vector3(-d.x, maxf(-d.y, .1), -d.z).normalized()
	var fade := clampf(absf(d.y + .07) / .07, 0.0, 1.0)     # passage soleil -> lune sans à-coup
	ld.y = maxf(ld.y, .10); ld = ld.normalized()
	sun.look_at_from_position(Vector3.ZERO, -ld, Vector3.UP if absf(ld.y) < .99 else Vector3.RIGHT)
	sun.light_color = p.sun; sun.light_energy = p.sun_e * fade * (1.0 - g * .62)
	env.ambient_light_color = p.ambient; env.ambient_light_energy = p.amb_e * (1.0 + g * .08)
	env.fog_light_color = p.horizon.lerp(p.mid, .35); env.fog_sun_scatter = .22 * (1.0 - g)
	env.fog_depth_begin = lerpf(45.0, 12.0, g); env.fog_depth_end = lerpf(620.0, 320.0, g)
	_rs.global_shader_parameter_set("g_sun_dir", d)
	_rs.global_shader_parameter_set("g_sun_col", p.sun)
	_rs.global_shader_parameter_set("g_zenith", p.zenith); _rs.global_shader_parameter_set("g_mid", p.mid)
	_rs.global_shader_parameter_set("g_horizon", p.horizon)
	_rs.global_shader_parameter_set("g_cloud_lit", p.lit); _rs.global_shader_parameter_set("g_cloud_dark", p.dark)
	_rs.global_shader_parameter_set("g_night", night)
	_rs.global_shader_parameter_set("g_rain", rain); _rs.global_shader_parameter_set("g_wet", wet)
	if cam:
		ridges.rotation.y = azimuth; ridges.global_position = Vector3(cam.global_position.x, 0, cam.global_position.z)
		for c in clouds:
			var a: float = c.get_meta("a"); var r: float = c.get_meta("d")
			var o := Vector3(cos(a) * r, c.get_meta("y"), sin(a) * r)
			c.global_position = cam.global_position + o
			c.rotation = Vector3(0, atan2(-o.x, -o.z), 0)
