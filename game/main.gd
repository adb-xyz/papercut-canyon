extends Node
# Runs the whole game: menus, lobby, rounds, results and awards. Every screen is a function that fills in a scene from screens/.
var stage: Node # the arena, or nothing
var layer: CanvasLayer
var now: Control
var where := ""
var world: World
var hud: Hud
var mode_id := ""
var next_mode := ""
var overlay: Control
var tick := 0.0
var deciding := {} # character select: device -> {at, ready}
var nav_t := {}
var capture := {}
var toast: Label

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for q in [[KEY_KP_1], [KEY_COMMA]]: var k := InputEventKey.new(); k.physical_keycode = q[0]; InputMap.action_add_event("ui_accept", k)
	stage = Node.new(); stage.process_mode = PROCESS_MODE_PAUSABLE; add_child(stage)
	layer = CanvasLayer.new(); add_child(layer)
	var top := CanvasLayer.new(); top.layer = 5; add_child(top)
	toast = Label.new(); toast.theme = load("res://themes/papercut_theme.tres"); toast.theme_type_variation = "LightHeadingLabel"; toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); toast.position.y -= 150; toast.grow_horizontal = Control.GROW_DIRECTION_BOTH; toast.add_theme_constant_override("outline_size", 18); toast.add_theme_color_override("font_outline_color", Color("2b1d14")); toast.modulate.a = 0; top.add_child(toast)
	Pads.pressed.connect(on_press); Pads.pad_changed.connect(on_pad)
	looks(); menu()
	if OS.has_environment("PC_TEST"): add_child(load("res://tools/shots.gd").new())

func say(t: String) -> void:
	toast.text = t; var tw := create_tween(); toast.modulate.a = 1.0; tw.tween_interval(2.2); tw.tween_property(toast, "modulate:a", 0.0, 0.5)
func open(id: String, name_ := "") -> Control:
	close_over()
	if now: layer.remove_child(now); now.queue_free()
	now = Ui.screen(id); where = name_ if name_ != "" else id; layer.add_child(now); wire(now); return now
func wire(n: Node) -> void:
	for b in n.find_children("*", "BaseButton", true, false): if not b.pressed.is_connected(click): b.pressed.connect(click)
func click() -> void: Sfx.play("click")
func on(n: String, f: Callable, root: Node = null) -> Button:
	var b := Ui.find(root if root else now, n) as Button; b.pressed.connect(f); return b
func leave_arena() -> void:
	get_tree().paused = false
	if world: world.queue_free(); world = null
	if hud: hud.queue_free(); hud = null
func over_with(c: Control) -> void: close_over(); overlay = c; layer.add_child(c); wire(c)
func close_over() -> void: if overlay: layer.remove_child(overlay); overlay.queue_free(); overlay = null

# ---- main menu ----
func menu() -> void:
	leave_arena(); Sfx.song("menu"); open("main_menu")
	var first := on("PlayOnThisScreenButton", play_here)
	on("PlayOnlineButton", func() -> void: notice("Online play is not ready yet", "For now everyone plays on this screen, with up to eight people on gamepads and one keyboard. Bots fill the empty seats."))
	on("WardrobeButton", wardrobe.bind(0)); on("StatisticsButton", statistics); on("SettingsButton", settings)
	var q := on("QuitButton", func() -> void: get_tree().quit()); q.visible = not OS.has_feature("web"); Ui.focus(first)

func play_here() -> void:
	Pads.flush()
	if Game.humans().is_empty(): Game.seats.clear(); Game.join(Pads.last)
	lobby()

func notice(title: String, text: String) -> void:
	var back := get_viewport().gui_get_focus_owner(); var c := CenterContainer.new(); c.theme = load("res://themes/papercut_theme.tres"); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := Ui.box(Ui.panel(c, "PaperPanel"), true, 24); Ui.label(v, title, "HeadingLabel", 0, 1); var l := Ui.label(v, text, "", 0, 1); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 820
	var b := Ui.button(v, "All right", "PrimaryButton", "check"); b.size_flags_horizontal = Ui.MID; over_with(c); b.pressed.connect(func() -> void: close_over(); if is_instance_valid(back): back.grab_focus()); Ui.focus(b)

