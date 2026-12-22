extends Mode
# Drive your own herd into your corral. Animals run from riders.
const GATE := [Vector3(6, 0, -3), Vector3(6, 0, 5)]
const N := 6
var shout := {}
var lead := -1 # who reached the current count first; settles a level score
func rides(_a: Actor) -> bool: return true
func setup() -> void:
	w.zmin = -5.4; w.zmax = 7.4; w.take("longhorn"); w.take("bison"); w.take("hay_bale")
	for t in 2: for i in N:
		var b := Beast.new(["longhorn_red", "longhorn_cream"][i % 2] if t == 0 else "bison"); b.herd = true; b.team = t
		w.put(b, Vector3(-6.5 - (i % 3) * 1.6, 0, GATE[t].z + [0.9, -0.8, 0.1, 1.5, -1.4, -0.3][i] * 0.9)); b.rotation.y = PI / 2
func herd(t: int) -> Array: return w.things.filter(func(q: Thing) -> bool: return q is Beast and q.herd and q.team == t)
func penned(t: int) -> int: return herd(t).filter(func(b: Beast) -> bool: return b.home).size()
func step(dt: float) -> void:
	for t in 2:
		var all := herd(t); var g: Vector3 = GATE[t]
		for b in all:
			var push := Vector3.ZERO
			if b.home:
				if w.rng.randf() < dt * 0.4: b.slot = Vector3(w.rng.randf_range(8.0, 12.8), 0, g.z + w.rng.randf_range(-1.6, 1.6))
				var v = Thing.flat(b.slot - b.position); push = v.normalized() * 0.8 if v.length() > 0.4 else Vector3.ZERO; b.vel = b.vel.lerp(push, dt * 3.0)
			else:
				for a in w.actors:
					if not a.up(): continue
					var v = Thing.flat(b.position - a.position); var far := 3.4 if shout.get(a, 0.0) <= 0.0 else 5.0
					if v.length() < far: push += v.normalized() * (far - v.length()) * (2.3 if shout.get(a, 0.0) <= 0.0 else 3.2)
				for o in all: if o != b: var v = Thing.flat(b.position - o.position); if v.length() < 1.5 and v.length() > 0.01: push += v.normalized() * (1.5 - v.length()) * 3.0
				var to = Thing.flat(g + Vector3(1.2, 0, 0) - b.position)
				if push.length() > 0.3 and to.length() < 2.6 and b.position.x < 6.6: push += to.normalized() * 1.6 # the funnel in front of the gate
				if push.length() < 0.1 and w.rng.randf() < dt * 0.5: push = Vector3(w.rng.randf_range(-3, 3), 0, w.rng.randf_range(-3, 3))
				b.vel = (b.vel + push * dt * 3.2).limit_length(3.6) * exp(-1.3 * dt)
			var p: Vector3 = b.position + b.vel * dt; b.position = w.push_out(p, 0.62)
			if b.home: b.position.x = maxf(b.position.x, 7.0)
			elif b.position.x > 7.0 and absf(b.position.z - g.z) < 2.8:
				b.home = true; if penned(t) > penned(1 - t): lead = t
				b.slot = Vector3(10, 0, g.z); w.sound("coin", b.position); w.puff(b.position + Vector3(0, 1, 0), "dust_cloud", 1.0)
				var who: Actor = null; var d := 6.0
				for a in w.actors: if a.seat.team == t and Thing.gap(a.position, b.position) < d: d = Thing.gap(a.position, b.position); who = a
				if who: who.seat.add("pen"); who.say("Penned!", 0.8)
			if b.vel.length() > 0.2: b.rotation.y = lerp_angle(b.rotation.y, atan2(b.vel.x, b.vel.z), 1.0 - exp(-6.0 * dt))
			b.show_speed(b.vel.length())
		if penned(t) >= N: w.finish(t); return
	for a in shout.keys(): shout[a] -= dt; if shout[a] < -1.6: shout.erase(a)
func pace(a: Actor) -> float: return 1.07 if a.seat.team == 0 else 1.0
func interact(a: Actor) -> bool:
	if not a.mount or a.item != "" or shout.has(a): return false
	shout[a] = 0.45; a.say("Yee-haw!" if a.seat.team == 0 else "Hiyaa!", 0.4); w.sound("shout", a.position); return true
func score(t: int) -> String: return "Penned %d of %d" % [penned(t), N]
func winner() -> int: var a := penned(0); var b := penned(1); return lead if a == b else (0 if a > b else 1)
func plan(a: Actor) -> Dictionary:
	if not a.mount: return {"go": a.own_horse.position, "act": Thing.gap(a.own_horse.position, a.position) < 1.5, "fight": 0.2}
	var me := a.seat.team; var mates := Game.team(me); var i := mates.find(a.seat)
	if mates.size() >= 3 and i == mates.size() - 1: # one rider bothers the other team
		return {"go": GATE[1 - me] + Vector3(-2.0, 0, 0), "fight": 0.9}
	var left := herd(me).filter(func(b: Beast) -> bool: return not b.home); if left.is_empty(): return {}
	left.sort_custom(func(p: Beast, q: Beast) -> bool: return Thing.gap(p.position, GATE[me]) > Thing.gap(q.position, GATE[me]))
	var b: Beast = left[i % left.size()]; var to = Thing.flat(GATE[me] + Vector3(1.0, 0, 0) - b.position).normalized()
	var behind: Vector3 = b.position - to * 1.9
	if a.position.x > b.position.x - 0.4: behind += Vector3(-0.6, 0, 1.9 * signf(a.position.z - b.position.z + 0.01)) # ride round, not through
	return {"go": behind, "near": 0.35, "fight": 0.28, "chase": false, "act": Thing.gap(a.position, b.position) < 2.4 and w.rng.randf() < 0.01}
