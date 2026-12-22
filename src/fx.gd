class_name Fx extends Node3D
## Petits effets : gouttes, ronds dans l'eau, cœurs, étincelles, bulles de texte.
var glow := ShaderMaterial.new(); var quad := QuadMesh.new(); var drop := SphereMesh.new(); var drop_m := StandardMaterial3D.new(); var ring := TorusMesh.new(); var ring_m := StandardMaterial3D.new()
func _ready() -> void:
	glow.shader = load("res://shaders/glow.gdshader"); quad.size = Vector2(1, 1); drop.radius = .03; drop.height = .07; drop.radial_segments = 8; drop.rings = 4
	for m in [drop_m, ring_m]: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(.86, .94, 1, .85); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.inner_radius = .93; ring.outer_radius = 1.0; ring.rings = 28; ring.ring_segments = 4
func light(c: Color, s: float) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = quad; m.material_override = glow; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_instance_shader_parameter("col", c); m.set_instance_shader_parameter("size", s); return m
func splash(p: Vector3, n := 14, f := 1.0) -> void:
	for i in n:
		var m := MeshInstance3D.new(); m.mesh = drop; m.material_override = drop_m; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p; var a := randf() * TAU; var v := Vector3(cos(a) * randf_range(.5, 1.5), randf_range(1.8, 3.4), sin(a) * randf_range(.5, 1.5)) * f; var t := create_tween(); t.tween_method(func(q: float) -> void: m.global_position = p + v * q + Vector3(0, -4.9 * q * q, 0), 0.0, v.y / 4.9, v.y / 4.9); t.tween_callback(m.queue_free)
	rings(p, 2, .7 * f)
func rings(p: Vector3, n := 2, s := .8) -> void:
	for i in n:
		var m := MeshInstance3D.new(); m.mesh = ring; var mt := ring_m.duplicate(); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p + Vector3(0, .02, 0); m.scale = Vector3(.02, .02, .02); var t := create_tween(); t.tween_interval(i * .18); t.tween_property(m, "scale", Vector3(s, .06, s), .9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.parallel().tween_property(mt, "albedo_color:a", 0.0, .9); t.tween_callback(m.queue_free)
func hearts(p: Vector3, n := 3, s := "♥", c := Color(1, .45, .55)) -> void:
	for i in n:
		var l := Label3D.new(); l.text = s; l.modulate = c; l.outline_modulate = Color(1, 1, 1, .9); l.outline_size = 10; l.font_size = 56; l.pixel_size = .0022; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(l); l.global_position = p + Vector3(randf_range(-.15, .15), 0, randf_range(-.15, .15)); var t := create_tween(); t.tween_interval(i * .28); t.tween_property(l, "global_position:y", p.y + .55, 1.4); t.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN); t.parallel().tween_property(l, "outline_modulate:a", 0.0, 1.3); t.tween_callback(l.queue_free)
func sparkle(p: Vector3, c := Color(1, .9, .5), n := 12) -> void:
	for i in n: var m := light(c, .10); add_child(m); m.global_position = p; var d := Vector3(randf_range(-1, 1), randf_range(.2, 1.4), randf_range(-1, 1)) * .7; var t := create_tween(); t.tween_property(m, "global_position", p + d, 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.parallel().tween_property(m, "scale", Vector3.ONE * .01, 1.2); t.tween_callback(m.queue_free)
func say(on: Node3D, s: String, y := 1.75, d := 3.2) -> void:
	for q in on.get_children(): if q.has_meta("bulle"): q.queue_free()
	var l := Label3D.new(); l.set_meta("bulle", 1); l.text = s; l.font_size = 64; l.pixel_size = .0021; l.outline_size = 26; l.modulate = Color(.23, .15, .14); l.outline_modulate = Color(1, .98, .92); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 20; l.outline_render_priority = 19; l.width = 1100; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; on.add_child(l); l.position.y = y; l.scale = Vector3.ONE * .3; var t := l.create_tween(); t.tween_property(l, "scale", Vector3.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(d); t.tween_property(l, "modulate:a", 0.0, .4); t.parallel().tween_property(l, "outline_modulate:a", 0.0, .4); t.tween_callback(l.queue_free)
