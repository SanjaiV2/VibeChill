class_name Ui extends CanvasLayer
## Presque rien à l'écran : un titre qui s'efface, un petit carnet avec Échap.
var main: Node; var title := Label.new(); var sub := Label.new(); var panel := PanelContainer.new(); var code := LineEdit.new(); var flash := ColorRect.new(); var note := Label.new(); var open := false; var veil := ColorRect.new(); var frame := Control.new()
const INK := Color(.27, .19, .19); const PAPER := Color(.99, .965, .91)
func _ready() -> void:
	var th := Theme.new(); var f := SystemFont.new(); f.font_names = PackedStringArray(["Hiragino Maru Gothic ProN", "Avenir Next Rounded", "Avenir Next", "Helvetica Neue"]); th.default_font = f
	veil.color = Color(.99, .86, .78); _full(veil); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(veil)
	for l in [title, sub, note]: l.theme = th; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.grow_horizontal = Control.GROW_DIRECTION_BOTH; l.add_theme_color_override("font_color", PAPER); l.add_theme_color_override("font_outline_color", Color(.35, .2, .25, .45)); l.add_theme_constant_override("outline_size", 10)
	title.text = "VibeChill"; title.add_theme_font_size_override("font_size", 92); title.offset_top = 210; sub.text = main.world.gen.code; sub.add_theme_font_size_override("font_size", 22); sub.offset_top = 330; note.add_theme_font_size_override("font_size", 20); note.offset_top = 40; note.modulate.a = 0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; _full(frame); add_child(frame); frame.visible = false; frame.draw.connect(func(): var s := frame.size; var m := 46.0; for c in [[m, m, 1, 1], [s.x - m, m, -1, 1], [m, s.y - m, 1, -1], [s.x - m, s.y - m, -1, -1]]: frame.draw_line(Vector2(c[0], c[1]), Vector2(c[0] + 34 * c[2], c[1]), Color(1, 1, 1, .85), 2.5, true); frame.draw_line(Vector2(c[0], c[1]), Vector2(c[0], c[1] + 34 * c[3]), Color(1, 1, 1, .85), 2.5, true))
	flash.color = Color(1, 1, 1, 0); _full(flash); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(flash)
	panel.theme = th; var sb := StyleBoxFlat.new(); sb.bg_color = PAPER; sb.set_corner_radius_all(18); sb.set_content_margin_all(34); sb.shadow_color = Color(.2, .1, .15, .28); sb.shadow_size = 26; panel.add_theme_stylebox_override("panel", sb); add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BOTH; panel.visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); v.custom_minimum_size.x = 380; panel.add_child(v)
	_text(v, "Ce monde", 15, .6); code.text = main.world.gen.code; code.max_length = 40; code.add_theme_font_size_override("font_size", 26); code.add_theme_color_override("font_color", INK); code.add_theme_color_override("caret_color", INK); var e := StyleBoxFlat.new(); e.bg_color = Color(.95, .90, .82); e.set_corner_radius_all(10); e.set_content_margin_all(12); code.add_theme_stylebox_override("normal", e); code.add_theme_stylebox_override("focus", e); code.text_submitted.connect(func(s): _travel(s)); v.add_child(code)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); _btn(h, "Copier", func(): DisplayServer.clipboard_set(code.text); say("Code copié")); _btn(h, "Aller à ce monde", func(): _travel(code.text)); _btn(v, "Partir ailleurs", func(): _travel(main.random_code()))
	_text(v, "Volume", 15, .6); _slider(v, 0, 1, main.sound.volume, func(x): main.sound.volume = x); _text(v, "Durée d'une journée", 15, .6); _slider(v, 8, 60, main.day_minutes, func(x): main.day_minutes = x; main.day.speed = 24.0 / (x * 60.0)); _btn(v, "Reprendre", func(): toggle(false)); _btn(v, "Quitter", func(): main.save(); get_tree().quit())
	var calm := 0; var t0 := Time.get_ticks_msec()
	while calm < 12 and Time.get_ticks_msec() - t0 < 25000: await get_tree().process_frame; calm = calm + 1 if get_process_delta_time() < .04 and main.world.pending.size() < 3 else 0
	print("PRET %d ms" % (Time.get_ticks_msec()))
	var t := create_tween(); t.tween_property(veil, "color:a", 0.0, 2.2); t.tween_interval(1.6); t.tween_property(title, "modulate:a", 0.0, 1.6); t.parallel().tween_property(sub, "modulate:a", 0.0, 1.6)
func _full(c: Control) -> void: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _text(p: Node, s: String, z: int, a: float) -> void: var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", z); l.add_theme_color_override("font_color", Color(INK, a + .1)); p.add_child(l)
func _btn(p: Node, s: String, f: Callable) -> void:
	var b := Button.new(); b.text = s; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", 17)
	for q in [["normal", Color(.93, .80, .70)], ["hover", Color(.96, .72, .60)], ["pressed", Color(.90, .62, .52)]]: var x := StyleBoxFlat.new(); x.bg_color = q[1]; x.set_corner_radius_all(10); x.set_content_margin_all(11); b.add_theme_stylebox_override(q[0], x)
	for q in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(q, INK)
	b.pressed.connect(f); p.add_child(b)
func _slider(p: Node, a: float, b: float, v: float, f: Callable) -> void: var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = (b - a) / 50.0; s.value = v; s.focus_mode = Control.FOCUS_NONE; s.custom_minimum_size.y = 22; s.value_changed.connect(f); p.add_child(s)
func say(s: String) -> void: note.text = s; var t := create_tween(); t.tween_property(note, "modulate:a", 1.0, .2); t.tween_interval(1.8); t.tween_property(note, "modulate:a", 0.0, .6)
func toggle(on: bool) -> void:
	open = on; panel.visible = on; code.release_focus(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
func _travel(s: String) -> void:
	var c := WorldGen.clean(s); if c == "": say("Il faut un code"); return
	main.travel(c)
func shutter() -> void: flash.color.a = .9; create_tween().tween_property(flash, "color:a", 0.0, .45)
