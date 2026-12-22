extends Mode
# The herd walks while riders escort it. Cowboys lasso animals and drag them to their corral.
const PEN := Vector3(1.0, 0, 5.6)
const END := 12.2
const NEED := 5
var herd: Array = []
var total := 0
var front := -5.0
var rustled := 0
var out := 0
func rides(_a: Actor) -> bool: return true
func setup() -> void:
	w.zmin = -3.1; w.zmax = 7.3; w.take("bison"); w.take("rock_flat")
	w.prop("camp_dropoff", PEN + Vector3(0, 0.02, 0), 0, 1.4); w.add_wall(w.prop("banner_cowboy", PEN + Vector3(1.7, 0, 0.4)))
	var at := [Vector3(0, 0, 0.8), Vector3(-1.6, 0, 2.2), Vector3(-1.8, 0, -0.6), Vector3(-3.4, 0, 1.4), Vector3(-3.6, 0, 3.0), Vector3(-5.2, 0, 0.4), Vector3(-5.2, 0, 2.2), Vector3(-1.4, 0, 3.8), Vector3(-3.4, 0, -0.6)]
	for i in at.size():
		var b := Beast.new("bison_calf" if i in [3, 5, 8] else "bison"); b.herd = true; b.slot = at[i]; b.team = 1; w.put(b, at[i] + Vector3(front, 0, 0)); b.rotation.y = PI / 2; herd.append(b)
	total = herd.size()
func escorts() -> int:
	return w.actors.filter(func(a: Actor) -> bool: return a.seat.team == 1 and a.able() and absf(a.position.x - front + 2.0) < 5.5 and not a.position.z > 6.0).size()
func step(dt: float) -> void:
	var n := escorts(); front += dt * [1.6, 1.6, 1.6, 1.6, 1.7][Game.team(0).size()] * (0.07 + 0.25 * minf(1.0, float(n) / maxf(1.0, Game.team(1).size() * 0.5)))
	for a in w.actors: if a.seat.team == 1 and a.able() and absf(a.position.x - front + 2.0) < 5.5: a.seat.add("escort", dt)
	for b in herd:
		if b.home: continue
		var v := Vector3.ZERO
		if b.tow:
			var q = Thing.flat(b.tow.position - b.position)
			v = q.normalized() * minf(6.0, (q.length() - 1.7) * 4.0) if q.length() > 1.7 else Vector3.ZERO
			if Thing.gap(b.position, PEN) < 1.9:
				b.home = true; rustled += 1; b.tow.seat.add("rustle"); b.tow.say("Rustled!", 0.9); b.tow.tow = null; b.tow = null; w.sound("coin", b.position); w.puff(b.position + Vector3(0, 1, 0), "dust_cloud", 1.4); b.dead = true
				if rustled > total - NEED: w.finish(0); return
				continue
		else:
			var q: Vector3 = Vector3(front, 0, 0) + b.slot - b.position; v = Thing.flat(q) * 1.1; v = v.limit_length(3.2)
			if b.position.x > END - 1.0:
				b.home = true; out += 1; b.dead = true; w.puff(b.position + Vector3(0, 1, 0), "dust_cloud", 1.2); w.sound("coin", b.position)
				if out >= NEED: w.finish(1); return
				continue
		b.vel = b.vel.lerp(v, 1.0 - exp(-5.0 * dt)); b.position += b.vel * dt
		if b.vel.length() > 0.12: b.rotation.y = lerp_angle(b.rotation.y, atan2(b.vel.x, b.vel.z), 1.0 - exp(-6.0 * dt))
		b.show_speed(b.vel.length() * 1.8)
	draw_ropes()
var ropes := {}
func draw_ropes() -> void:
	for b in herd:
		var on: bool = is_instance_valid(b) and b.tow != null
		if on and not ropes.has(b): var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(0.05, 0.05, 1); x.material = load("res://materials/paper_d3a368.tres"); m.mesh = x; w.add_child(m); ropes[b] = m
		if not on: if ropes.has(b): ropes[b].queue_free(); ropes.erase(b); continue
		else: continue
		var p: Vector3 = b.tow.position + Vector3(0, 1.7, 0); var q: Vector3 = b.position + Vector3(0, 0.9, 0); ropes[b].transform = Transform3D(Basis.looking_at((p - q).normalized()).scaled_local(Vector3(1, 1, p.distance_to(q))), (p + q) / 2)
	herd = herd.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.dead)
func on_lasso(b: Beast, a: Actor) -> bool:
	if a.seat.team != 0 or b.tow or b.home or a.tow: return false
	b.tow = a; a.tow = b; w.sound("neigh", b.position); return true
func pace(a: Actor) -> float: return [0.2, 0.19, 0.19, 0.2, 0.16][Game.team(0).size()] if a.tow else 1.0
func score(t: int) -> String: return "Rustled %d of %d" % [rustled, total - NEED + 1] if t == 0 else "Safe %d of %d" % [out, NEED]
func winner() -> int: return 0
func focus() -> Array: return [Vector3(front, 1, 0)]
func plan(a: Actor) -> Dictionary:
	if not a.mount: return {"go": a.own_horse.position, "act": Thing.gap(a.own_horse.position, a.position) < 1.5, "fight": 0.3}
	if a.seat.team == 0:
		if a.tow: return {"go": PEN, "fight": 0.0, "near": 0.1, "loot": false}
		var best: Beast = null; var d := 99.0
		for b in herd: if not b.tow and not b.home: var q = Thing.gap(b.position, a.position); if q < d: d = q; best = b
		if best == null: return {"fight": 0.9}
		var p := {"go": best.position + Thing.flat(a.position - best.position).normalized() * 3.6, "fight": 0.12, "chase": false}
		if Game.team(0).size() >= 3 and Game.team(0).find(a.seat) == 0: p.fight = 0.8
		if d < 5.0: p.tool = Thing.flat(best.position - a.position)
		return p
	for o in w.actors: if o.tow and Thing.gap(o.position, a.position) < 11.0: return {"go": o.position + Thing.flat(a.position - o.position).normalized() * 3.0, "fight": 0.95, "chase": false}
	var i := Game.team(1).find(a.seat); return {"go": Vector3(front - 1.0 - i * 1.3, 0, [4.4, -2.2, 5.2, 4.0][i % 4]), "fight": 0.55, "chase": false}
