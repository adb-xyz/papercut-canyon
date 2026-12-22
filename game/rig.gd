class_name Rig
extends Node3D
# Moves a paper character: the arms, legs, torso and head turn at their pivots, nothing bends.
var torso: Node3D; var head: Node3D; var arm_l: Node3D; var arm_r: Node3D; var leg_l: Node3D; var leg_r: Node3D
var rest := {}
var faces := {}
var face := ""
var phase := 0.0
var speed := 0.0
var riding := false
var pose := "" # "", ko, cheer, frozen, slide, carry, pull, draw
var swing := 0.0 # counts down while a throw or shove plays
var ghost: StandardMaterial3D
var look := ""
var ch := ""

func setup(id: String, worn := {}) -> Rig:
	ch = id
	var m := Data.model(id); add_child(m)
	torso = m.find_child("Torso", true, false); head = m.find_child("Head", true, false)
	arm_l = m.find_child("ArmL", true, false); arm_r = m.find_child("ArmR", true, false); leg_l = m.find_child("LegL", true, false); leg_r = m.find_child("LegR", true, false)
	var roll := m.find_child("Blanket", true, false)
	if id == "rider" and roll: roll.visible = false
	if arm_r == null: arm_r = Node3D.new(); torso.add_child(arm_r) # the Herder's right arm is under the robe
	for n in [torso, head, arm_l, arm_r, leg_l, leg_r]: rest[n] = n.transform
	for n in m.find_children("*", "", true, false): n.owner = null
	var plain := Node3D.new(); head.add_child(plain)
	for c in head.get_children(): if c != plain: c.reparent(plain, false)
	faces["neutral"] = plain
	for f in ["cheer", "dizzy"]:
		var src := Data.model("head_%s_%s" % [id, f]); var h: Node3D = src.find_child("Head", true, false)
		Data.lift(src, h); head.add_child(h); src.free(); h.visible = false; faces[f] = h
	if worn.get("hat", "") != "":
		var top := Vector3(0, 46, 0)
		for f in faces.values():
			for n in ["Hat", "Cap"]: var old: Node3D = f.find_child(n + "*", true, false) if not f is MeshInstance3D else null; if old and not old is MeshInstance3D: top = old.position; old.visible = false
		wear("hat_" + worn.hat, head, top)
	if worn.get("bandana", "") != "": wear("bandana_" + worn.bandana, torso, head.position + Vector3(0, -14, 0))
	expression("neutral"); return self

func wear(id: String, on: Node3D, at: Vector3) -> void:
	var src := Data.model(id); var b: Node3D = src.find_child("Body", true, false); Data.lift(src, b); src.free(); b.transform = Transform3D(Basis(), at); on.add_child(b)

func expression(f: String) -> void:
	if f == face: return
	face = f
	for k in faces: faces[k].visible = k == f

# "" is solid, "ghost" is nearly invisible, "ice" is frozen paper.
func tint(k: String) -> void:
	if k == look: return
	look = k; var m: StandardMaterial3D = null
	if k != "":
		m = StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0.13) if k == "ghost" else Color(0.45, 0.85, 1.0, 0.5)
	for g in find_children("*", "MeshInstance3D", true, false):
		g.material_override = m if k == "ghost" else null
		g.material_overlay = m if k == "ice" else null

func turn(n: Node3D, r: Vector3, k: float) -> void:
	var goal: Transform3D = rest[n]; goal.basis = goal.basis * Basis.from_euler(r)
	n.transform = n.transform.interpolate_with(goal, k)

func animate(dt: float) -> void:
	var k := 1.0 - exp(-14.0 * dt); swing = maxf(0.0, swing - dt)
	if pose == "frozen": return
	phase += dt * (3.0 + speed * 2.1)
	var s := sin(phase); var a := clampf(speed / 4.0, 0.0, 1.0)
	var al := Vector3(s * 0.75 * a, 0, 0); var ar := Vector3(-s * 0.75 * a, 0, 0); var ll := Vector3(-s * 0.7 * a, 0, 0); var lr := Vector3(s * 0.7 * a, 0, 0)
	var to := Vector3(0.12 * a, 0, sin(phase * 0.5) * 0.02); var he := Vector3(0, 0, s * 0.03)
	var y := absf(cos(phase)) * 0.07 * a + sin(phase * 0.6) * 0.01 * (1.0 - a)
	var tilt := Vector3.ZERO
	if riding:
		ll = Vector3(-1.15, 0, 0.5); lr = Vector3(-1.15, 0, -0.5); al = Vector3(-0.7 + s * 0.15, 0, 0); ar = Vector3(-0.7 - s * 0.15, 0, 0); to = Vector3(0.2 * a, 0, 0); y = absf(s) * 0.09 * a
	match pose:
		"ko": tilt = Vector3(-PI / 2, 0, 0); al = Vector3(0, 0, 1.5); ar = Vector3(0, 0, -1.5); ll = Vector3(0, 0, 0.45); lr = Vector3(0, 0, -0.45); to = Vector3.ZERO; y = 0.16
		"cheer": al = Vector3(0, 0, 2.5 + sin(phase * 3.0) * 0.3); ar = Vector3(0, 0, -2.5 + sin(phase * 3.0) * 0.3); y = absf(sin(phase * 1.6)) * 0.3
		"slide": al = Vector3(0, 0, 1.6 + s * 0.3); ar = Vector3(0, 0, -1.6 + s * 0.3); ll = Vector3(-0.4, 0, 0.2); lr = Vector3(0.4, 0, -0.2); to = Vector3(-0.25, 0, s * 0.2)
		"carry": al = Vector3(-2.7, 0, 0.1); ar = Vector3(-2.7, 0, -0.1)
		"pull": al = Vector3(-0.7 + sin(phase * 4.0) * 0.3, 0, 0); ar = al; to = Vector3(0.7 + sin(phase * 4.0) * 0.12, 0, 0)
		"draw": ar = Vector3(-1.5, 0, 0); al = Vector3(0.1, 0, 0.3)
		"ready": ar = Vector3(0.15, 0, -0.35); al = Vector3(0.15, 0, 0.35); ll = Vector3(0, 0, 0.12); lr = Vector3(0, 0, -0.12)
	if swing > 0.0 and pose != "ko":
		var q := 1.0 - swing / 0.32; ar = Vector3(lerpf(-2.9, -0.6, q), 0, 0); to.x += 0.3 * sin(q * PI)
		k = 1.0 - exp(-40.0 * dt)
	turn(torso, to, k); turn(head, he, k); turn(arm_l, al, k); turn(arm_r, ar, k); turn(leg_l, ll, k); turn(leg_r, lr, k)
	var m := get_child(0) as Node3D
	m.rotation = m.rotation.lerp(tilt, k); m.position.y = lerpf(m.position.y, y, k)