# ---- lobby ----
func lobby() -> void:
	leave_arena(); Sfx.song("menu"); Game.drop_bots(); open("lobby"); var r := Game.rules()
	on("BackButton", menu); var code := Ui.find(now, "RoomCode"); Ui.clear(code); Ui.label(code, "Join: J, comma, or A on a gamepad.  Leave: skill button.", "", 28)
	var p := Ui.find(now, "HostRules").get_child(0); Ui.clear(p); Ui.label(p, "Match rules", "HeadingLabel")
	Ui.option(p, "Team size", ["2 against 2", "3 against 3", "4 against 4"], int(r.size) - 2, func(i: int) -> void:
		if maxi(Game.team(0).size(), Game.team(1).size()) > i + 2: say("More players have joined than that"); lobby(); return
		r.size = i + 2; Game.store(); seats_view())
	Ui.option(p, "Rounds", ["5 rounds", "7 rounds", "9 rounds"], (int(r.rounds) - 5) / 2, func(i: int) -> void: r.rounds = 5 + i * 2; Game.store())
	Ui.option(p, "Length", ["Short", "Normal"], 0 if r.length < 0.9 else 1, func(i: int) -> void: r.length = [0.6, 1.0][i]; Game.store())
	Ui.option(p, "Bots", ["Easy", "Normal", "Hard"], int(r.level), func(i: int) -> void: r.level = i; Game.store())
	Ui.toggle(p, "Items", r.items, func(v: bool) -> void: r.items = v; Game.store()); Ui.toggle(p, "Random events", r.events, func(v: bool) -> void: r.events = v; Game.store())
	Ui.toggle(p, "Bots fill empty seats", r.bots, func(v: bool) -> void: r.bots = v; Game.store(); seats_view())
	Ui.button(p, "Choose the games", "PaperButton", "rules").pressed.connect(games)
	on("SwapSidesButton", func() -> void: Game.swap_sides(); seats_view()); Ui.find(now, "PickACharacterButton").visible = false
	var go := on("ReadyButton", func() -> void:
		if Game.humans().is_empty(): Game.join(Pads.last)
		pick_character()); go.text = "Pick characters"; wire(p); seats_view(); Ui.focus(go)
func seats_view() -> void:
	if where != "lobby": return
	for t in 2:
		var v := Ui.find(now, Data.TEAM[t]).get_child(0); for c in v.get_children(): if c != v.get_child(0): v.remove_child(c); c.queue_free()
		var mates := Game.team(t)
		for i in int(Game.rules().size):
			var s: Seat = mates[i] if i < mates.size() else null; var r := Ui.box(v, false, 16); var f := Ui.pic(r, "hud/seat_" + (Data.TEAM_ID[t] if s else "empty"), 112)
			if s: var h := Ui.pic(f, "portraits/%s_neutral" % s.character, 96); h.position = Vector2(8, 2); h.size = Vector2(96, 96)
			var n := Ui.box(r, true, 0, 1); n.size_flags_horizontal = Ui.FILL; Ui.label(n, s.title if s else ("Bot" if Game.rules().bots else "Open seat"), "LightLabel"); Ui.label(n, {"kb1": "Keyboard, WASD side", "kb2": "Keyboard, arrow side"}.get(s.dev, "Gamepad %d" % (int(s.dev.substr(3)) + 1)) if s else "Press a button to join", "LightLabel", 24)
			if s: Ui.pic(r, "glyphs/" + ("gamepad" if s.dev.begins_with("pad") else "keyboard"), 40)
func games() -> void:
	var c := CenterContainer.new(); c.theme = load("res://themes/papercut_theme.tres"); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_STOP; var v := Ui.box(Ui.panel(c, "PaperPanel"), true, 6); Ui.label(v, "Games in the mix", "HeadingLabel"); var first: CheckButton
	for m in Data.MODE_ORDER:
		var b := Ui.toggle(v, Data.MODES[m].name + ("  (needs a keyboard)" if m == "tall_tales" else ""), Game.rules().modes.get(m, true), func(x: bool) -> void: Game.rules().modes[m] = x; Game.store()); b.custom_minimum_size.x = 700; if first == null: first = b
	Ui.label(v, "The last round is always the Showdown.", "", 26); var ok := Ui.button(v, "Done", "PrimaryButton", "check"); over_with(c); ok.pressed.connect(func() -> void: close_over(); Ui.focus(Ui.find(now, "ReadyButton"))); Ui.focus(first)

# ---- character select: everybody at once, each with their own marker ----
func pick_character() -> void:
	open("character_select"); deciding.clear(); on("BackButton", lobby).focus_mode = Control.FOCUS_NONE; Pads.flush()
	for s in Game.humans(): deciding[s.dev] = {"at": Vector2i(Data.CAST[s.team].find(s.character), s.team), "ready": false}
	for t in 2: for id in Data.CAST[t]:
		var p: Control = Ui.find(now, id.capitalize()); var v := p.get_child(0).get_child(1); for c in v.get_children(): if c is Label and c.text.begins_with("Taken"): c.queue_free()
		var b := Ui.label(v, Data.CHARS[id].blurb, "LightLabel", 21); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var tags := Ui.box(p, false, 6); tags.name = "Tags"; tags.size_flags_vertical = Control.SIZE_SHRINK_END; tags.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		p.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: click_card(Vector2i(Data.CAST[t].find(id), t)))
		for c in p.find_children("*", "Control", true, false): c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags_view()
func click_card(at: Vector2i) -> void:
	for d in deciding: if not deciding[d].ready and not d.begins_with("pad"): deciding[d].at = at; confirm_card(d); return
	for d in deciding: if not deciding[d].ready: deciding[d].at = at; confirm_card(d); return
