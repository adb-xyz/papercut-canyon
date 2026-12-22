extends Mode
# Steal the rival horses and ride them into your own paddock.
const ZONE := [Rect2(-14, -4.6, 8, 8), Rect2(6, -4.6, 8, 8)]
const GATE := [Vector3(-9, 0, 3.4), Vector3(9, 0, 3.4)]
func setup() -> void:
	w.zmin = -5.4; w.take("horse_"); w.take("gate"); w.xmax = 14.0
	for t in 2: # the gates stand open
		w.prop("gate", GATE[t] + Vector3(-1.0, 0, 1.0), PI / 2 + 0.25)
		for i in 4:
			var id: String = Data.CHARS[Data.CAST[t][i]].horse; var h := Horse.new().setup(id, t); h.w = w; w.horses.append(h); w.add_child(h)
			h.position = Vector3(GATE[t].x + [-3.2, -0.7, 1.6, 0.3][i] * (1 if t == 0 else -1), 0, [-2.6, -3.0, -1.2, 0.2][i]); h.rotation.y = w.rng.randf() * TAU
func inside_zone(p: Vector3, t: int) -> bool: return ZONE[t].has_point(Vector2(p.x, p.z))
func count(t: int) -> int: return w.horses.filter(func(h: Horse) -> bool: return h.team == t and (h.rider == null or h.rider.seat.team == t)).size()
func step(_dt: float) -> void:
	for h in w.horses:
		var a := h.rider
		if a and h.team != a.seat.team and inside_zone(h.position + Vector3(0, 0, 0.9), a.seat.team):
			h.team = a.seat.team; last = a.seat.team; a.seat.add("steal"); a.say("Got one!", 0.9); w.sound("coin", h.position); a.get_off()
	for t in 2: if count(t) == 0 and not w.horses.any(func(h: Horse) -> bool: return h.team == t): w.finish(1 - t); return
func can_mount(a: Actor, h: Horse) -> bool: return h.rider == null and h.free_t > 0.0 and (h.team != a.seat.team or not inside_zone(h.position, a.seat.team))
func on_mount(a: Actor, h: Horse) -> void:
	if h.team == a.seat.team: return
	w.sound("neigh", h.position)
# One hit makes a rider wobble, a second soon after throws them. A lasso always does.
var wobble := {}
var last := -1 # the last thief home settles a level score
func falls_off(a: Actor) -> bool:
	var second: bool = w.t - wobble.get(a, -9.0) < 3.0; wobble[a] = w.t; return second
func may_dismount(_a: Actor) -> bool: return true
# The lasso wins the fights at the gate, so the Indians are quicker here. By team size, found with tools/sim.gd.
const PACE := {2: [0.78, 1.1], 3: [0.63, 1.18], 4: [0.67, 1.15]} # bots
const PEOPLE := [0.9, 1.0] # a person should never feel slow
func pace(a: Actor) -> float: return (PEOPLE if a.seat.human() else PACE.get(Game.team(0).size(), PEOPLE))[a.seat.team] * (0.85 if a.mount else 1.0)
func grit() -> float: return 6.0
func score(t: int) -> String: return "Horses %d" % w.horses.filter(func(h: Horse) -> bool: return h.team == t).size()
func winner() -> int:
	var n: Array = [0, 0]
	for h in w.horses: n[h.team] += 1
	return last if n[0] == n[1] else (0 if n[0] > n[1] else 1)
# Walk through the open gates instead of into the fence.
func path(p: Vector3, to: Vector3) -> Vector3:
	for t in ([1, 0] if inside_zone(p, 1) else [0, 1]): # leave one paddock before entering the other
		var a := inside_zone(p, t); var b := inside_zone(to, t)
		if a == b: continue
		var g: Vector3 = GATE[t]; var near := g + Vector3(0, 0, -1.3 if a else 1.3); var far := g + Vector3(0, 0, 1.6 if a else -1.6)
		return far if absf(p.x - g.x) < 0.55 and absf(p.z - g.z) < 1.9 else near
	return to
func plan(a: Actor) -> Dictionary:
	var me := a.seat.team; var them := 1 - me
	if a.mount:
		if a.mount.team == me: return {"go": path(a.position, GATE[me] + Vector3(0, 0, -2)), "act": inside_zone(a.position, me), "fight": 0.1, "loot": false}
		return {"go": path(a.position, GATE[me] + Vector3(0, 0, -2.5)), "fight": 0.1, "loot": false, "near": 0.1}
	# chase a thief who is close, otherwise go stealing; one player guards when there are three or more
	for o in w.actors:
		if o.seat.team == them and o.mount and o.mount.team == me and Thing.gap(o.position, a.position) < 6.0: return {"go": path(a.position, o.position), "fight": 0.5, "chase": not inside_zone(o.position, me) and not inside_zone(a.position, me)}
	var mates := Game.team(me); var i := mates.find(a.seat)
	if mates.size() >= 3 and i == 0 and fmod(w.t, 30.0) < 12.0: return {"go": GATE[me] + Vector3(0, 0, 2.4), "fight": 0.7, "chase": Thing.gap(a.position, GATE[me]) < 6.0}
	var best: Horse = null; var d := 99.0; var n := 0
	for h in w.horses:
		if not can_mount(a, h): continue
		n += 1; var q = Thing.gap(h.position, a.position) + fmod(h.position.x * 7.0 + i * 2.3, 3.0)
		if q < d: d = q; best = h
	if best == null: return {"go": Vector3(0, 0, 4), "fight": 0.9}
	return {"go": path(a.position, best.position), "near": 0.4, "act": Thing.gap(best.position, a.position) < 1.4 and a.item == "", "fight": 0.12, "chase": false}
