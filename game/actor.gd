class_name Actor
extends Node3D
# One player in the arena. All rules run in step(); show() only draws.
var w: World
var seat: Seat
var ch := ""
var info: Dictionary
var cmd := Cmd.new()
var rig: Rig
var stars_fx: Node3D
var marker: Node3D
var name_tag: Label3D
var bubble: Label3D
var emote_pic: Sprite3D
var face_dir := Vector3(0, 0, 1)
var vel := Vector3.ZERO
var knock := Vector3.ZERO
var grit := 3.0
var ko := 0.0
var stun := 0.0
var frozen := 0.0
var slide := 0.0
var safe := 1.0
var tool_cd := 0.0
var skill_cd := 0.0
var shove_cd := 0.0
var hidden_t := 0.0
var boost := 0.0
var boost_k := 1.0
var wide := false
var long_shot := false
var item := ""
var mount: Horse
var own_horse: Horse
var mounting := 0.0
var mount_goal: Horse
var bag: Array = [] # carried nuggets
var load_n := 0
var deck := false # standing on the train
var dragger: Actor
var drag_t := 0.0
var channel := 0.0 # progress of a held action, 0 to 1
var emote_t := 0.0
var pose := ""
var brain := {}
var last_by: Actor
var tow: Beast

func setup(world: World, s: Seat) -> Actor:
	w = world; seat = s; ch = s.character; info = Data.CHARS[ch]; grit = 3.0
	rig = Rig.new().setup(ch, Game.save.worn.get(ch, {}) if s.human() else {}); add_child(rig)
	marker = Data.model("marker_" + Data.TEAM_ID[s.team]); add_child(marker); marker.position.y = 0.04
	var big: bool = s.human() and Game.save.players[Pads.kind(s.dev)].markers
	marker.scale = Vector3.ONE * (1.25 if big else 0.85)
	stars_fx = Data.model("knockout_stars"); add_child(stars_fx); stars_fx.visible = false; var ap := stars_fx.find_children("*", "AnimationPlayer", true, false); if ap.size(): ap[0].play("spin")
	if s.human():
		name_tag = Label3D.new(); name_tag.text = s.title.replace("Player ", "P"); name_tag.font = load("res://fonts/AlfaSlabOne-Regular.ttf"); name_tag.font_size = 72; name_tag.outline_size = 22; name_tag.pixel_size = 0.0065; name_tag.modulate = Color("fff6e0"); name_tag.outline_modulate = Data.COLOR[s.team].darkened(0.35); name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; name_tag.no_depth_test = true; add_child(name_tag)
	bubble = Label3D.new(); bubble.font = load("res://fonts/AlfaSlabOne-Regular.ttf"); bubble.font_size = 84; bubble.outline_size = 26; bubble.pixel_size = 0.007; bubble.modulate = Color("ffd257"); bubble.outline_modulate = Color("2b1d14"); bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bubble.no_depth_test = true; bubble.visible = false; add_child(bubble)
	emote_pic = Sprite3D.new(); emote_pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED; emote_pic.pixel_size = 0.0055; emote_pic.no_depth_test = true; emote_pic.visible = false; add_child(emote_pic)
	return self

func up() -> bool: return ko <= 0.0
func touchable() -> bool: return ko <= 0.0 and safe <= 0.0
func able() -> bool: return ko <= 0.0 and stun <= 0.0 and frozen <= 0.0 and drag_t <= 0.0
func radius() -> float: return 0.55 if mount else 0.42