func confirm_card(d: String) -> void:
	var at: Vector2i = deciding[d].at; var id: String = Data.CAST[at.y][at.x]; var n := 0
	for o in deciding: if o != d and deciding[o].ready: if deciding[o].at == at: say("Already taken"); return
	for o in deciding: if o != d and deciding[o].ready and deciding[o].at.y == at.y: n += 1
	if n >= int(Game.rules().size): say("That team is full"); return
	deciding[d].ready = true; Sfx.play("join"); tags_view(); var _x := id
	for o in deciding: if not deciding[o].ready: return
	for o in deciding: var s := Game.seat_of(o); s.team = deciding[o].at.y; s.character = Data.CAST[s.team][deciding[o].at.x]
	where = "starting"; await get_tree().create_timer(0.7).timeout; start_match()
func tags_view() -> void:
	for t in 2: for i in 4:
		var id: String = Data.CAST[t][i]; var p: Control = Ui.find(now, id.capitalize()); var g := p.get_node("Tags"); Ui.clear(g); var here := false
		for d in deciding:
			if deciding[d].at != Vector2i(i, t): continue
			here = true; var c := Ui.panel(g, "PaperPanel" if not deciding[d].ready else "RibbonPanel"); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_theme_stylebox_override("panel", chip_box(deciding[d].ready)); Ui.label(c, Game.seat_of(d).title.replace("Player ", "P") + (" ready" if deciding[d].ready else ""), "LightLabel", 26)
		p.modulate = Color.WHITE if here else Color(0.72, 0.72, 0.72)
func chip_box(r: bool) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = Color("b8402f") if r else Color("2b1d14"); b.set_corner_radius_all(10); b.content_margin_left = 12; b.content_margin_right = 12; b.set_border_width_all(3); b.border_color = Color("fff6e0"); return b

# ---- match ----
func start_match() -> void:
	Game.drop_bots(); Game.fill(); Game.start_match(); var p := Game.playlist(); rules_card(p[Game.rng.randi() % p.size()] if Game.total_rounds > 1 else "showdown")
var asked := {}
func rules_card(m: String) -> void:
	leave_arena(); mode_id = m; open("rules_card"); asked.clear(); tick = 10.0; var d: Dictionary = Data.MODES[m]; Pads.flush()
	now.get_node("Backdrop").texture = Data.tex("mode_cards/" + m); var h := Ui.find(now, "Card").get_child(0); h.get_child(0).texture = Data.tex("mode_cards/" + m); var v := h.get_child(1)
	var bar := Ui.find(now, "Countdown"); var foot := bar.get_parent(); v.remove_child(foot); Ui.clear(v)
	var t := Ui.box(v, false, 16); Ui.pic(t, "icons/mode_" + m, 110); var tt := Ui.box(t, true, 0, 1); Ui.label(tt, d.name, "TitleLabel", 58); Ui.label(tt, "Tie-break duel" if Game.round_no >= Game.total_rounds else ("Final round, worth 6 stars" if m == "showdown" else "Round %d of %d" % [Game.round_no + 1, Game.total_rounds]), "", 28)
	for i in (2 if d.goal[0] != d.goal[1] else 1):
		var r := Ui.box(v, false, 14)
		if d.goal[0] != d.goal[1]: Ui.pic(r, "hud/marker_" + Data.TEAM_ID[i], 56)
		var l := Ui.label(r, d.goal[i] if Game.round_no < Game.total_rounds else "One duel decides the match. Wait for DRAW, then shoot first."); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Ui.FILL; l.size_flags_vertical = Ui.MID
	v.add_child(HSeparator.new()); var people := Game.humans(); var dev: String = people[0].dev if people.size() else "kb1"
	for q in [["act", d.act], ["tool", "Lasso or bow" if m != "high_noon" else "Shoot"], ["skill", "Your skill"], ["abil", "Team ability, all together, once"]]:
		if (m == "high_noon" and q[0] in ["skill", "abil"]) or m == "tall_tales": continue
		var r := Ui.box(v, false, 14); key_pic(r, dev, q[0]); var l := Ui.label(r, q[1]); l.size_flags_vertical = Ui.MID
	v.add_child(foot); wait_text = foot.get_child(0); wait_text.text = "Starts in"
var wait_text: Label
func key_pic(p: Node, dev: String, a: String) -> void:
	var t := Pads.label(dev, a) if a != "abil" else ""
	var path: String = ("input/pad_" if dev.begins_with("pad") else "input/key_") + t.to_lower()
	if t != "" and ResourceLoader.exists("res://ui/%s.png" % path): Ui.pic(p, path, 52); return
	var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", chip_box(false)); c.size_flags_vertical = Ui.MID; p.add_child(c); Ui.label(c, t if t != "" else Pads.abil_label(dev), "LightLabel", 26)

