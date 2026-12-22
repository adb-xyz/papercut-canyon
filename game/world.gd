class_name World
extends Node3D
# One round in one arena. step() runs the rules at a fixed rate; the rest only shows them.
signal finished(winner: int)
signal event_started(id: String)
const BOXES := ["covered_wagon", "hay_wagon", "water_trough", "wooden_crate", "hay_bale", "barricade", "corral_cowboy", "corral_indian", "fence", "tent", "poster_board", "hitching_post", "sluice_box", "wheelbarrow", "travois", "drying_rack", "bench", "saloon", "bank", "stable", "general_store", "sheriff_office", "station"]
const ROUNDS := {"barrel": 0.35, "haystack": 0.75, "rock_pile": 0.6, "rock_boulder": 0.5, "cactus_saguaro": 0.35, "cactus_barrel": 0.4, "cactus_pear": 0.45, "cactus_young": 0.3, "tree_dead": 0.35, "tree_pine": 0.45, "tree_cottonwood": 0.4, "street_lamp": 0.2, "tipi_cream": 1.2, "tipi_ochre": 1.2, "campfire": 0.45, "banner_cowboy": 0.2, "banner_indian": 0.2, "clock_tower": 1.0, "signpost": 0.2, "bush_willow": 0.45, "log_seat": 0.4}
const LOW := ["water_trough", "hay_bale", "campfire", "rock_boulder", "rock_pile", "barrel", "hitching_post", "bench", "log_seat", "cactus_barrel", "corral_cowboy", "corral_indian", "fence", "bush_willow"] # shots fly over these
var id := ""
var arena: Node3D
var scenery: Node3D
var cam: Camera3D
var cam_basis: Basis
var env: Environment
var mode: Mode
var actors: Array[Actor] = []
var horses: Array[Horse] = []
var things: Array[Thing] = []
var walls: Array = []
var t := 0.0
var secs := 90.0
var over := false
var running := false
var rng := RandomNumberGenerator.new()
var zmin := -3.0
var zmax := 7.2
var xmax := 13.6
var kos := [0, 0]
var used := [false, false]
var crate_t := 7.0
var event := ""
var event_t := 0.0
var event_left := 0.0
var strike_t := 0.0
var dust := false
var shake := 0.0
var fast := false # no pictures or sound, for balance tests
var cam_center := Vector3(0, 0, 1)
var cam_dist := 19.0
var spawns := {0: [], 1: []}
var crate_spots: Array = []
var events_on := true
var items_on := true

func setup(mode_id: String, seats: Array[Seat]) -> World:
	id = mode_id; rng.randomize(); secs = Data.MODES[id].secs * float(Game.rules().length)
	arena = load("res://arenas/%s.tscn" % id).instantiate(); arena.get_node("PreviewCast").free(); add_child(arena)
	scenery = arena.get_node("Scenery"); cam = arena.get_node("SharedCamera"); cam_basis = cam.transform.basis; cam.far = 120.0
	var we: WorldEnvironment = arena.get_node("Mood"); env = we.environment.duplicate(); we.environment = env
	for s in arena.get_node("Spawns").get_children(): spawns[0 if s.name.begins_with("Cowboys") else 1].append(s.position)
	for s in arena.get_node("ItemSpots").get_children(): crate_spots.append(Vector3(s.position.x, 0, s.position.z)); s.queue_free()
	for n in scenery.get_children(): add_wall(n)
	for a in arena.find_children("*", "AnimationPlayer", true, false): if a.get_animation_list().size(): a.play(a.get_animation_list()[0])
	events_on = Game.rules().events; items_on = Game.rules().items
	if events_on and rng.randf() < 0.75: event_t = secs * rng.randf_range(0.25, 0.55)
	mode = load("res://game/modes/%s.gd" % id).new(); mode.w = self
	for s in seats:
		var a := Actor.new().setup(self, s); actors.append(a); add_child(a)
	mode.setup()
	for a in actors:
		if mode.rides(a): give_horse(a)
		a.respawn(); a.safe = 0.0; a.rig.rotation.y = atan2(a.face_dir.x, a.face_dir.z)
	place_camera(1.0); return self

