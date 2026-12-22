extends SceneTree
## godot --path . -s src/bake_clouds.gd : peint les 8 nuages dans assets/clouds.png
func _initialize() -> void:
	var out := Image.create_empty(2048, 2048, false, Image.FORMAT_RGBA8); var r := RandomNumberGenerator.new(); r.seed = 5
	for k in 8:
		var vp := SubViewport.new(); vp.size = Vector2i(1024, 512); vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; root.add_child(vp)
		var c := ColorRect.new(); c.size = vp.size; var m := ShaderMaterial.new(); m.shader = load("res://shaders/cloud_bake.gdshader"); c.material = m; vp.add_child(c)
		var puffs: Array[Vector4] = []; var tall := k < 5
		for i in 14:
			var x := lerpf(-.68, .68, i / 13.0) + r.randf_range(-.05, .05); var peak := exp(-pow((x - r.randf_range(-.15, .15)) * (2.3 if tall else 1.3), 2))
			var rad := lerpf(.09, .20 if tall else .14, peak) * r.randf_range(.8, 1.15); var y := -.30 + rad * .6
			if tall and i % 2 == 0: y += peak * r.randf_range(.12, .34); x *= .72
			elif not tall and i % 3 == 0: y += peak * .1
			puffs.append(Vector4(x, minf(y, .40 - rad), r.randf_range(-.12, .12), rad))
		m.set_shader_parameter("puffs", puffs); m.set_shader_parameter("seed", float(k) + 1.3)
		await process_frame; await process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(0, 0, 1024, 512), Vector2i((k % 2) * 1024, (k / 2) * 512)); vp.queue_free()
	out.save_png("res://assets/clouds.png"); print("nuages ok"); quit()