func play_round() -> void:
	if mode_id == "tall_tales": tales(); return
	if now: layer.remove_child(now); now.queue_free(); now = null
	where = "round"; Sfx.song("showdown" if mode_id in ["showdown", "high_noon"] else "round"); Pads.flush()
	world = World.new(); stage.add_child(world); world.setup(mode_id, Game.seats); var me := world
	hud = Hud.new(); layer.add_child(hud); hud.process_mode = PROCESS_MODE_PAUSABLE; hud.setup(world)
	world.finished.connect(func(win: int) -> void: round_over(win, me))
	for t in ["3", "2", "1"]:
		hud.shout(t, 0.7); Sfx.play("tick"); await get_tree().create_timer(0.7, false).timeout
		if world != me: return
	hud.shout("Go!" if mode_id != "high_noon" else "High noon!", 0.8); Sfx.play("go"); world.running = true
func round_over(win: int, me: World) -> void:
	hud.shout("Draw!" if win < 0 else Data.TEAM[win] + " win!", 2.2); Sfx.play("win"); await get_tree().create_timer(2.6, false).timeout
	if world == me: result(win)

func result(win: int) -> void:
	if Game.round_no >= Game.total_rounds: # the tie-break duel
		if win < 0: win = Game.rng.randi() % 2
		Game.history.append({"mode": mode_id, "winner": win}); leave_arena(); awards(win); return
	var got := Game.score(mode_id, win); leave_arena(); open("round_result"); Sfx.song("menu"); Pads.flush()
	now.get_node("Backdrop").texture = Data.tex("mode_cards/" + mode_id); Ui.find(now, "Banner").get_child(0).text = ("%s win %s" % [Data.TEAM[win], Data.MODES[mode_id].name]) if win >= 0 else Data.MODES[mode_id].name + " is a draw"
	for t in 2:
		var v := Ui.find(now, Data.TEAM[t]).get_child(0); var faces := v.get_child(1); Ui.clear(faces)
		for s in Game.team(t): Ui.pic(faces, "portraits/%s_%s" % [s.character, "cheer" if win == t else ("neutral" if win < 0 else "dizzy")], 150, 180)
		var row := v.get_child(2); Ui.clear(row); row.alignment = BoxContainer.ALIGNMENT_CENTER; var n := mini(12, Game.stars[t])
		for i in maxi(n, 6): var p := Ui.pic(row, "hud/star_full" if i < n else "hud/star_empty", 52); if i >= n - got[t] and i < n: p.pivot_offset = Vector2(26, 26); p.scale = Vector2.ZERO; var tw := p.create_tween(); tw.tween_interval(0.4 + 0.2 * (i - n + got[t])); tw.tween_callback(Sfx.play.bind("coin")); tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		v.get_child(3).text = "%d stars%s" % [Game.stars[t], ", %d this round" % got[t] if got[t] else ""]
	var b := on("NextRoundButton", after_result); b.text = "Next round" if Game.round_no < Game.total_rounds else "See the result"; Ui.focus(b)
	if Game.seats.any(func(s: Seat) -> bool: return not s.human()): var l := Ui.label(b.get_parent(), "Want to join? Press your action button to take over a bot.", "LightLabel", 28, 1); l.size_flags_horizontal = Ui.MID
func after_result() -> void:
	if Game.round_no >= Game.total_rounds:
		if Game.trailing() < 0: rules_card("high_noon")
		else: awards(1 - Game.trailing())
	elif Game.round_no == Game.total_rounds - 1: rules_card("showdown")
	else: pick_mode()

func pick_mode() -> void:
	var t := Game.trailing(); var offers := Game.offer(); open("mode_pick"); Pads.flush(); var chooser := t >= 0 and Game.team(t).any(func(s: Seat) -> bool: return s.human())
	Ui.find(now, "Banner").get_child(0).text = "The scores are level, so the game picks round %d" % (Game.round_no + 1) if t < 0 else "The %s are behind, so they pick round %d" % [Data.TEAM[t], Game.round_no + 1]
	var cards := Ui.find(now, "Cards"); Ui.clear(cards); var bs: Array = []
	for m in offers:
		var v := Ui.box(Ui.panel(cards, "PaperPanel"), true, 12); Ui.pic(v, "mode_cards/" + m, 460, 259); var h := Ui.box(v, false, 14); Ui.pic(h, "icons/mode_" + m, 100); var x := Ui.box(h, true, 0, 1); Ui.label(x, Data.MODES[m].name, "HeadingLabel", 38); Ui.label(x, Data.MODES[m].type)
		var b := Ui.button(v, "Pick this", "IndianButton" if t == 1 else ("CowboyButton" if t == 0 else "PaperButton")); b.disabled = not chooser; b.pressed.connect(func() -> void: if where == "mode_pick": rules_card(m)); bs.append(b)
	wire(cards)
	if chooser: picker = t; Ui.focus(bs[0]); return
	picker = -1; var mine := now
	await get_tree().create_timer(1.6).timeout
	if now != mine: return
	var i := Game.rng.randi() % offers.size(); bs[i].theme_type_variation = "PrimaryButton"; bs[i].disabled = false; bs[i].text = "Picked!"; Sfx.play("join"); await get_tree().create_timer(1.1).timeout
	if now == mine: rules_card(offers[i])
