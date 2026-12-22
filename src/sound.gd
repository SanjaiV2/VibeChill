class_name Sound extends Node
## Musique selon l'heure, nature selon le lieu, petits bruits.
var day: Day; var world: World; var who: Node3D
var music := {}; var amb := {}; var pool: Array[AudioStreamPlayer3D] = []; var cache := {}; var volume := .8; var bus_l := 0.0
func _ready() -> void:
	for n in ["matin", "jour", "soir", "nuit"]: music[n] = _loop(n)
	for n in ["cigales", "grillons", "pluie", "vagues", "vent", "oiseaux", "riviere", "moteur"]: amb[n] = _loop(n)
	for i in 14: var p := AudioStreamPlayer3D.new(); p.unit_size = 5; p.max_distance = 60; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; add_child(p); pool.append(p)
func _loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n); s.loop = true; p.stream = s; p.volume_db = -80; add_child(p); return p
func play(n: String, at := Vector3.INF, vol := 0.0, pitch := 1.0) -> void:
	if not cache.has(n): cache[n] = load("res://assets/audio/%s.ogg" % n)
	for p in pool:
		if not p.playing: p.stream = cache[n]; p.global_position = who.global_position if at == Vector3.INF else at; p.volume_db = vol; p.pitch_scale = pitch * randf_range(.96, 1.04); p.play(); return
func _fade(p: AudioStreamPlayer, v: float, dt: float, sp := .35) -> void:
	var c := db_to_linear(p.volume_db); c = move_toward(c, v, dt * sp); p.volume_db = linear_to_db(maxf(c, .00001))
	if c > .001 and not p.playing: p.play(randf() * 8.0 if amb.values().has(p) else 0.0)
	elif c <= .001 and p.playing: p.stop()
func _process(dt: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, .0001)))
	var h := day.hour; var now := "matin" if h > 5 and h < 10.5 else "jour" if h >= 10.5 and h < 16.6 else "soir" if h >= 16.6 and h < 20.8 else "nuit"
	for n in music: _fade(music[n], .42 if n == now else 0.0, dt, .07)
	var p := who.global_position; var c := world.gen.cell(world.gen.index(p.x, p.z)); var dry := 1.0 - day.rain; var town := .35 if c.type == "village" else 1.0
	_fade(amb.cigales, .11 * dry * town * smoothstep(8.5, 11, h) * smoothstep(19.2, 17.5, h), dt); _fade(amb.grillons, .20 * dry * maxf(smoothstep(18.8, 20.5, h), smoothstep(5.2, 4.0, h)), dt); _fade(amb.oiseaux, .20 * dry * smoothstep(4.6, 6, h) * smoothstep(19, 17, h) * (1.0 if c.type in ["forest", "shrine", "hill", "river"] else .45), dt)
	_fade(amb.pluie, .55 * day.rain, dt); _fade(amb.vent, .10 + .10 * day.rain + (.08 if c.type == "hill" else 0.0), dt); _fade(amb.moteur, bus_l, dt, 1.0)
	var sea := 0.0
	for a in range(-1, 2): for b in range(-1, 2):
		if world.gen.type(c.i + a, c.j + b) == "sea": sea = maxf(sea, 1.0 - clampf((p.distance_to(Vector3(world.gen.cell(Vector2i(c.i + a, c.j + b)).c.x, p.y, world.gen.cell(Vector2i(c.i + a, c.j + b)).c.y)) - 60) / 95.0, 0, 1))
	_fade(amb.vagues, .48 * sea * sea, dt); _fade(amb.riviere, .40 * (pow(clampf(1.0 - absf(p.x - world.gen.river_x(c.i, p.z)) / 32.0, 0, 1), 1.5) if c.river and c.type != "sea" else 0.0), dt)
