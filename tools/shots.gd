extends Node
# Test driver: PC_TEST=script name. Plays through the real menus and saves pictures to SHOTS.
var m: Node
var dir := OS.get_environment("SHOTS")
var n := 0
func _ready() -> void:
	m = get_parent(); call.call_deferred(OS.get_environment("PC_TEST"))
func shot(name_: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [dir, n, name_]); n += 1
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func key(k: int, hold := 0.08) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
		if d: await wait(hold)
	await wait(0.08)
# Pictures of each mode while bots play. MODES=a,b SIZE=4
func modes() -> void:
	Game.save.rules.size = maxi(2, int(OS.get_environment("SIZE"))); var at := OS.get_environment("AT").split(",") if OS.has_environment("AT") else PackedStringArray(["3", "25", "50"])
	for id in OS.get_environment("MODES").split(","):
		m.leave_arena(); Game.seats.clear(); Game.join("kb1"); Game.fill(); Game.start_match(); m.mode_id = id; m.play_round(); await wait(2.4)
		var w: World = m.world; w.running = false; Game.seat_of("kb1").dev = "bot"
		for t in at:
			while w.t < float(t) and not w.over: w.step(1.0 / 60.0)
			await wait(0.5); await shot("%s_%s" % [id, t])
	get_tree().quit()
# The whole menu flow with a person on the keyboard.
func flow() -> void:
	Game.save.rules.rounds = 5; Game.save.rules.length = 0.06; await wait(0.3); await shot("menu")
	await key(KEY_J); await wait(0.3); await shot("lobby"); await key(KEY_J); await wait(0.3); await shot("characters")
	await key(KEY_D); await key(KEY_J); await wait(1.1); await shot("rules"); await wait(0.4); await key(KEY_J); await wait(1.0); await shot("count")
	for r in 8:
		while m.where in ["round", "starting"]: await wait(0.2)
		await wait(1.8); await shot("after_%d_%s" % [r, m.where])
		if m.where == "awards": break
		await key(KEY_J); await wait(0.6); await shot("next_%d_%s" % [r, m.where])
		var t := 0
		while m.where == "mode_pick" and t < 12: t += 1; await key(KEY_J); await wait(0.5)
		if m.where == "rules_card": await wait(0.8); await key(KEY_J)
		await wait(2.0)
		if r == 0: await key(KEY_ESCAPE); await wait(0.3); await shot("pause"); await key(KEY_J)
	print("flow ended in ", m.where, " stars ", Game.stars); get_tree().quit()
# A whole match at five times the speed, reacting to whatever screen is up, then a rematch.
func whole() -> void:
	Game.save.rules.rounds = 5; Game.save.rules.length = 0.25; Game.save.rules.size = maxi(2, int(OS.get_environment("SIZE"))); Engine.time_scale = 5.0; var seen := ""; var ends := 0; var t := 0.0
	while t < 1200.0:
		await wait(1.0); t += 1.0
		if m.where != seen: seen = m.where; print(int(t), " ", seen, " round ", Game.round_no, " ", m.mode_id, " ", Game.stars); await shot(seen)
		if m.where == "awards": ends += 1; if ends == 2: break
		if m.where != "round": await key(KEY_J, 0.3)
	print("flow ended in ", m.where, " played ", Game.save.stats.played, " history ", Game.history); get_tree().quit()
# The one item that had no picture: render it from its model.
func icon() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(512, 512); vp.transparent_bg = true; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var c := Camera3D.new(); c.fov = 25; vp.add_child(c); c.look_at_from_position(Vector3(2.6, 3.4, 3.4), Vector3(0, 0.15, 0)); var l := DirectionalLight3D.new(); vp.add_child(l); l.rotation = Vector3(-1.0, 0.6, 0); l.light_energy = 1.6; vp.add_child(Data.model("greased_rail")); vp.add_child(Data.model("track_straight")); await wait(0.5); await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png(dir + "/rail.png"); get_tree().quit()
func tie() -> void:
	Game.save.rules.size = 2; Game.save.rules.rounds = 5; Game.seats.clear(); Game.join("kb1"); Game.fill(); Game.start_match(); Game.stars = [3, 9]; Game.round_no = 4; m.mode_id = "showdown"; m.result(0); await wait(1.5); await shot("level"); await key(KEY_J); await wait(1.0); await shot("card"); await key(KEY_J); var t := 0
	while m.where != "awards" and t < 25: t += 1; await wait(1.0)
	await shot("end"); print("flow ended in ", m.where); get_tree().quit()
