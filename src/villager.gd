class_name Villager extends Node3D
## Un habitant et sa routine : maison, travail, repas, retour. Des gestes, très peu de mots.
const LINES := {
	"papi": ["Fait bon, hein.", "Tiens, le petit.", "Le thé est encore chaud.", "J'écoute les cigales."], "mamie": ["Tu as mangé, mon grand ?", "Mes fleurs ont soif.", "Prends ton temps.", "Il va faire beau demain."],
	"fermier": ["Le riz pousse bien.", "Attention aux grenouilles !", "Belle journée."], "fermiere": ["Encore une rangée.", "La terre est douce, ce matin.", "Salut, toi."], "eleveur": ["Elles rentrent toutes seules, le soir.", "Celle-là, c'est Hanako.", "Doucement, elles sont timides."],
	"enfant": ["Passe la balle !", "T'as vu la libellule ?", "Encore cinq minutes !"], "fille": ["À toi !", "Le chat roux m'a suivie.", "On ira à la mer, demain."], "marchand": ["Bienvenue !", "C'est tout frais.", "Assieds-toi, si tu veux."], "marchande": ["Bienvenue !", "Reviens quand tu veux.", "Il fait chaud, hein ?"], "pecheur": ["Chut… ça mord.", "Rien aujourd'hui. C'est bien aussi.", "L'eau est claire."], "glacier": ["Une glace ?", "Ça fond vite !", "Vanille, comme toujours."]}
const NIGHT := ["Bonne nuit.", "Rentre bien.", "Regarde, les étoiles."]
var w: World; var d: Dictionary; var body: Avatar; var role := ""; var goal := Vector2.ZERO; var act := "idle"; var face := 0.0; var yaw := 0.0; var inside := false; var talk := 0.0; var t := randf() * 5; var gift_day := -1; var cart: MeshInstance3D; var off := randf_range(-.35, .35); var gesture := ""; var greeted := 0.0; var tall := 1.5; var spd := 0.0
func setup(spec: Dictionary, world: World) -> void:
	w = world; d = spec; role = d.role; var m := role
	if role == "marchand" and d.get("shop", "") in ["shop1", "shop3"]: m = "marchande"; role = m
	body = Avatar.make(m); add_child(body); tall = {"enfant": 1.25, "fille": 1.25, "papi": 1.6, "mamie": 1.5}.get(role, 1.75); goal = d.home; position = Vector3(goal.x, w.height(goal.x, goal.y), goal.y); yaw = d.ry
	if role == "glacier": cart = Place.prop("icecart"); add_child(cart)
func plan(h: float, rain: float) -> void:
	h += off; var home: Vector2 = d.home; var work: Vector2 = d.work; var wet := rain > .35; inside = false; face = d.ry; goal = home; act = "idle"; var tool := ""
	match role:
		"papi", "mamie":
			if h < 5.8 or h > 21.3: inside = true
			elif h < 9.5 or (h > 16.5 and h < 18.5): goal = work; act = "arrose" if role == "mamie" and not wet else "idle"; tool = "watering" if act == "arrose" else ""
			else: goal = work; act = "assis_the"; tool = "cup"
		"marchand", "marchande":
			if h < 7.5 or h > 21.6: inside = true
			else: goal = work; act = "assis_mange" if h > 13.6 and h < 14.1 else "sert"
		"glacier":
			if h < 9.5 or h > 19 or wet: inside = true
			else: var k := fposmod((h - 9.5) * .55, 2.0); var a := lerpf(20, 128, k if k < 1 else 2 - k); var c := w.gen.cell(w.gen.index(home.x, home.y)); var p := w.gen.roadside(c, 0, a, 2.2); goal = Vector2(p.x, p.y); act = "idle"
		"enfant", "fille":
			if h < 7.5 or h > 20.2 or wet: inside = true
			elif h > 12 and h < 13: goal = home; act = "assis_mange"; tool = "dango"
			else: var k := t * .35 + (0.0 if role == "enfant" else PI); goal = work + Vector2(cos(k) * 2.6, sin(k * 1.7) * 1.0); act = "joue"
		"pecheur":
			if h < 5 or h > 20.4: inside = true
			else: goal = work; act = "peche"; tool = "rod"; if h > 12 and h < 12.8: act = "assis_mange"; tool = "fruit"
		_:
			if h < 5.2 or h > 20.6 or (wet and h > 19): inside = true
			elif h < 6.4 or h > 18.4 or wet: goal = home; act = "assis_the"; tool = "cup"
			elif h > 12 and h < 13.2: goal = home + Vector2(1.2, 0); act = "assis_mange"; tool = "fruit"
			else:
				var k := floorf(h * 2.0); goal = work + Vector2(sin(k * 2.3) * 9, cos(k * 1.7) * 5); act = "nourrit" if role == "eleveur" else "plante" if role == "fermiere" else "pioche"; tool = "hoe" if act == "pioche" else ""
	if inside: goal = home
	if tool != get_meta("tool", ""): set_meta("tool", tool); body.hold(tool)
func tick(dt: float, h: float, rain: float, p: Vector3) -> void:
	t += dt; talk -= dt; greeted -= dt; plan(h, rain)
	var here := Vector2(position.x, position.z); var v := goal - here; var far := position.distance_to(p); var stop := .25 if act != "joue" else .1
	if v.length() > 2.0 and far > 75: position.x = goal.x; position.z = goal.y; v = Vector2.ZERO
	var moving := v.length() > stop and talk < 0; var top := 2.6 if act == "joue" else .9 if role in ["papi", "mamie", "glacier"] else 1.25
	spd = move_toward(spd, minf(top, v.length() * 2 + .2) if moving else 0.0, dt * 4)
	if spd > .02 and moving: var dir := v.normalized(); position += Vector3(dir.x, 0, dir.y) * spd * dt; yaw = lerp_angle(yaw, atan2(dir.x, dir.y), 1 - exp(-dt * 6)); if act != "joue": position = w.collide(position, .22)
	position.y = w.height(position.x, position.z, position.y + 1.5 if absf(position.y) < 900 else 1e9)
	visible = not (inside and v.length() < .8); body.speed = spd
	var to := p - position; var near := far < 5.5 and visible; var pose := "idle"
	if moving: pose = "idle"
	elif act in ["idle", "joue"]: pose = "idle"
	else: pose = act
	if near and greeted < -40 and far < 4.5 and act != "peche": greeted = 2.6
	if greeted > 0 or talk > 0:
		if not pose.begins_with("assis"): yaw = lerp_angle(yaw, atan2(to.x, to.z), 1 - exp(-dt * 5))
		pose = gesture if talk > 0 and gesture != "" else "coucou" if greeted > 0 else pose
		if pose == "coucou" and act.begins_with("assis"): pose = act if t - floorf(t) < 0 else "coucou_assis"
	elif not moving and act != "joue": yaw = lerp_angle(yaw, face, 1 - exp(-dt * 3))
	body.set_pose(pose); body.hips_y = lerpf(body.hips_y, (-.30 if pose.begins_with("assis") or pose == "coucou_assis" else 0.0) * tall / 1.6, 1 - exp(-dt * 8)); rotation.y = yaw
	var la := Vector2.ZERO
	if near and not moving: var a := wrapf(atan2(to.x, to.z) - yaw, -PI, PI); if absf(a) < 1.6: la = Vector2(clampf(a, -.9, .9), .1 if tall > 1.4 else 0.0)
	body.look = body.look.lerp(la, 1 - exp(-dt * 5))
	if cart: cart.position = Vector3(.55, 0, .75)