var picker := -1

func awards(win: int) -> void:
	Game.finish(win); open("awards"); Sfx.song("menu"); Sfx.play("win"); var a := Game.awards(); var page := Ui.find(now, "Page"); page.get_child(0).text = "%s win the match, %d to %d" % [Data.TEAM[win], Game.stars[win], Game.stars[1 - win]] if Game.trailing() >= 0 else "%s win the match in a duel" % Data.TEAM[win]
	var g := Ui.find(now, "Posters")
	for t in 2: for id in Data.CAST[t]:
		var p := Ui.find(now, id.capitalize() + "Poster"); var s := Game.taken(id)
		if s == null: g.remove_child(p); p.queue_free(); continue
		p.get_node("Portrait").texture = Data.tex("portraits/%s_%s" % [id, "cheer" if t == win else "neutral"]); p.get_node("Player").text = s.title; p.get_node("Award").text = a[s]
	g.columns = maxi(2, mini(4, ceili(Game.seats.size() / 2.0)))
	var b := on("RematchSwapSidesButton" if Ui.find(now, "RematchSwapSidesButton") else "Rematch,SwapSidesButton", func() -> void: Game.drop_bots(); Game.swap_sides(); start_match()); on("BackToLobbyButton", lobby); Ui.focus(b)

# ---- Tall Tales: write in turn on one keyboard, then vote in turn ----
const TALES := ["The bison asked for directions, and got them.", "I lassoed the moon. It lassoed me back.", "Nobody saw the pie. The pie saw everybody.", "My horse still won’t talk about the bridge.", "The train was late, so we robbed the station clock.", "I shot an arrow at noon. It landed on Tuesday.", "The canyon echoed first. I only answered.", "We counted our horses twice. They counted us once."]
func tales() -> void:
	open("tall_tales"); Sfx.song("menu"); var all: Array = []; var bank := TALES.duplicate(); bank.shuffle(); var mine := now; var grid := Ui.find(now, "Tales"); var write: Control = Ui.find(now, "Write"); var line: LineEdit = Ui.find(now, "Legend"); var title: Label = Ui.find(now, "Banner").get_child(0); var tell: Button = Ui.find(now, "TellItButton"); line.max_length = 70; Ui.clear(grid)
	for s in Game.humans():
		title.text = "%s, tell a tall tale. Others, look away!" % s.title; line.text = ""; Ui.focus(line); await Promise.any([tell.pressed, line.text_submitted])
		if now != mine: return
		all.append({"by": s, "text": line.text.strip_edges() if line.text.strip_edges() != "" else "I had a story, but my horse ate it.", "n": 0})
	for s in Game.seats: if not s.human() and all.size() < 6: all.append({"by": s, "text": bank.pop_back(), "n": 0})
	all.shuffle(); write.visible = false
	for s in Game.humans():
		title.text = "%s, vote for the best tale" % s.title; Ui.clear(grid); var vote := Vote.new(); var first: Button
		for t in all:
			var p := Ui.panel(grid, "PaperPanel"); p.custom_minimum_size.x = 760; var r := Ui.box(p, false, 16); var l := Ui.label(r, t.text); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Ui.FILL; l.size_flags_vertical = Ui.MID; var b := Ui.button(r, "", "IconPrimaryButton", "vote"); b.disabled = t.by == s; b.pressed.connect(func() -> void: vote.done.emit(t)); if first == null and not b.disabled: first = b
		wire(grid); Ui.focus(first); var got: Dictionary = await vote.done
		if now != mine: return
		got.n += 1
	for s in Game.seats: if not s.human(): var o := all.filter(func(t: Dictionary) -> bool: return t.by != s); o[Game.rng.randi() % o.size()].n += 1
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n > b.n); Ui.clear(grid); title.text = "The tallest tale"
	for t in all: var r := Ui.box(Ui.panel(grid, "PaperPanel"), false, 16); r.get_parent().custom_minimum_size.x = 760; Ui.pic(r, "portraits/%s_neutral" % t.by.character, 80); var l := Ui.label(r, t.text); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Ui.FILL; l.size_flags_vertical = Ui.MID; Ui.label(r, str(t.n), "HeadingLabel"); t.by.add("tale", t.n)
	var n := [0, 0]
	for t in all: if t.n == all[0].n: n[t.by.team] += 1
	var nx := Ui.button(Ui.find(now, "Page"), "Carry on", "PrimaryButton", "play"); nx.size_flags_horizontal = Ui.MID; Ui.focus(nx); await nx.pressed
	if now == mine: result(-1 if n[0] and n[1] else (0 if n[0] else 1))