func step(dt: float) -> void:
	for t in ["stun", "frozen", "slide", "safe", "tool_cd", "skill_cd", "shove_cd", "hidden_t", "boost", "emote_t"]: set(t, maxf(0.0, get(t) - dt))
	if cmd.emote >= 0 and emote_t <= 0.0: emote(cmd.emote)
	if ko > 0.0:
		ko -= dt
		if ko <= 0.0: respawn()
		return
	grit = minf(w.mode.grit(), grit + dt * 0.2)
	if drag_t > 0.0:
		drag_t -= dt; var v := Thing.flat(dragger.position - position)
		if v.length() > 1.2: position += v.normalized() * minf(15.0 * dt, v.length() - 1.1)
		else: drag_t = 0.0
		if drag_t <= 0.0: stun = maxf(stun, 0.45)
		return
	var free := able() and not w.mode.locked(self)
	if free: buttons(dt)
	if ko > 0.0: return
	var run: float = (Data.RIDE if mount else Data.WALK)[seat.team] * w.mode.pace(self) * (boost_k if boost > 0.0 else 1.0) * (0.85 if w.dust else 1.0)
	if mounting > 0.0:
		mounting -= dt; run = 0.0
		if mounting <= 0.0 and mount_goal and mount_goal.rider == null: sit(mount_goal)
	if channel > 0.0: run = 0.0
	var wish := cmd.move.limit_length() * run if free else Vector3.ZERO
	var grip := 1.6 if slide > 0.0 else (7.0 if mount else 14.0)
	vel = vel.lerp(wish, 1.0 - exp(-grip * dt)); knock *= exp(-5.0 * dt)
	if free and cmd.move.length() > 0.25 and slide <= 0.0: var ang := lerp_angle(atan2(face_dir.x, face_dir.z), atan2(cmd.move.x, cmd.move.z), 1.0 - exp(-18.0 * dt)); face_dir = Vector3(sin(ang), 0, cos(ang))
	var next := position + (vel + knock) * dt; seat.add("dist", vel.length() * dt if mount else 0.0)
	var y := 0.0
	if deck:
		next.x = clampf(next.x, w.mode.deck_from() + 0.3, w.mode.deck_to()); next.z = clampf(next.z, -0.35, 0.35); y = w.mode.deck_y(next.x)
	else: next = w.push_out(next, radius(), seat.team, not mount)
	next.y = move_toward(position.y, y, dt * 9.0); position = next
	if mount: mount.position = Vector3(position.x, 0, position.z); mount.rotation.y = lerp_angle(mount.rotation.y, atan2(face_dir.x, face_dir.z), 0.3); mount.gait(maxf(vel.length(), w.mode.scroll))

func buttons(dt: float) -> void:
	var held: bool = w.mode.hold(self, dt, cmd.act_held)
	if not held: channel = 0.0
	if cmd.act and not held and not w.mode.interact(self): context()
	if cmd.tool: tool()
	if cmd.skill: skill()

# Button 1 when the mode has nothing for it: climb on, use an item, climb off, or shove.
func context() -> void:
	if not mount and not deck and mounting <= 0.0:
		var h := w.near_horse(self, 1.7)
		if h: mount_goal = h; mounting = maxf(0.01, Data.MOUNT[seat.team]); return
	if item != "": use_item(); return
	if mount and w.mode.may_dismount(self): get_off(); return
	shove()

func sit(h: Horse) -> void:
	mount = h; h.rider = self; h.called = null; mount_goal = null; position = Vector3(h.position.x, 0, h.position.z); w.sound("mount", position); w.mode.on_mount(self, h)
func get_off() -> void:
	if not mount: return
	var h := mount; mount.rider = null; mount = null; var side := face_dir.rotated(Vector3.UP, PI / 2); position = w.push_out(position + side * 0.9, 0.42, seat.team); w.mode.on_off(self, h)

func aim_at(reach: float, cone := 0.72) -> Vector3:
	var d := cmd.aim if cmd.aim.length() > 0.1 else (cmd.move if cmd.move.length() > 0.25 else face_dir)
	d = Thing.flat(d).normalized(); face_dir = d
	if not seat.human(): return d
	var best := reach; var out := d # a little help: snap to a rival who is nearly in line
	for a in w.actors:
		if a.seat.team == seat.team or not a.touchable() or a.hidden_t > 0.0: continue
		var v := Thing.flat(a.position - position)
		if v.length() < best and v.normalized().dot(d) > cone: best = v.length(); out = v.normalized()
	face_dir = out; return out

func tool() -> void:
	if tool_cd > 0.0 or w.mode.no_tools(): return
	if tow: tow.tow = null; tow = null; tool_cd = 0.5; return
	var las := seat.team == Data.COWBOYS; var reach := (Data.LASSO_RANGE if las else Data.BOW_RANGE) * (0.65 if w.dust else 1.0)
	if long_shot: reach = 34.0
	var s := Shot.new("lasso" if las else "arrow"); s.dir = aim_at(reach); s.left = reach; s.by = self; s.wide = wide; s.speed = 15.0 if las else 19.0
	if wide: s.scale = Vector3.ONE * 2.2
	w.put(s, position + s.dir * 0.6 + Vector3(0, 0.9, 0)); tool_cd = (Data.LASSO_CD if las else Data.BOW_CD) * Data.tune(w.id, maxi(Game.team(0).size(), Game.team(1).size()), seat.team)
	wide = false; long_shot = false; rig.swing = 0.32; hidden_t = minf(hidden_t, 0.6); w.sound("lasso" if las else "bow", position)

