class_name Shot
extends Thing
# A thrown lasso loop, arrow, pie, horseshoe or dynamite stick.
var kind := "arrow"
var dir := Vector3.FORWARD
var speed := 17.0
var left := 8.0
var flown := 0.0
var wide := false
var fuse := 0.0
var rope: MeshInstance3D
var start_y := 0.9
var hit_list: Array = []

func _init(k: String) -> void:
	kind = k
	var m := Data.model({"lasso": "lasso_loop", "arrow": "blunt_arrow", "pie": "custard_pie", "horseshoe": "horseshoe", "dynamite": "dynamite"}[k]); add_child(m)
	if k == "lasso":
		var r := m.find_child("Rope", true, false) as Node3D
		if r: r.visible = false
		rope = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.05, 0.05, 1.0); b.material = load("res://materials/paper_d3a368.tres"); rope.mesh = b; rope.top_level = true; add_child(rope)
	if k in ["pie", "horseshoe"]: m.scale = Vector3.ONE * 0.8

func step(dt: float) -> void:
	if kind == "dynamite":
		fuse -= dt; var q := clampf(flown / maxf(left, 0.1), 0, 1)
		if q < 1.0: position += dir * speed * dt; flown += speed * dt
		position.y = sin(q * PI) * 2.0 + 0.1 + start_y * (1.0 - q) * 0.5; rotation.x += dt * 9.0 * (1.0 - q)
		if fuse <= 0.0: dead = true; w.blast(position, 2.7, 2, by)
		return
	var d := speed * dt; position += dir * d; flown += d; left -= d
	rotation.y = atan2(dir.x, dir.z)
	if kind == "horseshoe": rotation.x += dt * 14.0
	if rope: # a straight cord back to the thrower
		var a := by.position + Vector3(0, 0.9, 0); var b := position + Vector3(0, 0.1, 0); var v := b - a
		if v.length() > 0.2: rope.global_transform = Transform3D(Basis.looking_at(v.normalized()).scaled_local(Vector3(1, 1, v.length())), (a + b) / 2.0)
	var reach := 0.75 if kind == "lasso" else 0.6
	if wide: reach = 1.9
	for a in w.actors:
		if a.seat.team == by.seat.team or a in hit_list or not a.touchable(): continue
		if gap(a.position, position) < reach + (0.3 if a.mount else 0.0): hit_list.append(a); strike(a); if not wide: return
	if kind == "lasso":
		for t in w.things:
			if t is Loot and not t.held and gap(t.position, position) < reach: t.fly_to(by); finish(); if not wide: return
			if t is Beast and t.herd and not t in hit_list and gap(t.position, position) < reach + 0.4 and w.mode.on_lasso(t, by): hit_list.append(t); finish(); if not wide: return
		for h in w.horses: if h.rider == null and not by.mount and w.mode.can_mount(by, h) and gap(h.position, position) < reach + 0.4: h.called = by; finish(); return
	for t in w.things: if t is Decoy and t.team != by.seat.team and gap(t.position, position) < reach + 0.2: t.pop(); dead = true; return
	if left <= 0.0 or w.wall_at(position, by.seat.team) or absf(position.x) > 16.0: finish()

func finish() -> void:
	if kind != "lasso" or not wide or left <= 0.0: dead = true

func strike(a: Actor) -> void:
	match kind:
		"lasso": a.lassoed(by); by.seat.best("lasso", flown)
		"arrow": a.hit(by, 1, dir * 7.5); by.seat.best("arrow", flown)
		"horseshoe": a.hit(by, 1, dir * 9.0); w.sound("clang", position)
		"pie": a.hit(by, 0, dir * 2.0); a.stun = maxf(a.stun, 1.3); a.seat.add("pied"); by.seat.add("pie"); w.puff(a.position + Vector3(0, 1, 0), "steam_puff", 0.6); w.sound("splat", position)
	if not wide: dead = true
