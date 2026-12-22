extends Mode
# Carry nuggets from the river to your camp.
const CAMP := [Vector3(-8.6, 0, 2.6), Vector3(8.6, 0, 2.6)]
const MAX := 6
var gold := [0, 0]
var next_t := 0.0
var piles: Array = []
func setup() -> void:
	w.take("nugget"); w.take("gold_pile")
	for i in 2: piles.append(w.prop("gold_pile", CAMP[i] + Vector3(0, 0.05, 0), 0, 0.3))
	for i in 7: sprout(true)
func sprout(now := false) -> void:
	var r := w.rng.randf(); var n := Loot.nugget(1 if r < 0.45 else (2 if r < 0.8 else 3))
	w.put(n, w.push_out(Vector3(w.rng.randf_range(-2.4, 2.4), 0, w.rng.randf_range(-2.0, 6.6)), 0.4))
	if not now: w.puff(n.position, "steam_puff", 0.4)
func nuggets() -> Array: return w.things.filter(func(t: Thing) -> bool: return t is Loot and t.kind == "nugget" and not t.held)
func step(dt: float) -> void:
	next_t -= dt
	if next_t <= 0.0: next_t = 1.5; if nuggets().size() < 5 + w.actors.size() / 2: sprout()
	for a in w.actors:
		if a.bag.size() and Thing.gap(a.position, CAMP[a.seat.team]) < 1.35:
			gold[a.seat.team] += a.load_n; a.seat.add("gold", a.load_n); a.say("+%d" % a.load_n, 0.7); w.sound("coin", a.position)
			for n in a.bag: n.dead = true; n.visible = false
			a.bag.clear(); a.load_n = 0; piles[a.seat.team].scale = Vector3.ONE * minf(1.5, 0.3 + gold[a.seat.team] * 0.025)
func pace(a: Actor) -> float: return maxf(0.45, 1.0 - (0.10 if a.seat.team == 0 else 0.06) * a.load_n) * (0.75 if absf(a.position.x) < 0.9 and a.position.z > -2.4 else 1.0)
func closest(a: Actor, r: float) -> Loot:
	var best: Loot = null; var d := r
	for n in nuggets(): if a.load_n + n.worth <= MAX and Thing.gap(n.position, a.position) < d: d = Thing.gap(n.position, a.position); best = n
	return best
func interact(a: Actor) -> bool:
	var n := closest(a, 1.3)
	if n: grab(a, n)
	return n != null
func grab(a: Actor, l: Loot) -> void:
	if l.held or a.load_n + l.worth > MAX: return
	l.held = a; a.bag.append(l); a.load_n += l.worth; w.sound("grab", a.position)
func score(t: int) -> String: return "Gold %d" % gold[t]
func winner() -> int: return -1 if gold[0] == gold[1] else (0 if gold[0] > gold[1] else 1)
func hint(a: Actor) -> String: return "Load %d of %d" % [a.load_n, MAX] if a.load_n else ""
func plan(a: Actor) -> Dictionary:
	var n := closest(a, 30.0); var b := a.brain
	if not b.has("cap"): b.cap = w.rng.randi_range(3, 5)
	if a.load_n >= b.cap or (a.load_n and (n == null or w.secs - w.t < 9.0)): return {"go": CAMP[a.seat.team], "fight": 0.1, "loot": false}
	if n == null: return {"go": Vector3(0, 0, 2), "fight": 0.8}
	# the others prefer a nugget no mate is closer to
	var mine := n; var best := 99.0
	for q in nuggets():
		if a.load_n + q.worth > MAX: continue
		var d = Thing.gap(q.position, a.position) - q.worth * 0.8
		for m in w.actors: if m != a and m.seat.team == a.seat.team and Thing.gap(q.position, m.position) < Thing.gap(q.position, a.position): d += 3.0
		if d < best: best = d; mine = q
	return {"go": mine.position, "near": 0.2, "act": Thing.gap(mine.position, a.position) < 1.1, "fight": 0.45, "loot": a.load_n == 0}