class Vote extends RefCounted:
	signal done(t: Dictionary)
class Promise extends RefCounted:
	signal done
	static func any(s: Array) -> void:
		var p := Promise.new()
		for x in s: x.connect(func(_a: Variant = null) -> void: p.done.emit(), CONNECT_ONE_SHOT)
		await p.done

# ---- pause ----
func pause() -> void:
	if where != "round" or overlay: return
	get_tree().paused = true; var p := Ui.screen("pause"); p.get_node("Backdrop").modulate.a = 0.0; over_with(p)
	Ui.focus(on("CarryOnButton", unpause, p)); on("LeaveMatchButton", func() -> void: close_over(); lobby(), p)
	on("RulesButton", func() -> void: var d: Dictionary = Data.MODES[mode_id]; notice(d.name, "%s: %s\n%s: %s" % [Data.TEAM[0], d.goal[0], Data.TEAM[1], d.goal[1]]); re_pause = true, p); Ui.find(p, "SettingsButton").visible = false
var re_pause := false
func unpause() -> void: close_over(); get_tree().paused = false; Pads.flush()

# ---- wardrobe, statistics, settings ----
func wardrobe(at: int) -> void:
	open("wardrobe"); on("BackButton", menu); var ids: Array = Data.CAST[0] + Data.CAST[1]; var id: String = ids[at]; var worn: Dictionary = Game.save.worn.get(id, {}); var pv := Ui.find(now, "Preview") as PanelContainer; pv.theme_type_variation = "CowboyPanel" if at < 4 else "IndianPanel"; pv.custom_minimum_size.x = 460; Ui.clear(pv)
	var v := Ui.box(pv, true, 8, 1); var c := SubViewportContainer.new(); c.stretch = true; c.custom_minimum_size = Vector2(400, 560); v.add_child(c); var vp := SubViewport.new(); vp.transparent_bg = true; vp.own_world_3d = true; c.add_child(vp)
	var cam := Camera3D.new(); cam.fov = 30; vp.add_child(cam); cam.position = Vector3(0, 1.35, 5.4); cam.rotation.x = -0.05; var sun := DirectionalLight3D.new(); vp.add_child(sun); sun.rotation = Vector3(-0.8, -0.5, 0); sun.light_energy = 1.3; var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Data.COLOR[0 if at < 4 else 1]; we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color.WHITE; we.environment.ambient_light_energy = 0.55; vp.add_child(we)
	doll = Node3D.new(); vp.add_child(doll); var tabs: TabContainer = Ui.find(now, "Tabs")
	var show_doll := func() -> void:
		Ui.clear(doll); var riding: bool = tabs.current_tab == 2; var r := Rig.new().setup(id, worn); doll.add_child(r); cam.position.z = 4.3 if not riding else 7.0; cam.position.y = 1.15 if not riding else 1.6; doll.rotation.y = 0.35 if not riding else 0.9
		if riding: r.riding = true; r.position.y = Data.CHARS[id].seat; doll.add_child(Horse.new().setup(Data.CHARS[id].horse, 0, worn))
	Ui.label(v, Data.full_name(id), "LightHeadingLabel", 0, 1); var nav := Ui.box(v, false, 20, 1); var prev := Ui.button(nav, "", "IconButton", "back"); prev.pressed.connect(wardrobe.bind((at + 7) % 8)); var nx := Ui.button(nav, "", "IconButton", "next"); nx.pressed.connect(wardrobe.bind((at + 1) % 8))
	var sets := [["hat", Data.HATS, "hat_"], ["bandana", Data.BANDANAS, "bandana_"], ["saddle", Data.SADDLES, ""]]
	for q in 3:
		var kind: String = sets[q][0]; var g := tabs.get_child(q); Ui.clear(g); var group: Array = []
		for i in range(-1, sets[q][1].size()):
			var pid: String = "" if i < 0 else sets[q][1][i]; var b := Ui.button(g, "Own" if i < 0 else ""); b.custom_minimum_size = Vector2(210, 200); b.toggle_mode = true; b.button_pressed = worn.get(kind, "") == pid; group.append(b)
			if i >= 0:
				b.icon = Data.tex("unlocks/" + sets[q][2] + pid); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.add_theme_constant_override("icon_max_width", 130)
				for n in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_color_override("icon_%s_color" % n, Color.WHITE)
				b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.4))
				if not Game.unlocked(kind, i): b.disabled = true; var need: int = Data.UNLOCK[kind][i] - Game.save.stats.played; b.text = "%d more" % need; b.add_theme_font_size_override("font_size", 22)
			b.pressed.connect(func() -> void:
				worn[kind] = pid; Game.save.worn[id] = worn; Game.store()
				for o in group: o.set_pressed_no_signal(o == b)
				show_doll.call())
	tabs.tab_changed.connect(func(_i: int) -> void: show_doll.call()); wire(now); show_doll.call(); Ui.focus(nx)
var doll: Node3D

