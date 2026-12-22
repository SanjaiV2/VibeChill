class_name Avatar extends Node3D
## Anime un personnage : marche, course, repos, assis, coucou... par mélange de poses.
var skel: Skeleton3D
var mesh: MeshInstance3D
var bones := {}
var rest := {}
var phase := 0.0
var t := 0.0
var speed := 0.0
var pose := "idle"
var cur := {}
var hips_y := 0.0
var item_s := 1.25
var look := Vector2.ZERO
static var mat: ShaderMaterial

static func make(model: String) -> Avatar:
	var a := Avatar.new(); var s: Node3D = load("res://assets/models/%s.glb" % model).instantiate(); a.add_child(s)
	a.skel = s.find_children("*", "Skeleton3D", true, false)[0]; a.mesh = s.find_children("*", "MeshInstance3D", true, false)[0]
	if not mat: mat = ShaderMaterial.new(); mat.shader = load("res://shaders/toon.gdshader")
	a.mesh.material_override = mat
	for i in a.skel.get_bone_count(): var n := a.skel.get_bone_name(i); a.bones[n] = i; a.rest[n] = a.skel.get_bone_global_rest(i).basis.get_rotation_quaternion(); a.cur[n] = Vector3.ZERO
	a.t = randf() * 10.0
	return a

# Rotations en radians autour des axes du corps : x = avant/arrière, y = vrille, z = côté
func targets() -> Dictionary:
	var o := {}; var breath := sin(t * 1.9)
	var g := clampf(speed / 1.6, 0, 1); var run := clampf((speed - 2.0) / 2.6, 0, 1)
	var s := sin(phase); var c := cos(phase)
	var sw := lerpf(.52, .88, run) * g
	o.spine = Vector3(.03 + run * .16 + breath * .012, s * .07 * g, 0); o.chest = Vector3(run * .06 + breath * .015, s * .10 * g, 0)
	o.head = Vector3(-.03 - run * .14 - breath * .01 + look.y, look.x - s * .12 * g, sin(t * .7) * .03 * (1.0 - g))
	o.hips = Vector3(0, -s * .10 * g, c * .035 * g)
	o.legL = Vector3(-s * sw, 0, 0); o.legR = Vector3(s * sw, 0, 0)
	o.shinL = Vector3((maxf(0.0, c) * lerpf(.85, 1.5, run) + .06) * g, 0, 0); o.shinR = Vector3((maxf(0.0, -c) * lerpf(.85, 1.5, run) + .06) * g, 0, 0)
	o.footL = Vector3(-o.legL.x * .35 - maxf(0.0, s) * .15 * g, 0, 0); o.footR = Vector3(-o.legR.x * .35 - maxf(0.0, -s) * .15 * g, 0, 0)
	o.armL = Vector3(s * sw * .85, 0, .10 + breath * .01 + run * .10); o.armR = Vector3(-s * sw * .85, 0, -.10 - breath * .01 - run * .10)
	o.foreL = Vector3(-.12 - g * .18 - run * 1.1, 0, 0); o.foreR = Vector3(-.12 - g * .18 - run * 1.1, 0, 0)
	if pose != "idle": _pose(o, g)
	return o

