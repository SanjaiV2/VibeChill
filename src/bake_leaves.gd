extends SceneTree
## godot --path . -s src/bake_leaves.gd : dessine les bouquets de feuilles (haut : feuillus, bas : aiguilles)
func _initialize() -> void:
	var out := Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8)
	for k in 4:
		var vp := SubViewport.new(); vp.size = Vector2i(512, 512); vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; root.add_child(vp)
		var c := ColorRect.new(); c.size = vp.size; var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf_bake.gdshader"); m.set_shader_parameter("seed", float(k) + .3); m.set_shader_parameter("needle", 1.0 if k > 1 else 0.0); c.material = m; vp.add_child(c)
		await process_frame; await process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
		# la couleur déborde sous les bords transparents : pas de liseré sombre
		for y in 512: for x in 512: var q := im.get_pixel(x, y); if q.a < .02: im.set_pixel(x, y, Color(.55, 0, 0, 0))
		out.blit_rect(im, Rect2i(0, 0, 512, 512), Vector2i((k % 2) * 512, (k / 2) * 512))
	out.save_png("res://assets/leaves.png"); print("feuilles ok"); quit()