func statistics() -> void:
	open("statistics"); Ui.focus(on("BackButton", menu)); var st: Dictionary = Game.save.stats; var v := Ui.find(now, "Totals").get_child(0); Ui.clear(v); var fav := "None yet"; var most := 0
	for m in st.modes: if int(st.modes[m]) > most: most = int(st.modes[m]); fav = Data.MODES[m].name
	for q in [[str(int(st.played)), "matches played"], [str(int(st.won)), "matches won"], [fav, "most played game"]]: Ui.label(v, q[0], "TitleLabel"); Ui.label(v, q[1])
	for t in 2:
		var n := int(st.side_played[t]); var pc := roundi(100.0 * st.side_won[t] / n) if n else 0; var bar := Ui.find(now, Data.TEAM[t] + "Bar") as ProgressBar; bar.value = pc; var row := bar.get_parent().get_child(bar.get_index() - 1); row.get_child(row.get_child_count() - 1).text = "%d%%" % pc if n else "No matches"

var who := "kb1"
func settings() -> void:
	open("settings"); var back := on("BackButton", menu)
	for q in [["MusicVolume", "music"], ["EffectsVolume", "effects"], ["ShoutsVolume", "shouts"]]: var s := Ui.find(now, q[0]) as HSlider; s.value = Game.save.sound[q[1]]; s.value_changed.connect(func(x: float) -> void: Game.save.sound[q[1]] = x; Sfx.volumes(); Game.store(); if q[1] != "music": Sfx.play("shout" if q[1] == "shouts" else "coin"))
	for q in [["FullScreen", "full"], ["InkLines", "ink"], ["PaperGrain", "grain"], ["CameraShake", "shake"]]: var c := Ui.find(now, q[0]) as CheckButton; c.button_pressed = Game.save.look[q[1]]; c.toggled.connect(func(x: bool) -> void: Game.save.look[q[1]] = x; looks(); Game.store())
	var o: Dictionary = Game.save.players[who]; var side := Ui.find(now, "Accessibility"); side.get_child(0).visible = false; var pick := Ui.option(side, "Settings for", ["Keyboard, WASD side", "Keyboard, arrow side", "Gamepads"], ["kb1", "kb2", "pad"].find(who), func(i: int) -> void: who = ["kb1", "kb2", "pad"][i]; settings()); side.move_child(pick.get_parent(), 0)
	for q in [["ToggleInsteadOfHold", "toggle"], ["OneHandedLayout", "one_hand"], ["LargeTeamMarkers", "markers"]]: var c := Ui.find(now, q[0]) as CheckBox; c.button_pressed = o[q[1]]; c.toggled.connect(func(x: bool) -> void: o[q[1]] = x; Game.store(); if q[1] == "one_hand": o.keys = {}; settings())
	var ko := Ui.find(now, "KnockOutTime") as HSlider; ko.step = 0.5; ko.value = o.ko; var kt := ko.get_parent().get_child(2) as Label; kt.text = "%s seconds" % o.ko; ko.value_changed.connect(func(x: float) -> void: o.ko = x; kt.text = "%s seconds" % x; Game.store())
	var dev := "pad0" if who == "pad" else who; var i := 0; var change := side.find_children("ChangeButton*", "Button", true, false); side.add_theme_constant_override("separation", 3)
	for a in Pads.ACTS:
		var b := change[i] as Button; i += 1; var r := b.get_parent(); r.get_child(0).visible = false; r.get_child(1).visible = false; key_pic(r, dev, a); r.move_child(r.get_child(r.get_child_count() - 1), 0)
		b.pressed.connect(func() -> void: b.text = "Press..."; b.release_focus(); await get_tree().process_frame; await get_tree().process_frame; capture = {"who": who, "act": a})
	var reset := Ui.button(pick.get_parent(), "Reset", "PaperButton"); reset.pressed.connect(func() -> void: o.keys = {}; Game.store(); settings()); reset.add_theme_font_size_override("font_size", 24); wire(now); Ui.focus(back)

func looks() -> void:
	var l: Dictionary = Game.save.look; load("res://materials/ink_line.tres").set_shader_parameter("width", 1.1 if l.ink else 0.0)
	if not l.grain or grain_off:
		grain_off = not l.grain
		for f in ResourceLoader.list_directory("res://materials"): if f.begins_with("paper_"): load("res://materials/" + f).set_shader_parameter("grain", 0.07 if l.grain else 0.0); kept.append(load("res://materials/" + f))
	if DisplayServer.get_name() == "headless": return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != l.full and not (OS.has_feature("web") and where == ""): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if l.full else DisplayServer.WINDOW_MODE_WINDOWED)
var grain_off := false
var kept := []

