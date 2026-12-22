extends SceneTree
## godot --headless --path . -s tests/world_test.gd -- seed : même seed = même monde, pas de falaise entre cases, lieux générés sans erreur
func _initialize() -> void:
	var code: String = OS.get_cmdline_user_args()[0]; var bad := 0
	PlaceGen.meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/props.json"))
	var a := WorldGen.new(code); var b := WorldGen.new(code); var o := WorldGen.new(code + "x"); var diff := 0
	for k in 400:
		var x := k * 7.31 - 1400; var z := k * -5.17 + 900
		if a.sample(x, z) != b.sample(x, z): bad += 1; print("non reproductible ", x, " ", z)
		if a.sample(x, z) != o.sample(x, z): diff += 1
	if diff < 200: bad += 1; print("seeds trop semblables ", diff)
	var worst := 0.0
	for i in range(-5, 6): for j in range(-5, 6): for t in 14:
		var p := a.point(i, j, 0, t / 14.0); var x := a.line_x(i, p.y); worst = maxf(worst, absf(a.sample(x - .01, p.y).x - a.sample(x + .01, p.y).x))
		p = a.point(i, j, t / 14.0, 0); var z := a.line_z(j, p.x); worst = maxf(worst, absf(a.sample(p.x, z - .01).x - a.sample(p.x, z + .01).x))
	if worst > .15: bad += 1; print("falaise ", worst)
	var t0 := Time.get_ticks_msec(); var n := 0; var types := {}
	for i in range(-3, 4): for j in range(-3, 4):
		var d := PlaceGen.make(a, Vector2i(i, j)); var e := PlaceGen.make(b, Vector2i(i, j)); n += 1; types[d.cell.type] = types.get(d.cell.type, 0) + 1
		if str(d.inst) != str(e.inst): bad += 1; print("lieu non reproductible ", i, j)
	var tp := (Time.get_ticks_msec() - t0) / 2.0 / n; t0 = Time.get_ticks_msec()
	for k in 4: Chunk.compute(a, Vector2i(k, k), [])
	print("%s %s | falaise max %.3f | lieu %.0f ms | carré %.0f ms | %s | secrets %s" % ["OK" if bad == 0 else "ECHEC", code, worst, tp, (Time.get_ticks_msec() - t0) / 4.0, types, a.secrets]); quit(bad)