func skill() -> void:
	if skill_cd > 0.0 or w.mode.no_tools(): return
	skill_cd = info.cd; seat.add("skill"); rig.swing = 0.32
	match info.skill:
		"stand_off":
			w.sound("freeze", position); w.ring(position + face_dir * 2.5, Color(0.6, 0.9, 1.0, 0.5), 2.8); var f := aim_at(5.0, 0.4)
			for a in w.actors: if a.seat.team != seat.team and a.touchable() and Thing.gap(a.position, position) < 5.2 and Thing.flat(a.position - position).normalized().dot(f) > 0.45: a.frozen = 1.0; a.vel = Vector3.ZERO
			for t in w.things: if t is Beast and not t.herd and Thing.gap(t.position, position) < 4.0: t.dead = true; w.puff(t.position, "dust_cloud", 1.0)
		"wide_loop": wide = true; tool_cd = 0.0; w.sound("ready", position)
		"dynamite": throw_stick(5.5)
		"oil_slick": lay("oil", 7.0, 1.3)
		"gallop": boost = 3.0; boost_k = 2.0 if mount else 1.6; w.sound("gallop", position)
		"long_shot": long_shot = true; tool_cd = 0.0; w.sound("ready", position)
		"decoy":
			var d := Decoy.new(); d.team = seat.team; d.by = self; d.vel = face_dir * Data.WALK[1]; w.put(d, position); hidden_t = maxf(hidden_t, 2.0); w.sound("whoosh", position)
		"bison_call":
			w.sound("rumble", position); var d := aim_at(9.0)
			for i in 3: var b := w.charge("bison", position - d * (4.0 + i * 0.8) + d.rotated(Vector3.UP, PI / 2) * (i - 1) * 1.7, d * 9.0, seat.team, self); b.ttl = 2.6

func throw_stick(far: float) -> void:
	var s := Shot.new("dynamite"); s.dir = aim_at(far); var dist := far; var t := w.nearest_rival(self, far)
	if t: dist = clampf(Thing.gap(t.position, position), 1.8, far)
	s.left = dist; s.speed = dist / 0.55; s.fuse = 0.85; s.by = self; w.put(s, position + Vector3(0, 0.8, 0)); w.sound("fuse", position)
func lay(k: String, secs: float, ahead: float) -> void:
	var p := Patch.new(k, secs); p.team = seat.team; p.by = self; p.dir = face_dir; w.put(p, Thing.flat(position + face_dir * ahead)); p.rotation.y = atan2(face_dir.x, face_dir.z); w.sound("pour", position)

func get_item(strong: bool) -> void:
	var pool: Array = Data.ITEMS.keys().filter(func(k: String) -> bool: return Data.ITEMS[k].strong == strong)
	item = pool[w.rng.randi() % pool.size()]; seat.add("items"); w.sound("item", position)
func use_item() -> void:
	var k := item; item = ""; rig.swing = 0.32
	match k:
		"custard_pie", "horseshoe": var s := Shot.new("pie" if k == "custard_pie" else k); s.by = self; s.dir = aim_at(8.0); s.left = 9.0; s.speed = 14.0; w.put(s, position + s.dir * 0.5 + Vector3(0, 0.9, 0)); w.sound("whoosh", position)
		"dynamite": throw_stick(6.5)
		"grease_bucket": lay("grease", 10.0, 1.6)
		"greased_rail": aim_at(5.0); lay("rail", 10.0, 1.7)
		"spooked_horse": var d := aim_at(9.0); var b := w.charge("spooked_horse", position + d * 1.2, d * 8.0, seat.team, self); b.ttl = 6.0; b.zig = 0.9; w.sound("neigh", position)
		"trail_coffee": boost = 6.0; boost_k = 1.4; grit = w.mode.grit(); w.sound("sip", position)

func shove() -> void:
	if shove_cd > 0.0: return
	shove_cd = 0.75; rig.swing = 0.32; var d := aim_at(1.9, 0.2); knock += d * 3.0; w.sound("whoosh", position)
	for a in w.actors:
		if a.seat.team == seat.team or not a.touchable(): continue
		var v := Thing.flat(a.position - position)
		if v.length() < 1.75 + (0.4 if mount or a.mount else 0.0) and v.normalized().dot(d) > 0.2: a.hit(self, 1, d * 7.0); return

func lassoed(who: Actor) -> void:
	if frozen <= 0.0: hit(who, 0, Vector3.ZERO, true)
	dragger = who; drag_t = 0.5; w.sound("thud", position)
	grit -= 1.0
	if grit <= 0.0: knock_out(who)
func slip(t: float) -> void:
	slide = t; vel *= 1.25
	if bag.size(): drop_bag()