# ---- input for everybody ----
func _input(e: InputEvent) -> void:
	if capture.size() and e.is_pressed() and not e.is_echo():
		var code := 0; var kind := Pads.kind(Pads.device_of(e)) if not e is InputEventKey else "kb"
		if e is InputEventKey: code = e.physical_keycode
		elif e is InputEventJoypadButton: code = e.button_index
		elif e is InputEventJoypadMotion and e.axis_value > 0.6 and e.axis >= JOY_AXIS_TRIGGER_LEFT: code = -e.axis - 1
		else: return
		if (capture.who == "pad") != (kind == "pad"): return
		get_viewport().set_input_as_handled()
		if code != KEY_ESCAPE or kind == "pad": Game.save.players[capture.who].keys[capture.act] = code; Game.store()
		capture = {}; settings.call_deferred(); return
	var dev := Pads.device_of(e); var a := Pads.act_of(e)
	if e is InputEventKey and e.is_pressed() and not e.is_echo() and e.physical_keycode == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		if where == "round":
			get_viewport().set_input_as_handled()
			if overlay: unpause()
			else: pause()
		elif where in ["lobby", "settings", "statistics", "wardrobe"] and not overlay: menu()
		elif where == "character_select": lobby()
		return
	if where == "lobby" and not overlay and a in Pads.ACTS:
		if Game.seat_of(dev) == null: # the first press joins
			get_viewport().set_input_as_handled()
			if Game.join(dev): Sfx.play("join")
			else: say("Both teams are full")
			seats_view()
		elif a == "skill": Game.seats.erase(Game.seat_of(dev)); Game.names(); seats_view()
	if where in ["character_select", "starting", "rules_card"] and dev != "" and not e is InputEventMouse: get_viewport().set_input_as_handled(); Pads._input(e)
	if where == "mode_pick" and picker >= 0 and dev != "":
		var s := Game.seat_of(dev); if s and s.team != picker: get_viewport().set_input_as_handled()
	if where == "round_result" and a == "act" and Game.seat_of(dev) == null and not (e is InputEventKey and dev == "kb1" and Game.humans().is_empty()):
		var t := 0 if Game.team(0).filter(func(s: Seat) -> bool: return s.human()).size() <= Game.team(1).filter(func(s: Seat) -> bool: return s.human()).size() else 1
		for k in [t, 1 - t]:
			var free := Game.team(k).filter(func(s: Seat) -> bool: return not s.human())
			if free.size(): free[0].dev = dev; Game.names(); Sfx.play("join"); say("%s joins as %s" % [free[0].title, Data.full_name(free[0].character)]); get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("ui_cancel") and e is InputEventJoypadButton and where in ["lobby", "settings", "statistics", "wardrobe"] and not overlay: menu()

func on_press(dev: String, a: String) -> void:
	if where == "rules_card" and tick < 9.4 and Game.seat_of(dev) and a == "act":
		asked[dev] = true
		if asked.size() >= Game.humans().size(): tick = minf(tick, 0.01)
		else: wait_text.text = "%d of %d ready" % [asked.size(), Game.humans().size()]
	if where == "character_select" and deciding.has(dev):
		if a == "act" and not deciding[dev].ready: confirm_card(dev)
		elif a == "tool":
			if deciding[dev].ready: deciding[dev].ready = false; tags_view()
			else: lobby()
func on_pad(dev: String, on_: bool) -> void:
	if on_: for s in Game.seats: if s.lost_dev == dev: s.dev = dev; s.lost_dev = ""; Game.names(); say(s.title + " is back")
	if not on_:
		var s := Game.seat_of(dev); if s == null: return
		if where in ["lobby", "character_select"]: Game.seats.erase(s); Game.names(); lobby(); return
		s.lost_dev = dev; s.dev = "bot"; say("A gamepad dropped out, so a bot takes over"); Game.names()

func _process(dt: float) -> void:
	if where == "rules_card":
		tick -= dt; (Ui.find(now, "Countdown") as ProgressBar).value = 100.0 * (1.0 - tick / 10.0)
		if tick <= 0.0: where = "starting"; play_round()
	if where == "character_select":
		for d in deciding:
			if deciding[d].ready: continue
			var v := Pads.stick(d)
			if d.begins_with("pad"): var i := int(d.substr(3)); v += Vector2(int(Input.is_joy_button_pressed(i, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(i, JOY_BUTTON_DPAD_LEFT)), int(Input.is_joy_button_pressed(i, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(i, JOY_BUTTON_DPAD_UP)))
			nav_t[d] = nav_t.get(d, 0.0) - dt
			if v.length() < 0.5: nav_t[d] = 0.0; continue
			if nav_t[d] > 0.0: continue
			nav_t[d] = 0.24; var at: Vector2i = deciding[d].at
			if absf(v.x) > 0.5: at.x = posmod(at.x + int(signf(v.x)), 4)
			if absf(v.y) > 0.5: at.y = clampi(at.y + int(signf(v.y)), 0, 1)
			if at != deciding[d].at: deciding[d].at = at; Sfx.play("click"); tags_view()
	if re_pause and overlay == null: re_pause = false; if where == "round": pause()