static func kind_of(n: Node) -> String: return n.scene_file_path.get_file().get_basename()
func add_wall(n: Node3D, team := -1) -> void:
	var k := kind_of(n)
	if n.position.z < -7.5: return
	var low := k in LOW
	if ROUNDS.has(k): walls.append({"p": Vector2(n.position.x, n.position.z), "r": ROUNDS[k] * n.scale.x, "node": n, "low": low, "team": team})
	elif k in BOXES:
		var box := AABB(); var first := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var x := Transform3D(); var q: Node = m
			while q != n: x = q.transform * x; q = q.get_parent()
			var b: AABB = x * m.get_aabb(); box = b if first else box.merge(b); first = false
		var c := n.transform * box.get_center(); var s := n.scale.x
		walls.append({"p": Vector2(c.x, c.z), "h": Vector2(box.size.x * s * 0.46, box.size.z * s * 0.42), "yaw": n.rotation.y, "node": n, "low": low, "team": team})
func drop_wall(n: Node) -> void: walls = walls.filter(func(q: Dictionary) -> bool: return q.node != n)
# Take matching pieces of scenery out of the arena and return where they stood.
func take(prefix: String) -> Array:
	var out: Array = []
	for n in scenery.get_children(): if kind_of(n).begins_with(prefix): out.append(n.transform); drop_wall(n); scenery.remove_child(n); n.queue_free()
	return out
func prop(model_id: String, at: Vector3, yaw := 0.0, k := 1.0) -> Node3D:
	var n := Data.model(model_id); add_child(n); n.position = at; n.rotation.y = yaw; n.scale = Vector3.ONE * k; return n

func give_horse(a: Actor) -> void:
	var h := Horse.new().setup(a.info.horse, a.seat.team, Game.save.worn.get(a.ch, {}) if a.seat.human() else {}); h.w = self; h.owner_actor = a; a.own_horse = h; horses.append(h); add_child(h)
func near_horse(a: Actor, r: float) -> Horse:
	var best: Horse = null; var d := r
	for h in horses: if mode.can_mount(a, h) and Thing.gap(h.position, a.position) < d: d = Thing.gap(h.position, a.position); best = h
	return best
func spawn_point(a: Actor) -> Vector3:
	var mates := Game.team(a.seat.team); var i := maxi(0, mates.find(a.seat)); var p: Array = spawns[a.seat.team]; var v: Vector3 = p[i % p.size()]; return Vector3(v.x, 0, v.z)
func nearest_rival(a: Actor, r: float) -> Actor:
	var best: Actor = null; var d := r
	for o in actors: if o.seat.team != a.seat.team and o.touchable() and o.hidden_t <= 0.0 and Thing.gap(o.position, a.position) < d and Thing.flat(o.position - a.position).normalized().dot(a.face_dir) > 0.5: d = Thing.gap(o.position, a.position); best = o
	return best

func inside(p: Vector3) -> bool: return absf(p.x) < xmax and p.z > zmin and p.z < zmax
func wall_at(p: Vector3, team := -1, pad := -1.0) -> bool: # pad below zero: a flying shot, which passes low walls
	for q in walls:
		if pad < 0.0 and q.low or (q.team >= 0 and q.team == team): continue
		var v: Vector2 = Vector2(p.x, p.z) - q.p; var e := maxf(pad, 0.0)
		if q.has("r"): if v.length() < q.r + e: return true
		else: continue
		if not q.has("r"):
			v = v.rotated(q.yaw)
			if absf(v.x) < q.h.x + e and absf(v.y) < q.h.y + e: return true
	return false
func wall_between(a: Vector3, b: Vector3) -> bool:
	var n := int(Thing.gap(a, b) / 0.5)
	for i in range(1, n): if wall_at(a.lerp(b, float(i) / n)): return true
	return false
func push_out(p: Vector3, r: float, team := -1, clamp_in := true) -> Vector3:
	var o := Vector2(p.x, p.z)
	for q in walls:
		if q.team >= 0 and q.team == team: continue
		var v: Vector2 = o - q.p
		if q.has("r"):
			if v.length() < q.r + r: o = q.p + (v.normalized() if v.length() > 0.001 else Vector2(0, 1)) * (q.r + r)
			continue
		v = v.rotated(q.yaw); var c := Vector2(clampf(v.x, -q.h.x, q.h.x), clampf(v.y, -q.h.y, q.h.y)); var d := v - c
		if d.length() >= r: continue
		if d.length() > 0.001: v = c + d.normalized() * r
		else: # inside the box: leave through the nearest side
			var ex: float = q.h.x - absf(v.x); var ey: float = q.h.y - absf(v.y)
			if ex < ey: v.x = (1.0 if v.x > 0 else -1.0) * (q.h.x + r)
			else: v.y = (1.0 if v.y > 0 else -1.0) * (q.h.y + r)
		o = q.p + v.rotated(-q.yaw)
	return Vector3(clampf(o.x, -xmax, xmax), p.y, clampf(o.y, zmin, zmax))

