extends Node
## Outil de vérification : attend que le monde soit chargé, mesure la fluidité, prend une capture, quitte.
func _ready() -> void:
	var m = get_parent()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
		if m.world.pending.is_empty() and m.world.done.is_empty() and Time.get_ticks_msec() - t0 > 1500: break
	if m.opt.has("use"):      # simule la touche E, puis attend
		await get_tree().create_timer(.6).timeout; m.play.target = m.play.find(); print("cible : ", m.play.target.get("k", "rien")); m.play.use()
		if m.opt.has("after"): await get_tree().create_timer(float(m.opt.after)).timeout
	var load_ms := Time.get_ticks_msec() - t0
	var times := PackedFloat32Array(); var last := Time.get_ticks_usec(); var stop := Time.get_ticks_msec() + int(float(m.opt.get("secs", "2.5")) * 1000)
	while Time.get_ticks_msec() < stop:
		await get_tree().process_frame
		var n := Time.get_ticks_usec(); times.append((n - last) / 1000.0); last = n
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(m.opt.shot)
	times.sort(); var sum := 0.0
	for x in times: sum += x
	print("SHOT %s | charge %d ms | %.1f ips | 99%% %.1f ms | x%.2f | %d dessins | %.2f M triangles | %s" % [m.opt.shot.get_file(), load_ms, 1000.0 * times.size() / sum, times[int(times.size() * .99)], get_viewport().scaling_3d_scale, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, get_viewport().get_visible_rect().size])
	get_tree().quit()
