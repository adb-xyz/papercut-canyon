class_name Bot
# Plays an empty seat. The mode gives the goal; this handles steering, aiming, skills and items.
# How good they are: Easy, Normal, Hard. The last column is a beginner with a controller, only used by tools/sim.gd.
const REACT := [1.5, 0.8, 0.42, 0.9]   # seconds between fighting moves
const WOBBLE := [0.55, 0.30, 0.13, 0.35] # how far a throw can miss, in radians
const BOLD := [0.4, 0.7, 1.0, 0.6]     # how often they take the chance to attack or use a skill
const DELAY := [0.9, 0.4, 0.12, 0.45]  # seconds before they grab, climb on or throw at an animal
const PACE := [0.72, 0.87, 1.0, 1.0]   # part of full speed
const DOZE := [0.22, 0.09, 0.0, 0.18]  # part of the time spent standing and looking around

# Bots who play beside people, with only bots against them, are never below Normal.
static func level(a: Actor) -> int:
	if a.seat.sim: return 3
	var l := int(Game.rules().level)
	if l == 0 and Game.team(a.seat.team).any(func(s: Seat) -> bool: return s.human()) and not Game.team(1 - a.seat.team).any(func(s: Seat) -> bool: return s.human()): return 1
	return l

static func think(a: Actor, w: World, dt: float) -> Cmd:
	var c := Cmd.new(); var b := a.brain; var lv := level(a)
	if a.ko > 0.0: return c
	if not b.has("doze"): b.doze = 0.0; b.next = w.rng.randf_range(0.5, 4.0)
	b.next -= dt; b.doze -= dt
	if b.next <= 0.0: b.next = 5.0; b.doze = 5.0 * DOZE[lv] * w.rng.randf_range(0.6, 1.4)
	if b.doze > 0.0 and a.channel <= 0.0: return c
	var plan := w.mode.plan(a); var go: Vector3 = plan.get("go", a.position); var bold: float = BOLD[lv]; var fight: float = plan.get("fight", 0.5)
	b.wait = b.get("wait", w.rng.randf() * REACT[lv]) - dt
	var foe := target(a, w); var reach: float = (Data.LASSO_RANGE if a.seat.team == 0 else (30.0 if a.long_shot else Data.BOW_RANGE)) * (0.62 if w.dust else 0.95)
	if foe:
		var v := Thing.flat(foe.position - a.position); var d := v.length()
		if fight > 0.6 and plan.get("chase", true):
			var want := reach * 0.72 if a.tool_cd < 0.5 or a.seat.team == 1 else 1.2
			if a.seat.team == 0 and foe is Actor and foe.stun > 0.0: want = 0.9
			var side := v.normalized().rotated(Vector3.UP, PI / 2) * (1.0 if a.seat.stats.size() % 2 == 0 else -1.0)
			go = foe.position - v.normalized() * want + side * sin(w.t * 1.3 + a.position.z) * 1.4
		if b.wait <= 0.0 and a.able():
			b.wait = REACT[lv] * w.rng.randf_range(0.7, 1.5)
			var lead: Vector3 = v + Thing.flat(foe.vel if "vel" in foe else Vector3.ZERO) * d / 17.0
			c.aim = lead.normalized().rotated(Vector3.UP, w.rng.randf_range(-1, 1) * WOBBLE[lv])
			if d < 1.9 and a.shove_cd <= 0.0 and not a.mount and w.rng.randf() < (fight + 0.3) * bold: c.act = true
			elif d < reach and a.tool_cd <= 0.0 and w.rng.randf() < (fight * 0.85 + 0.1) * bold and not w.wall_between(a.position, foe.position): c.tool = true
			elif a.item != "" and w.rng.randf() < 0.6 * bold: c.act = d < 6.0
			if a.skill_cd <= 0.0 and not c.act and w.rng.randf() < bold and want_skill(a, d, w): c.skill = true
	elif b.wait <= 0.0:
		b.wait = REACT[lv] * 2.0
		if a.item == "trail_coffee": c.act = true
		if a.info.skill == "gallop" and a.skill_cd <= 0.0 and Thing.gap(go, a.position) > 5.0: c.skill = true
		if a.info.skill == "oil_slick" and a.skill_cd <= 0.0 and w.rng.randf() < 0.2: c.skill = true
	var throws: bool = plan.has("tool") and a.tool_cd <= 0.0
	b.want = b.get("want", 0.0) + dt if throws or plan.get("act", false) or plan.get("hold", false) else maxf(0.0, b.get("want", 0.0) - dt * 2.0)
	if b.want > DELAY[lv]:
		if throws: c.tool = true; c.aim = plan.tool.normalized().rotated(Vector3.UP, w.rng.randf_range(-1, 1) * WOBBLE[lv]); b.want = 0.0
		if plan.get("act", false): c.act = true; b.want = 0.0
		c.act_held = plan.get("hold", false)
	# crates on the way are worth a small detour
	if a.item == "" and w.mode.crates() and plan.get("loot", true):
		for t in w.things: if t is Loot and t.kind == "crate" and t.position.y < 3.0 and Thing.gap(t.position, a.position) < 4.0: go = t.position
	for t in w.things: # step out of the way
		if t is Patch and t.team != a.seat.team and t.kind == "strike" and Thing.gap(t.position, a.position) < 2.2: go = a.position + Thing.flat(a.position - t.position).normalized() * 3.0
	c.move = steer(a, w, go, plan.get("near", 0.5)) * PACE[lv]
	if w.rng.randf() < dt * 0.02: c.emote = w.rng.randi() % 4
	if w.rng.randf() < dt * 0.10 and w.t > 12.0 and foe: b.abil = 0.6
	b.abil = b.get("abil", 0.0) - dt; c.abil = b.abil > 0.0
	return c