# Real key and gamepad events in, movement and actions out.
func hands() -> void:
	Game.save.rules.size = 2; Game.save.rules.events = false; await wait(0.3); await key(KEY_J); await wait(0.3)
	var pad := func(b: int, on: bool) -> void: var e := InputEventJoypadButton.new(); e.device = 1; e.button_index = b; e.pressed = on; e.pressure = 1.0; Input.parse_input_event(e)
	pad.call(JOY_BUTTON_A, true); await wait(0.1); pad.call(JOY_BUTTON_A, false); await key(KEY_COMMA); await wait(0.2)
	print("joined ", Game.seats.map(func(s: Seat) -> String: return s.dev)); await shot("lobby3"); m.pick_character(); await wait(0.3); await key(KEY_J); await key(KEY_DOWN); await key(KEY_COMMA)
	var ax := InputEventJoypadMotion.new(); ax.device = 1; ax.axis = JOY_AXIS_LEFT_X; ax.axis_value = 1.0; Input.parse_input_event(ax); await wait(0.1); ax = ax.duplicate(); ax.axis_value = 0.0; Input.parse_input_event(ax); await wait(0.1); await shot("pick3")
	pad.call(JOY_BUTTON_A, true); await wait(0.1); pad.call(JOY_BUTTON_A, false); await wait(1.2); print("state ", m.where, " ", Game.seats.map(func(s: Seat) -> String: return s.dev + "=" + s.character))
	m.mode_id = "gold_rush"; m.play_round(); await wait(2.6); var w: World = m.world; var who := {}
	for a in w.actors: if a.seat.human(): who[a.seat.dev] = a; a.safe = 99.0
	for q in [["kb1", KEY_D], ["kb2", KEY_LEFT]]: var p: Vector3 = who[q[0]].position; await key(q[1], 0.7); print(q[0], " moved ", who[q[0]].position - p)
	var p1: Vector3 = who.pad1.position; ax = ax.duplicate(); ax.axis_value = -1.0; Input.parse_input_event(ax); await wait(0.6); print("pad1 moved ", who.pad1.position - p1)
	for q in [["kb1", KEY_K, "tool_cd"], ["kb1", KEY_L, "skill_cd"], ["kb2", KEY_PERIOD, "tool_cd"], ["kb2", KEY_SLASH, "skill_cd"]]: await key(q[1]); print(q[0], " ", q[2], " ", who[q[0]].get(q[2]))
	pad.call(JOY_BUTTON_X, true); await wait(0.1); pad.call(JOY_BUTTON_X, false); print("pad1 tool_cd ", who.pad1.tool_cd); await shot("three")
	m.on_pad("pad1", false); print("dropped -> ", who.pad1.seat.dev); m.on_pad("pad1", true); print("back -> ", who.pad1.seat.dev); print("flow ended in ", m.where); get_tree().quit()
func pages() -> void:
	m.wardrobe(1); await wait(0.6); await shot("wardrobe"); Game.save.stats.played = 9; m.wardrobe(4); await wait(0.6); (m.now.find_child("Tabs", true, false) as TabContainer).current_tab = 2; await wait(0.5); await shot("wardrobe2")
	m.settings(); await wait(0.5); await shot("settings"); m.statistics(); await wait(0.3); await shot("stats"); m.menu(); m.lobby(); m.games(); await wait(0.3); await shot("games"); m.menu(); m.notice("Online play is not ready yet", "For now everyone plays on this screen."); await wait(0.3); await shot("notice")
	Game.save.rules.size = 2; Game.seats.clear(); Game.join("kb1"); Game.fill(); Game.start_match(); m.tales(); await wait(0.5); await shot("tale_write"); await key(KEY_ENTER); await wait(0.3); await shot("tale_vote"); await key(KEY_J); await wait(0.3); await shot("tale_end")
	get_tree().quit()