func hit(who: Actor, dmg: int, push: Vector3, off := false) -> void:
	if not touchable(): return
	last_by = who; grit -= dmg; knock = Thing.flat(push); stun = maxf(stun, 0.28); channel = 0.0; hidden_t = 0.0; mounting = 0.0
	if mount and (off or w.mode.falls_off(self)): var h := mount; get_off(); h.free_t = -0.4; stun = maxf(stun, 0.5)
	drop_bag()
	if tow: tow.tow = null; tow = null
	w.mode.on_hit(self, who, push.length()); w.puff(position + Vector3(0, 0.8, 0), "blast", 0.45); w.sound("thud", position)
	if who and who != self: who.seat.add("hits")
	if grit <= 0.0: knock_out(who)

func drop_bag() -> void:
	for n in bag:
		n.held = null; n.position = Thing.flat(w.push_out(position + Vector3(w.rng.randf_range(-1.3, 1.3), 0, w.rng.randf_range(-1.0, 1.0)), 0.3, -1)); n.visible = true
	bag.clear(); load_n = 0

func knock_out(who: Actor) -> void:
	if ko > 0.0: return
	drop_bag(); if mount: get_off()
	if tow: tow.tow = null; tow = null
	ko = Game.ko_time(seat); drag_t = 0.0; frozen = 0.0; item = ""; deck = false; position.y = 0.0; vel = Vector3.ZERO; knock = Vector3.ZERO; channel = 0.0; wide = false; long_shot = false
	seat.add("downs"); w.kos[1 - seat.team] += 1
	if who and who.seat.team != seat.team: who.seat.add("ko")
	w.mode.on_ko(self, who); w.sound("ko", position); w.shake = maxf(w.shake, 0.25)

func respawn() -> void:
	ko = 0.0; grit = w.mode.grit(); safe = 1.6; stun = 0.0; slide = 0.0; deck = false; position = w.spawn_point(self); face_dir = Vector3(1 if seat.team == 0 else -1, 0, 0) if absf(position.x) < 2 else Vector3(-signf(position.x), 0, 0)
	brain.clear(); w.mode.on_spawn(self)
	if own_horse and not own_horse.rider and w.mode.rides(self): own_horse.position = position; sit(own_horse)
	w.puff(position + Vector3(0, 0.5, 0), "dust_cloud", 0.8)

func emote(i: int) -> void:
	emote_t = 2.0; emote_pic.texture = Data.tex("emotes/" + Data.EMOTES[i]); seat.add("emote"); w.sound(["cheer", "taunt", "help", "sorry"][i], position)
func say(t: String, secs := 1.0) -> void:
	bubble.text = t; bubble.visible = true; var tw := create_tween(); bubble.scale = Vector3.ONE * 0.3; tw.tween_property(bubble, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK); tw.tween_interval(secs); tw.tween_callback(func() -> void: bubble.visible = false)

func show_up(dt: float) -> void:
	var seat_y: float = info.seat if mount else 0.0
	rig.riding = mount != null; rig.speed = maxf(vel.length(), w.mode.scroll if mount else 0.0) if able() else 0.0
	rig.position.y = lerpf(rig.position.y, seat_y, 1.0 - exp(-16.0 * dt)); rig.rotation.y = lerp_angle(rig.rotation.y, atan2(face_dir.x, face_dir.z), 1.0 - exp(-18.0 * dt))
	rig.pose = pose
	if ko > 0.0: rig.pose = "ko"
	elif frozen > 0.0: rig.pose = "frozen"
	elif slide > 0.0 or stun > 0.0 or drag_t > 0.0: rig.pose = "slide"
	elif channel > 0.0: rig.pose = "pull"
	elif bag.size(): rig.pose = "carry"
	elif emote_t > 0.6 and pose == "": rig.pose = "cheer"
	rig.expression("dizzy" if ko > 0.0 or stun > 0.3 else ("cheer" if emote_t > 0.0 or pose == "cheer" else "neutral"))
	rig.tint("ghost" if hidden_t > 0.0 else ("ice" if frozen > 0.0 else ""))
	rig.visible = safe <= 0.0 or fmod(safe, 0.2) > 0.06 or w.over
	rig.animate(dt)
	stars_fx.visible = ko > 0.0; stars_fx.position = Vector3(0, 0.5, 0) - face_dir * 1.2
	marker.rotation.y = atan2(face_dir.x, face_dir.z); marker.visible = ko <= 0.0; marker.position.y = 0.04
	var top := seat_y + 2.25
	if name_tag: name_tag.position.y = top; name_tag.visible = ko <= 0.0
	bubble.position.y = top + 0.6; emote_pic.position.y = top + 0.75; emote_pic.visible = emote_t > 0.0
	for i in bag.size():
		var n: Loot = bag[i]; n.global_position = position + Vector3(0, 1.9 + i * 0.32, 0) + face_dir * 0.1
