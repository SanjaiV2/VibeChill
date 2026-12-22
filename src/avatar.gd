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
	return o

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
	skel.position.y = absf(cos(phase)) * .028 * g - .012 * g + hips_y