func _pose(o: Dictionary, g: float) -> void:
	var w := sin(t * 7.0)
	match pose:
		"assis", "assis_the", "assis_mange", "coucou_assis":
			o.legL = Vector3(-1.45, .10, .05); o.legR = Vector3(-1.45, -.10, -.05); o.shinL = Vector3(1.35 + sin(t * 1.6) * .10, 0, 0); o.shinR = Vector3(1.35 - sin(t * 1.6) * .10, 0, 0); o.footL = Vector3(.1, 0, 0); o.footR = Vector3(.1, 0, 0)
			o.spine.x = -.04; o.armL = Vector3(-.42, 0, .10); o.armR = Vector3(-.42, 0, -.10); o.foreL = Vector3(-.45, 0, 0); o.foreR = Vector3(-.45, 0, 0); o.head = Vector3(-.08 + look.y, look.x + sin(t * .3) * .12, sin(t * .5) * .05)
			if pose == "coucou_assis": o.armR = Vector3(0, 0, -2.45); o.foreR = Vector3(0, 0, -.15 + w * .38)
			elif pose != "assis": var k := smoothstep(.2, .8, sin(t * (.9 if pose == "assis_the" else 3.2))); o.armR = Vector3(-.75 - k * .5, 0, .25); o.foreR = Vector3(-1.1 - k * .75, 0, 0); o.head.x += k * -.05
		"coucou": o.armR = Vector3(0, 0, -2.45); o.foreR = Vector3(0, 0, -.15 + w * .38); o.head.z = .08
		"donne": o.armR = Vector3(-1.25, .2, 0); o.foreR = Vector3(-.25, 0, 0); o.spine.x = .16
		"tient": o.armR = Vector3(-.55, 0, -.05); o.foreR = Vector3(-1.35, 0, 0)
		"boit": o.armR = Vector3(-1.35, .35, 0); o.foreR = Vector3(-1.75, 0, 0); o.head = Vector3(-.32, 0, 0)
		"parapluie": o.armR = Vector3(-.75, .1, -.02); o.foreR = Vector3(-1.45, 0, 0)
		"caresse": o.legL = Vector3(-1.75, .2, .1); o.shinL = Vector3(2.0, 0, 0); o.legR = Vector3(-.75, 0, 0); o.shinR = Vector3(1.95, 0, 0); o.footL = Vector3(-.2, 0, 0); o.footR = Vector3(.6, 0, 0); o.spine = Vector3(.38, 0, 0); o.chest.x = .15; o.armR = Vector3(-.95 + sin(t * 3.4) * .16, 0, .1); o.foreR = Vector3(-.35, 0, 0); o.armL = Vector3(-.5, 0, .1); o.foreL = Vector3(-.9, 0, 0); o.head.x = .12
		"penche": o.spine.x = .55; o.chest.x = .25; o.head.x = .1
		"prie": o.spine.x = .22; o.head.x = .25; o.armL = Vector3(-1.0, 0, -.42); o.armR = Vector3(-1.0, 0, .42); o.foreL = Vector3(-1.05, 0, -.25); o.foreR = Vector3(-1.05, 0, .25)
		"lance": var k := smoothstep(.0, 1.0, fposmod(t - pose_t, 9.0) / .45); o.armR = Vector3(lerpf(1.0, -1.35, k), 0, -.7); o.foreR = Vector3(lerpf(-1.5, -.1, k), 0, 0); o.spine.y = lerpf(-.6, .45, k); o.legL.x = -.35; o.legR.x = .3; o.spine.x = .2
		"attrape": o.armR = Vector3(-2.5, 0, -.1); o.armL = Vector3(-2.3, 0, .1); o.foreR = Vector3(-.2, 0, 0); o.foreL = Vector3(-.2, 0, 0); o.head.x = -.35
		"saut": o.legL = Vector3(-.95, 0, .12); o.legR = Vector3(-.65, 0, -.12); o.shinL = Vector3(1.3, 0, 0); o.shinR = Vector3(1.1, 0, 0); o.armL = Vector3(-.4, 0, 1.25); o.armR = Vector3(-.4, 0, -1.25)
		"photo": o.armR = Vector3(-.5, 0, -1.15); o.foreR = Vector3(-.3, 0, -1.95); o.head.z = .14; o.legR = Vector3(.0, 0, -.1); o.hips.z = .05
		"pioche": var k := smoothstep(-.3, .9, sin(t * 2.6)); o.spine.x = lerpf(.55, .15, k); o.armR = Vector3(lerpf(-.7, -2.3, k), 0, .15); o.armL = Vector3(lerpf(-.9, -2.2, k), 0, -.35); o.foreR = Vector3(-.4, 0, 0); o.foreL = Vector3(-.5, 0, 0); o.legL.x = -.3; o.legR.x = .22; o.shinL.x = .25
		"plante": var k := .5 + .5 * sin(t * 1.7); o.spine.x = .75; o.chest.x = .35; o.head.x = -.2; o.armR = Vector3(-.9 - k * .35, 0, .1); o.armL = Vector3(-.8, 0, 0); o.foreL = Vector3(-.6, 0, 0); o.legL.x = -.25; o.shinL.x = .35; o.shinR.x = .2
		"peche": o.armR = Vector3(-.65 + sin(t * .8) * .04, 0, .05); o.foreR = Vector3(-.85, 0, 0); o.armL = Vector3(-.60, 0, -.2); o.foreL = Vector3(-.95, 0, -.1)
		"arrose": o.armR = Vector3(-.65 + sin(t * 1.2) * .08, sin(t * .8) * .25, 0); o.foreR = Vector3(-.55, 0, 0); o.spine.x = .14; o.head.x = .18
		"sert": o.armR = Vector3(-.75 + w * .06, .15, 0); o.foreR = Vector3(-1.0, 0, 0); o.armL = Vector3(-.7, -.1, 0); o.foreL = Vector3(-1.0, 0, 0); o.head.x = .1
		"nourrit": var k := fposmod(t * .6, 1.0); o.armR = Vector3(-.8 - smoothstep(.0, .3, k) * .5 + smoothstep(.5, .9, k) * .5, 0, -.3); o.foreR = Vector3(-.5, 0, 0); o.spine.x = .12
		"crie": o.armL = Vector3(-1.9, 0, .2); o.armR = Vector3(-1.9, 0, -.2); o.foreL = Vector3(-1.4, 0, 0); o.foreR = Vector3(-1.4, 0, 0)

