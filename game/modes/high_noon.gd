extends Mode
# A reaction duel, best of five. Mates may shout to put the rival off.
var won := [0, 0]
var need := 3
var duel: Array = []
var turn := 0
var phase := "walk" # walk, wait, draw, after
var clock := 1.4
var drawn := 0.0
var fake := {}
var react := {}
var cue: Label3D
const MARK := [Vector3(-3.6, 0, 2.2), Vector3(3.6, 0, 2.2)]
const TAUNTS := ["DROP!", "DUCK!", "DRAT!", "BOO!", "DRAMA!", "MOO!"]
func setup() -> void:
	w.events_on = false; w.event_t = 0.0; w.take("tumbleweed")
	cue = Label3D.new(); cue.font = load("res://fonts/AlfaSlabOne-Regular.ttf"); cue.font_size = 220; cue.outline_size = 50; cue.pixel_size = 0.009; cue.modulate = Color("ffd257"); cue.outline_modulate = Color("5a1f1a"); cue.billboard = BaseMaterial3D.BILLBOARD_ENABLED; cue.no_depth_test = true; w.add_child(cue); cue.position = Vector3(0, 4.0, 1.5)
	if Game.round_no >= Game.total_rounds: need = 1
	line_up()
func crates() -> bool: return false
func no_tools() -> bool: return true
func locked(_a: Actor) -> bool: return true
func line_up() -> void:
	duel = []
	for t in 2:
		var m := w.actors.filter(func(a: Actor) -> bool: return a.seat.team == t); var a: Actor = m[turn % m.size()] if m.size() else null; duel.append(a)
		var i := 0
		for o in m:
			if o == a: o.position = MARK[t]
			else: o.position = Vector3((-6.2 - i * 1.1) * (1 if t == 0 else -1), 0, 3.6 + i * 0.7); i += 1
			o.face_dir = Vector3(1 if t == 0 else -1, 0, 0); o.pose = "ready" if o == a else ""
	turn += 1; phase = "walk"; clock = 1.3; cue.text = "Duel %d" % turn
func step(dt: float) -> void:
	clock -= dt
	for a in fake.keys(): fake[a] -= dt; if fake[a] <= 0.0: fake.erase(a)
	match phase:
		"walk": if clock <= 0.0: phase = "wait"; clock = w.rng.randf_range(2.0, 5.5); cue.text = "Steady..."
		"wait":
			for t in 2:
				var a: Actor = duel[t]
				if pulls(a, dt): a.say("Too soon!", 1.2); over(1 - t, true); return
			if clock <= 0.0: phase = "draw"; drawn = 0.0; cue.text = "DRAW!"; w.sound("draw", Vector3.ZERO); react.clear()
		"draw":
			drawn += dt; var hit := [pulls(duel[0], dt), pulls(duel[1], dt)]
			if hit[0] and hit[1]: over(w.rng.randi() % 2, false)
			elif hit[0]: over(0, false)
			elif hit[1]: over(1, false)
			elif drawn > 3.0: over(-1, false)
		"after":
			if clock <= 0.0:
				for t in 2: duel[t].ko = 0.0
				if won[0] >= need or won[1] >= need: w.finish(0 if won[0] > won[1] else 1)
				else: line_up()
	for a in w.actors: # the mates on the side
		if a in duel or phase == "after" or fake.has(a): continue
		var want: bool = a.cmd.act if a.seat.human() else w.rng.randf() < dt * 0.14
		if want: fake[a] = 3.0; a.say(TAUNTS[w.rng.randi() % TAUNTS.size()], 0.7); w.sound("shout", a.position); a.emote_t = 0.7; duel[1 - a.seat.team].brain.shy = 0.6
func pulls(a: Actor, dt: float) -> bool:
	if a.seat.human(): return a.cmd.tool or a.cmd.act
	a.brain.shy = maxf(0.0, a.brain.get("shy", 0.0) - dt)
	if phase == "wait": return a.brain.shy > 0.0 and w.rng.randf() < dt * 0.10
	if not react.has(a): react[a] = [0.62, 0.42, 0.29][int(Game.rules().level)] * w.rng.randf_range(0.75, 1.35) + (0.08 if a.brain.shy > 0.0 else 0.0)
	return drawn >= react[a]
func over(t: int, foul: bool) -> void:
	phase = "after"; clock = 2.0
	if t < 0: cue.text = "Asleep!"; return
	won[t] += 1; var a: Actor = duel[t]; var b: Actor = duel[1 - t]
	if foul: cue.text = "Foul!"; w.sound("sorry", b.position)
	else: cue.text = "%d ms" % roundi(drawn * 1000); a.pose = "draw"; a.seat.add("draw", 1.0 / maxf(0.1, drawn)); w.sound("pop", a.position); w.puff(b.position + Vector3(0, 1.2, 0), "blast", 0.8); b.ko = 9.0; b.seat.add("downs"); w.sound("ko", b.position)
func score(t: int) -> String: return "Duels %d of %d" % [won[t], need]
func winner() -> int: return -1 if won[0] == won[1] else (0 if won[0] > won[1] else 1)
