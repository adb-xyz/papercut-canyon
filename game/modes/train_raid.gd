extends Mode
# The train stands still in the picture while the land rolls past. Only the last pin can be pulled.
const PIN := [1.5, 1.9, 2.3, 2.8]
const TOPS := {"caboose": 2.0, "coach": 1.98, "flatcar_cargo": 0.86, "payroll_wagon": 1.92, "tender": 1.35, "locomotive": 1.6}
var cars: Array = [] # {node, id, x, top}, back to front
var lost := 0
var prog := 0.0
var rolling: Array = []
var leaving: Array = []
var station: Node3D
var beacon: Node3D
var land: Node3D
func rides(a: Actor) -> bool: return a.seat.team == 1
func setup() -> void:
	w.zmin = 1.55; w.zmax = 6.6; scroll = 6.5
	for n in w.scenery.get_children():
		var k := World.kind_of(n)
		if TOPS.has(k): cars.append({"node": n, "id": k, "x": n.position.x, "top": TOPS[k]}); w.drop_wall(n)
		elif k == "station": station = n; n.position.x = 60.0; w.drop_wall(n)
		elif k in ["sun"]: pass
		else: rolling.append({"n": n, "k": 1.0 if n.position.z > -7.5 else (0.03 if k.begins_with("cloud") else 0.09), "track": k == "track_straight"}); w.drop_wall(n)
	cars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	beacon = w.prop("marker_indian", Vector3.ZERO, 0, 0.9); w.crate_spots = [Vector3(-3, 0, 3.6), Vector3(3, 0, 3.6)]
func pin_x() -> float: return (cars[0].x + cars[1].x) / 2.0 if cars.size() > 1 else 0.0
func deck_from() -> float: return cars[0].x - 1.8
func deck_to() -> float: return 7.9
func deck_y(x: float) -> float:
	for c in cars: if absf(x - c.x) < (1.2 if c.id == "tender" else 2.0): return c.top
	return 0.75
func step(dt: float) -> void:
	for r in rolling:
		r.n.position.x -= scroll * r.k * dt
		if r.track: if r.n.position.x < -17.0: r.n.position.x += 34.0
		elif r.n.position.x < (-19.0 if r.k == 1.0 else -26.0): r.n.position.x += 38.0 if r.k == 1.0 else 52.0
	if w.t > w.secs - 6.0: station.position.x = 11.0 + (w.secs - w.t) * 7.0; scroll = 6.5 if w.t < w.secs - 2.0 else maxf(0.5, (w.secs - w.t) * 3.2)
	for c in leaving: c.v += dt * 3.0; c.node.position.x -= c.v * dt; if c.node.position.x < -26.0: c.node.visible = false
	prog = maxf(0.0, prog - dt * 0.12)
	beacon.position = Vector3(pin_x(), deck_y(pin_x()) + 0.1 + absf(sin(w.t * 4.0)) * 0.25, 0); beacon.rotation.y = w.t * 2.0
	for a in w.actors:
		if a.deck and a.position.x < deck_from() + 0.2: a.position.x = deck_from() + 0.4
		if a.deck and a.seat.team == 0: a.seat.add("guard", dt * 0.2)
	for t in w.things: if t is Patch and not t.kind == "strike": t.position.x -= scroll * 0.35 * dt
func hold(a: Actor, dt: float, held: bool) -> bool:
	if not held or a.seat.team != 1 or not a.deck or absf(a.position.x - pin_x()) > 1.1 or not a.able(): return false
	prog += dt / (PIN[lost] * [1.0, 1.0, 1.18, 1.65, 1.65][Game.team(0).size()]); a.channel = clampf(prog, 0.01, 1.0)
	if prog >= 1.0: a.seat.add("wagon"); a.say("Loose!", 1.0); uncouple()
	return true
func uncouple() -> void:
	prog = 0.0; lost += 1; var c: Dictionary = cars.pop_front(); c.v = 0.5; leaving.append(c); w.sound("clang", c.node.position); w.shake = 0.6
	w.puff(Vector3(c.x + 2.0, 1.2, 0), "steam_puff", 1.6)
	for a in w.actors:
		a.channel = 0.0
		if a.deck and a.position.x < deck_from(): fall(a, 2.0)
	if lost >= 4: w.finish(1)
func fall(a: Actor, z: float) -> void:
	if not a.deck: return
	a.deck = false; a.position.z = z; a.stun = maxf(a.stun, 0.6); w.puff(a.position, "dust_cloud", 0.8)
func on_hit(a: Actor, _who: Actor, force: float) -> void: if a.deck and force > 5.0: fall(a, 1.9)
func on_spawn(a: Actor) -> void:
	if a.seat.team == 0: a.deck = true; a.position = Vector3(6.6 if w.t > 0.1 else clampf(a.position.x, pin_x() + 0.5, 7.0), 1.9, 0)
func on_off(a: Actor, h: Horse) -> void: h.position.z = maxf(h.position.z, 1.7)
func can_mount(a: Actor, h: Horse) -> bool: return h.rider == null and h.owner_actor == a and not a.deck
func interact(a: Actor) -> bool:
	if a.deck: return false
	if a.position.z < 3.0 and a.position.x > deck_from() and a.position.x < deck_to():
		if a.mount: a.get_off()
		a.deck = true; a.position.z = 0.0; a.mounting = 0.0; w.sound("mount", a.position); return true
	return false
func pace(a: Actor) -> float: return 0.72 if a.deck else (0.85 if not a.mount else 1.0)
func score(t: int) -> String: return "Wagons %d of 4" % (4 - lost) if t == 0 else "Loosed %d of 4" % lost
func winner() -> int: return 0
func hint(a: Actor) -> String: return "Hold to pull the pin" if a.seat.team == 1 and a.deck and absf(a.position.x - pin_x()) < 1.1 else ("Climb aboard" if not a.deck and a.position.z < 3.0 else "")
func focus() -> Array: return [Vector3(pin_x(), 2, 0)]
func plan(a: Actor) -> Dictionary:
	var x := pin_x(); var i := Game.team(a.seat.team).find(a.seat)
	if a.seat.team == 1:
		if a.deck:
			var ok := absf(a.position.x - x) < 0.8; return {"go": Vector3(x, 0, 0), "hold": ok, "fight": 0.25 if ok else 0.4, "chase": false, "near": 0.4, "loot": false}
		if i % 2 == 1 and Game.team(1).size() > 1: # every second rider covers the others from horseback
			if a.mount == null and a.own_horse.rider == null: return {"go": a.own_horse.position, "act": Thing.gap(a.own_horse.position, a.position) < 1.5, "fight": 0.4, "chase": false}
			if fmod(w.t, 24.0) < 14.0: return {"go": Vector3(x - 1.0, 0, 3.4 + i * 0.5), "fight": 0.9, "chase": false}
		return {"go": Vector3(x - 1.2, 0, 1.6), "act": a.position.z < 2.6 and absf(a.position.x - x) < 2.5, "fight": 0.25, "chase": false, "near": 0.3}
	if a.deck: return {"go": Vector3(x + 0.9 + i * 0.9, 0, 0), "fight": 0.8, "chase": false, "near": 0.3, "loot": false}
	return {"go": Vector3(clampf(a.position.x, x + 1, 7), 0, 1.6), "act": a.position.z < 2.8, "fight": 0.2, "chase": false, "loot": false}