var pose_t := 0.0
func set_pose(p: String) -> void:
	if p != pose: pose = p; pose_t = t
func hand() -> Vector3: return to_global(skel.get_parent().transform * (skel.transform * skel.get_bone_global_pose(bones.handR)).origin) if skel.get_parent() != self else to_global((skel.transform * skel.get_bone_global_pose(bones.handR)).origin)
var item: MeshInstance3D
func hold(n: String, tint := Color(0, 0, 0, 0)) -> void:
	if item: item.queue_free(); item = null
	if n == "": return
	item = Place.prop(n, tint); item.top_level = true; add_child(item)

func _process(dt: float) -> void:
	t += dt
	phase += dt * (speed * lerpf(4.6, 3.1, clampf((speed - 2.0) / 2.6, 0, 1)))
	var o := targets(); var k := 1.0 - exp(-dt * 14.0)
	for n in o:
		if not bones.has(n): continue
		cur[n] = cur[n].lerp(o[n], k)
		var e: Vector3 = cur[n]; var q := Quaternion(Vector3.UP, e.y) * Quaternion(Vector3.FORWARD, -e.z) * Quaternion(Vector3.RIGHT, e.x)
		var i: int = bones[n]; var par := skel.get_bone_parent(i); var pr := Quaternion.IDENTITY if par < 0 else skel.get_bone_global_rest(par).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(i, pr.inverse() * q * rest[n])
	var g := clampf(speed / 1.6, 0, 1)
	if item: item.global_position = hand() + Vector3(0, -.02, 0) + global_basis.z * .03; item.global_basis = Basis(Vector3.UP, global_rotation.y + (0.0 if pose != "pioche" else 0.0)) * Basis(Vector3.RIGHT, 0.0 if pose != "pioche" else lerpf(1.5, -.2, smoothstep(-.3, .9, sin(t * 2.6)))) * Basis.from_scale(Vector3.ONE * item_s)
	skel.position.y = absf(cos(phase)) * .028 * g - .012 * g + hips_y