func put(th: Thing, at: Vector3) -> void: th.w = self; th.position = at; things.append(th); add_child(th)
func charge(k: String, at: Vector3, v: Vector3, team: int, who: Actor) -> Beast:
	var b := Beast.new(k); b.vel = v; b.team = team; b.by = who; put(b, at); b.rotation.y = atan2(v.x, v.z); return b

func _physics_process(dt: float) -> void: if running: step(dt)

func step(dt: float) -> void:
	if over: return
	t += dt
	for a in actors: a.cmd = Pads.read(a.seat.dev) if a.seat.human() and not a.seat.sim else Bot.think(a, self, dt)
	abilities()
	for a in actors: a.step(dt)
	apart()
	for h in horses: h.step(dt)
	for th in things.duplicate(): if not th.dead: th.step(dt)
	for th in things: if th.dead: th.queue_free()
	things = things.filter(func(q: Thing) -> bool: return not q.dead)
	if items_on and mode.crates(): drop_crates(dt)
	if event_t > 0.0 and t > event_t: event_t = 0.0; start_event(["dust_storm", "thunderstorm", "tumbleweeds", "loose_herd"][rng.randi() % 4])
	if event_left > 0.0: run_event(dt)
	mode.step(dt)
	if not over and t >= secs: finish(mode.winner())

func apart() -> void: # people do not stand inside each other
	for i in actors.size():
		for j in range(i + 1, actors.size()):
			var a := actors[i]; var b := actors[j]
			if a.ko > 0.0 or b.ko > 0.0 or a.deck != b.deck: continue
			var v := Thing.flat(b.position - a.position); var m := (a.radius() + b.radius()) * 0.85
			if v.length() < m and v.length() > 0.001:
				var p := v.normalized() * (m - v.length()) * 0.25; a.position -= p; b.position += p

func finish(win: int) -> void:
	if over: return
	over = true
	for a in actors: a.pose = "cheer" if a.seat.team == win else ""; a.channel = 0.0; a.vel = Vector3.ZERO
	finished.emit(win)

func abilities() -> void:
	for tm in 2:
		if used[tm] or mode.no_tools(): continue
		var people := actors.filter(func(a: Actor) -> bool: return a.seat.team == tm and a.seat.human() and a.up())
		var ask := people if people.size() else actors.filter(func(a: Actor) -> bool: return a.seat.team == tm and a.up())
		if ask.is_empty() or (people.size() and not ask.all(func(a: Actor) -> bool: return a.cmd.abil)) or (people.is_empty() and not ask.any(func(a: Actor) -> bool: return a.cmd.abil)): continue
		if people.is_empty() and Game.team(tm).any(func(s: Seat) -> bool: return s.human()): continue
		used[tm] = true; sound("ability", Vector3.ZERO)
		for a in actors:
			if a.seat.team != tm or not a.up(): continue
			if tm == Data.COWBOYS and not a.deck:
				var n := prop("barricade", Thing.flat(a.position + a.face_dir * 1.4), atan2(a.face_dir.x, a.face_dir.z)); add_wall(n, tm); puff(n.position, "dust_cloud", 1.0)
				var tw := create_tween(); tw.tween_interval(10.0); tw.tween_callback(func() -> void: drop_wall(n); n.queue_free())
			elif tm == Data.INDIANS: a.hidden_t = 5.0; puff(a.position + Vector3(0, 0.6, 0), "dust_cloud", 1.3)

func drop_crates(dt: float) -> void:
	crate_t -= dt
	if crate_t > 0.0 or crate_spots.is_empty(): return
	crate_t = rng.randf_range(7.0, 11.0)
	if things.any(func(q: Thing) -> bool: return q is Loot and q.kind == "crate") and rng.randf() < 0.5: return
	var s: Vector3 = crate_spots[rng.randi() % crate_spots.size()] + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.2, 1.2)); s = push_out(s, 0.9)
	var tr := Game.trailing(); var near := 0 if s.x < 0 else 1
	var l := Loot.crate(rng.randf() < (0.65 if tr >= 0 and tr == near else 0.2)); put(l, s + Vector3(0, 9, 0))

func start_event(k: String) -> void:
	event = k; event_started.emit(k); sound("event", Vector3.ZERO)
	match k:
		"dust_storm": event_left = 14.0; dust = true; fog(0.030, Color("d9a76a"))
		"thunderstorm": event_left = 13.0; strike_t = 1.0; fog(0.006, Color("5b6076"))
		"tumbleweeds": event_left = 0.0; for i in 9: charge("tumbleweed", Vector3(-15.0 - rng.randf() * 7.0, 0, lerpf(zmin + 0.6, zmax - 0.4, i / 8.0)), Vector3(rng.randf_range(5.5, 7.5), 0, 0), -1, null)
		"loose_herd": event_left = 0.0; var z := rng.randf_range(0.0, 4.0); for i in 6: charge("bison", Vector3(17.0 + i * 0.8 - 1.0, 0, z + (i % 3 - 1) * 1.7), Vector3(-7.5, 0, 0), -1, null)