static func target(a: Actor, w: World) -> Node3D:
	var best: Node3D = null; var near := 14.0
	for o in w.actors:
		if o.seat.team == a.seat.team or not o.touchable() or o.hidden_t > 0.0: continue
		var d := Thing.gap(o.position, a.position) - (3.0 if o.bag.size() or o.tow or o.channel > 0.0 else 0.0)
		if d < near: near = d; best = o
	for t in w.things: if t is Decoy and t.team != a.seat.team and Thing.gap(t.position, a.position) < near + 3.0: return t
	return best

static func want_skill(a: Actor, d: float, w: World) -> bool:
	match a.info.skill:
		"stand_off": return d < 4.5
		"wide_loop": return d < 6.0
		"dynamite": return d < 5.5 and d > 1.5
		"oil_slick": return d < 5.0
		"gallop": return true
		"long_shot": return d > 4.0
		"decoy": return d < 6.0
		"bison_call": return d < 8.0
	return w.rng.randf() < 0.5

static func steer(a: Actor, w: World, go: Vector3, near: float) -> Vector3:
	var v := Thing.flat(go - a.position); var d := v.length()
	if d < near: return Vector3.ZERO
	var n := v.normalized(); var b := a.brain
	var look := minf(d, 1.7)
	if a.deck or not w.wall_at(a.position + n * look, a.seat.team, a.radius()): return n * minf(1.0, d / 0.8)
	b.side = b.get("side", 1.0 if w.rng.randf() < 0.5 else -1.0)
	b.stuck = b.get("stuck", 0) + 1
	if b.stuck > 90: b.stuck = 0; b.side = -b.side
	for q in [0.5, 0.95, 1.4, 1.9, 2.5]:
		for s in [b.side, -b.side]:
			var r := n.rotated(Vector3.UP, q * s)
			if not w.wall_at(a.position + r * look, a.seat.team, a.radius()) and w.inside(a.position + r * look): return r
	return n