func run_event(dt: float) -> void:
	event_left -= dt
	if event == "thunderstorm":
		strike_t -= dt
		if strike_t <= 0.0: strike_t = 1.15; var a := actors[rng.randi() % actors.size()]; put(Patch.new("strike", 1.1), Thing.flat(push_out(a.position + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6)), 0.2)))
	if event_left <= 0.0: dust = false; fog(0.0, Color.WHITE)
func fog(d: float, c: Color) -> void:
	if fast: return
	if d > 0.0: env.fog_enabled = true; env.fog_light_color = c
	create_tween().tween_property(env, "fog_density", d, 1.5)

func lightning(p: Vector3) -> void:
	blast(p, 1.6, 1, null)
	if fast: return
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.25, 14, 0.25); var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color("fff3a0"); b.material = mat; m.mesh = b; add_child(m); m.position = p + Vector3(0, 7, 0)
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3(0.1, 1, 0.1), 0.25); tw.tween_callback(m.queue_free)
func blast(p: Vector3, r: float, dmg: int, who: Actor) -> void:
	puff(p + Vector3(0, 0.4, 0), "blast", 2.0); puff(p, "dust_cloud", 1.6); ring(p, Color(1.0, 0.75, 0.3, 0.6), r); sound("boom", p); shake = maxf(shake, 0.6)
	for a in actors:
		if (who and a.seat.team == who.seat.team) or not a.touchable(): continue
		var v := Thing.flat(a.position - p)
		if v.length() < r: a.hit(who, dmg, (v.normalized() if v.length() > 0.05 else Vector3.RIGHT) * 9.0, true)

func puff(p: Vector3, k: String, s: float) -> void:
	if fast: return
	var m := Data.model(k); add_child(m); m.position = p; m.scale = Vector3.ONE * s * 0.3; m.rotation = cam.rotation
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3.ONE * s, 0.14).set_trans(Tween.TRANS_BACK); tw.tween_interval(0.12); tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.2); tw.tween_callback(m.queue_free)
func ring(p: Vector3, c: Color, r: float) -> void:
	if fast: return
	var m := MeshInstance3D.new(); var b := CylinderMesh.new(); b.top_radius = 1.0; b.bottom_radius = 1.0; b.height = 0.02; var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color = c; b.material = mat; m.mesh = b; add_child(m); m.position = Thing.flat(p) + Vector3(0, 0.07, 0); m.scale = Vector3(0.2, 1, 0.2)
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3(r, 1, r), 0.22); tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.45); tw.tween_callback(m.queue_free)
func sound(k: String, _p: Vector3) -> void: if not fast: Sfx.play(k)

func _process(dt: float) -> void:
	if fast: return
	for a in actors: a.show_up(dt)
	place_camera(1.0 - exp(-2.6 * dt))
	shake = maxf(0.0, shake - dt * 1.6)
	if shake > 0.0 and Game.save.look.shake: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.18

# The shared camera slides and backs away until every player is in the picture.
func place_camera(k: float) -> void:
	var pts: Array = mode.focus()
	for a in actors: pts.append(a.position + Vector3(0, 0.9, 0))
	if pts.is_empty(): return
	var r := cam_basis.x; var u := cam_basis.y; var f := -cam_basis.z
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for p in pts: var q := Vector2(p.dot(r), p.dot(u)); lo = lo.min(q); hi = hi.max(q)
	var mid := (lo + hi) / 2.0; mid.x = clampf(mid.x, -5.0, 5.0)
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9); var tv := tan(deg_to_rad(cam.fov) / 2.0); var th := tv * view.x / view.y
	var flat_c := r * mid.x + u * mid.y; var base := flat_c - f * ((flat_c.y - 0.9) / f.y) # the point on the ground plane in the middle of the picture
	var d := 13.5
	for p in pts:
		var q: Vector3 = p - base; var deep := q.dot(f)
		d = maxf(d, maxf(absf(q.dot(r)) / (th * 0.86), absf(q.dot(u)) / (tv * (0.66 if q.dot(u) < 0 else 0.72))) - deep)
	d = minf(d, 24.0); cam_center = cam_center.lerp(base, k); cam_dist = lerpf(cam_dist, d, k)
	cam.position = cam_center - f * cam_dist + u * cam_dist * 0.02
