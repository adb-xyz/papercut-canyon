extends SceneTree
# Lays out the menu, HUD and result screens. They are pictures of the finished look: wire your own logic to the named nodes.
var base: Control
const COW := ["sheriff", "wrangler", "prospector", "engineer"]
const IND := ["rider", "archer", "scout", "herder"]
const SKILL := {"sheriff": ["Stand-off", "stand_off"], "wrangler": ["Wide loop", "wide_loop"], "prospector": ["Dynamite", "dynamite"], "engineer": ["Oil slick", "oil_slick"], "rider": ["Gallop", "gallop"], "archer": ["Long shot", "long_shot"], "scout": ["Decoy", "decoy"], "herder": ["Bison call", "bison_call"]}
const FILL := Control.SIZE_EXPAND_FILL
const MID := Control.SIZE_SHRINK_CENTER

func tex(p: String) -> Texture2D: return load("res://ui/%s.png" % p)
func add(n: Node, p: Node, nm := "") -> Node:
	if nm != "": n.name = nm
	p.add_child(n, true); n.owner = base; return n
func start(nm: String, bg: String, scrim := true) -> Control:
	base = Control.new(); base.name = nm; base.set_anchors_preset(Control.PRESET_FULL_RECT); base.theme = load("res://themes/papercut_theme.tres")
	var t := TextureRect.new(); t.texture = tex("mode_cards/" + bg); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.set_anchors_preset(Control.PRESET_FULL_RECT); add(t, base, "Backdrop")
	if scrim:
		var s := TextureRect.new(); s.texture = tex("panels/scrim"); s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; s.set_anchors_preset(Control.PRESET_FULL_RECT); add(s, base, "Scrim")
	return base
func margin(p: Node, m := 56) -> MarginContainer:
	var c := MarginContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); for s in ["left", "top", "right", "bottom"]: c.add_theme_constant_override("margin_" + s, m)
	return add(c, p, "Margin")
func bx(p: Node, vertical: bool, sep := 16, nm := "", al := 0) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	b.add_theme_constant_override("separation", sep); b.alignment = al; return add(b, p, nm if nm != "" else ("Column" if vertical else "Row"))
func lab(p: Node, t: String, v := "", al := 0, nm := "") -> Label:
	var l := Label.new(); l.text = t; if v != "": l.theme_type_variation = v
	l.horizontal_alignment = al; return add(l, p, nm if nm != "" else "Text")
func pic(p: Node, path: String, w: int, h: int, nm := "") -> TextureRect:
	var t := TextureRect.new(); t.texture = tex(path); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(w, h); t.size_flags_horizontal = MID; t.size_flags_vertical = MID; return add(t, p, nm if nm != "" else path.get_file().to_pascal_case())
func btn(p: Node, t: String, v := "", glyph := "", nm := "") -> Button:
	var b := Button.new(); b.text = t; if v != "": b.theme_type_variation = v
	if glyph != "": b.icon = tex("glyphs/" + glyph)
	return add(b, p, nm if nm != "" else (t if t != "" else glyph).to_pascal_case() + "Button")
func pan(p: Node, v: String, nm := "") -> PanelContainer:
	var c := PanelContainer.new(); c.theme_type_variation = v; return add(c, p, nm if nm != "" else v)
func prompt(p: Node, g: String, t: String, light := false) -> void:
	var r := bx(p, false, 8, "Prompt"); pic(r, "input/" + g, 60, 60); var l := lab(r, t, "LightLabel" if light else ""); l.size_flags_vertical = MID
func header(p: Node, t: String, back := true) -> HBoxContainer:
	var r := bx(p, false, 24, "Header"); if back: btn(r, "", "IconButton", "back").size_flags_vertical = MID
	var l := lab(r, t, "LightTitleLabel"); l.size_flags_horizontal = FILL; l.size_flags_vertical = MID; return r
func stars(p: Node, full: int, total: int, s := 48) -> void:
	var r := bx(p, false, 0, "Stars", 1); for i in total: pic(r, "hud/star_full" if i < full else "hud/star_empty", s, s)
func save(nm: String) -> void:
	var ps := PackedScene.new(); ps.pack(base); print(nm, " ", error_string(ResourceSaver.save(ps, "res://screens/%s.tscn" % nm))); base.free()

func main_menu() -> void:
	start("MainMenu", "showdown", false); var m := margin(base, 40); var c := bx(m, true, 2, "Menu", 1); c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pic(c, "logo/logo_papercut_canyon", 640, 300, "Logo")
	for b in [["Play on this screen", "PrimaryButton", "local"], ["Play online", "PrimaryButton", "online"], ["Wardrobe", "PaperButton", "hat"], ["Statistics", "PaperButton", "chart"], ["Settings", "PaperButton", "settings"], ["Quit", "PaperButton", "quit"]]:
		var x := btn(c, b[0], b[1], b[2]); x.custom_minimum_size.x = 520; x.size_flags_horizontal = MID; x.alignment = HORIZONTAL_ALIGNMENT_LEFT
	save("main_menu")

func seat(p: Node, id: String, who: String, state: String, side: String) -> void:
	var r := bx(p, false, 16, "Seat"); var f := pic(r, "hud/seat_" + (side if id != "" else "empty"), 112, 112, "Frame")
	if id != "":
		var h := pic(f, "portraits/%s_neutral" % id, 96, 96, "Portrait"); h.position = Vector2(8, 2); h.size = Vector2(96, 96)
	var v := bx(r, true, 0, "Name", 1); v.size_flags_horizontal = FILL; lab(v, who, "LightLabel"); lab(v, "The " + id.capitalize() if id != "" else "Press a button to join", "LightLabel").add_theme_font_size_override("font_size", 24)
	if state != "": var g := pic(r, "glyphs/" + state, 40, 40, "State"); g.modulate = Color("ffd257") if state == "ready" else Color.WHITE
func lobby() -> void:
	start("Lobby", "tall_tales"); var c := bx(margin(base, 36), true, 4, "Page"); var h := header(c, "Lobby")
	var code := pan(h, "PaperPanel", "RoomCode"); var cr := bx(code, false, 14); lab(cr, "Room code").size_flags_vertical = MID; lab(cr, "K7M2QX", "HeadingLabel"); btn(cr, "", "IconButton", "copy", "CopyButton").size_flags_vertical = MID
	var r := bx(c, false, 28, "Teams"); r.size_flags_vertical = FILL
	for T in [["cowboy", "Cowboys", "CowboyPanel", [["sheriff", "Dana", "ready"], ["wrangler", "Milo", "ready"], ["engineer", "Bot", "bot"], ["", "Open seat", ""]]], ["indian", "Indians", "IndianPanel", [["rider", "Noor", "ready"], ["archer", "Sam", "clock"], ["herder", "Bot", "bot"], ["", "Open seat", ""]]]]:
		var p := pan(r, T[2], T[1]); p.size_flags_horizontal = FILL; var v := bx(p, true, 14); var t := bx(v, false, 14); pic(t, "hud/marker_" + T[0], 64, 64); lab(t, T[1], "LightHeadingLabel"); for s in T[3]: seat(v, s[0], s[1], s[2], T[0])
	var o := pan(r, "PaperPanel", "HostRules"); o.custom_minimum_size.x = 520; var ov := bx(o, true, 0); lab(ov, "Match rules", "HeadingLabel")
	for q in [["Team size", ["2 against 2", "3 against 3", "4 against 4"], 1], ["Rounds", ["5 rounds", "7 rounds", "9 rounds"], 1]]:
		var qr := bx(ov, false, 12); var ql := lab(qr, q[0]); ql.size_flags_horizontal = FILL; ql.size_flags_vertical = MID; var ob := OptionButton.new(); for i in q[1]: ob.add_item(i)
		ob.selected = q[2]; add(ob, qr, String(q[0]).to_pascal_case())
	for q in [["Items", true], ["Random events", true], ["Bots fill empty seats", true], ["Spectators can vote", false]]:
		var cb := CheckButton.new(); cb.text = q[0]; cb.button_pressed = q[1]; add(cb, ov, String(q[0]).to_pascal_case())
	var f := bx(c, false, 20, "Footer", 1); btn(f, "Swap sides", "PaperButton", "swap"); btn(f, "Pick a character", "PaperButton", "hat"); btn(f, "I’m ready", "PrimaryButton", "ready", "ReadyButton"); save("lobby")

func character_select() -> void:
	start("CharacterSelect", "canyon_run"); var c := bx(margin(base), true, 16, "Page"); header(c, "Pick your character")
	for T in [["cowboy", COW], ["indian", IND]]:
		var r := bx(c, false, 8, T[0].capitalize() + "Row"); r.size_flags_vertical = FILL
		for i in 4:
			var id: String = T[1][i]; var p := pan(r, "CowboyPanel" if T[0] == "cowboy" else "IndianPanel", id.capitalize()); p.size_flags_horizontal = FILL; var h := bx(p, false, 12); pic(h, "portraits/%s_full" % id, 168, 290)
			var v := bx(h, true, 6, "", 1); v.size_flags_horizontal = FILL; var nl := lab(v, id.capitalize(), "LightHeadingLabel"); nl.add_theme_font_size_override("font_size", 28); pic(v, "icons/skill_" + SKILL[id][1], 92, 92).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; lab(v, SKILL[id][0], "LightLabel")
			if (T[0] == "cowboy" and i < 2) or (T[0] == "indian" and i == 0): var tk := lab(v, "Taken by " + ["Dana", "Milo"][i] if T[0] == "cowboy" else "Taken by Noor", "LightLabel"); tk.add_theme_font_size_override("font_size", 22)
	var f := bx(c, false, 40, "Prompts", 1); prompt(f, "pad_stick_l", "Choose", true); prompt(f, "pad_a", "Confirm", true); prompt(f, "pad_b", "Back", true); save("character_select")

const MODES := {"train_raid": ["Train Raid", "Attack and defend"], "canyon_run": ["Canyon Run", "Attack and defend"], "stampede": ["Stampede", "Race"], "gold_rush": ["Gold Rush", "Collect"], "horse_thieves": ["Horse Thieves", "Capture"], "high_noon": ["High Noon", "Duel"], "tall_tales": ["Tall Tales", "Creative"], "showdown": ["Showdown", "Brawl"]}
func mode_vote() -> void:
	start("ModePick", "stampede"); var c := bx(margin(base), true, 24, "Page", 1); var rb := pan(c, "RibbonPanel", "Banner"); rb.size_flags_horizontal = MID; lab(rb, "The Indians are behind, so they pick round 4", "LightHeadingLabel", 1).add_theme_font_size_override("font_size", 36)
	var r := bx(c, false, 32, "Cards", 1)
	for i in 3:
		var id: String = ["horse_thieves", "gold_rush", "train_raid"][i]; var p := pan(r, "PaperPanel", MODES[id][0].to_pascal_case()); var v := bx(p, true, 12); pic(v, "mode_cards/" + id, 460, 259); var h := bx(v, false, 14); pic(h, "icons/mode_" + id, 110, 110); var t := bx(h, true, 0, "", 1); lab(t, MODES[id][0], "HeadingLabel").add_theme_font_size_override("font_size", 38); lab(t, MODES[id][1])
		var b := btn(v, "Pick this", "IndianButton" if i == 1 else "PaperButton", "", "PickButton"); b.size_flags_horizontal = FILL
	save("mode_pick")

func rules_card() -> void:
	start("RulesCard", "train_raid"); var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); add(cc, base, "Center"); var p := pan(cc, "PaperPanel", "Card"); var h := bx(p, false, 40); pic(h, "mode_cards/train_raid", 760, 428)
	var v := bx(h, true, 18); v.custom_minimum_size.x = 640; var t := bx(v, false, 16); pic(t, "icons/mode_train_raid", 120, 120); lab(t, "Train Raid", "TitleLabel").size_flags_vertical = MID
	for q in [["marker_indian", "Board the train and uncouple the wagons."], ["marker_cowboy", "Keep the train whole until the station."]]: var r := bx(v, false, 14); pic(r, "hud/" + q[0], 60, 60); var l := lab(r, q[1]); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = FILL; l.size_flags_vertical = MID
	add(HSeparator.new(), v); prompt(v, "pad_a", "Grab, mount, pull a pin"); prompt(v, "pad_x", "Lasso or bow"); prompt(v, "pad_y", "Your skill")
	var b := bx(v, false, 14); lab(b, "Starts in").size_flags_vertical = MID; var pb := ProgressBar.new(); pb.value = 70; pb.show_percentage = false; pb.custom_minimum_size = Vector2(0, 56); pb.size_flags_horizontal = FILL; add(pb, b, "Countdown"); save("rules_card")

func hud() -> void:
	start("Hud", "showdown", false); var m := margin(base, 24); var c := bx(m, true, 0, "Layout"); var top := bx(c, false, 20, "Top")
	var sc := func(side: String, name_: String, n: int, pool: int): 
		var p := pan(top, "CowboyPanel" if side == "cowboy" else "IndianPanel", name_); p.size_flags_vertical = 0; var h := bx(p, false, 14); pic(h, "hud/marker_" + side, 60, 60); var v := bx(h, true, 0); lab(v, name_, "LightHeadingLabel").add_theme_font_size_override("font_size", 32); var s := bx(v, false, 8); pic(s, "hud/star_full", 40, 40); lab(s, str(n), "LightLabel"); lab(s, "   Respawns " + str(pool), "LightLabel")
	sc.call("cowboy", "Cowboys", 9, 6); var sp := Control.new(); sp.size_flags_horizontal = FILL; add(sp, top, "Gap"); var tm := pic(top, "hud/timer", 160, 160, "Timer"); var tl := lab(tm, "48", "NumberLabel", 1, "Seconds"); tl.set_anchors_preset(Control.PRESET_FULL_RECT); tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; tl.offset_bottom = -8; var sp2 := Control.new(); sp2.size_flags_horizontal = FILL; add(sp2, top, "Gap"); sc.call("indian", "Indians", 9, 5)
	var ev := pan(c, "RibbonPanel", "EventBanner"); ev.size_flags_horizontal = MID; var er := bx(ev, false, 14); pic(er, "icons/event_tumbleweeds", 60, 60); lab(er, "Tumbleweed wave!", "LightHeadingLabel").add_theme_font_size_override("font_size", 34)
	var g := Control.new(); g.size_flags_vertical = FILL; add(g, c, "PlayArea"); var bot := bx(c, false, 10, "Players", 1)
	for T in [["cowboy", COW], ["indian", IND]]:
		for i in 4:
			var id: String = T[1][i]; var ko: bool = id == "prospector"; var f := pic(bot, "hud/seat_" + T[0], 148, 148, id.capitalize()); var h := pic(f, "portraits/%s_%s" % [id, "dizzy" if ko else "neutral"], 124, 124, "Portrait"); h.position = Vector2(12, 4); h.size = Vector2(124, 124)
			var cd := TextureProgressBar.new(); cd.texture_under = tex("hud/cooldown_back"); cd.texture_progress = tex("hud/cooldown_ring"); cd.fill_mode = TextureProgressBar.FILL_CLOCKWISE; cd.value = [100, 60, 0, 100, 35, 100, 80, 100][i + (4 if T[0] == "indian" else 0)]; cd.scale = Vector2(0.56, 0.56); cd.position = Vector2(86, 82); add(cd, f, "SkillCooldown"); var sk := pic(cd, "icons/skill_" + SKILL[id][1], 84, 84, "Skill"); sk.position = Vector2(22, 18); sk.size = Vector2(84, 84)
			if ko: var k := pic(f, "hud/knockout_badge", 72, 72, "KnockedOut"); k.position = Vector2(-8, -14); k.size = Vector2(72, 72)
			if id in ["wrangler", "archer"]: var it := pic(f, "icons/item_" + ("custard_pie" if id == "wrangler" else "horseshoe"), 66, 66, "Item"); it.position = Vector2(-6, 80); it.size = Vector2(66, 66)
		if T[0] == "cowboy": var gp := Control.new(); gp.custom_minimum_size.x = 60; add(gp, bot, "Gap")
	save("hud")

func round_result() -> void:
	start("RoundResult", "gold_rush"); var c := bx(margin(base), true, 24, "Page", 1); var rb := pan(c, "RibbonPanel", "Banner"); rb.size_flags_horizontal = MID; lab(rb, "Indians win Gold Rush", "LightTitleLabel", 1).add_theme_font_size_override("font_size", 60)
	var r := bx(c, false, 36, "Teams", 1)
	for T in [["cowboy", "Cowboys", "CowboyPanel", 6, COW, "dizzy", "No stars this round"], ["indian", "Indians", "IndianPanel", 9, IND, "cheer", "3 stars earned"]]:
		var p := pan(r, T[2], T[1]); var v := bx(p, true, 18); lab(v, T[1], "LightHeadingLabel", 1); var h := bx(v, false, 0, "", 1); for id in T[4]: pic(h, "portraits/%s_%s" % [id, T[5]], 170, 200)
		stars(v, T[3], 12, 56); lab(v, T[6], "LightLabel", 1)
	var n := btn(c, "Next round", "PrimaryButton", "play"); n.size_flags_horizontal = MID; save("round_result")

func awards() -> void:
	start("Awards", "high_noon"); var c := bx(margin(base, 24), true, 0, "Page", 1); var hd := lab(c, "Cowboys win the match", "LightTitleLabel", 1); hd.size_flags_horizontal = MID
	var g := GridContainer.new(); g.columns = 4; g.size_flags_horizontal = MID; g.add_theme_constant_override("h_separation", 28); g.add_theme_constant_override("v_separation", 8); add(g, c, "Posters")
	var W := ["Longest lasso throw", "Most wagons saved", "Biggest blast", "Slipperiest slick", "Most horses stolen", "Straightest shot", "Best disappearing act", "Loudest herd"]; var N := ["Dana", "Milo", "Ash", "Bot", "Noor", "Sam", "Kit", "Bot"]
	for i in 8:
		var id: String = (COW + IND)[i]; var p := pic(g, "panels/wanted_poster", 284, 378, id.capitalize() + "Poster"); var h := pic(p, "portraits/%s_cheer" % id, 170, 170, "Portrait"); h.position = Vector2(57, 84); h.size = Vector2(170, 170)
		var n := lab(p, N[i], "HeadingLabel", 1, "Player"); n.add_theme_font_size_override("font_size", 28); n.position = Vector2(27, 260); n.size = Vector2(230, 34); var a := lab(p, W[i], "SmallLabel", 1, "Award"); a.add_theme_font_size_override("font_size", 21); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; a.position = Vector2(32, 293); a.size = Vector2(220, 54)
	var f := bx(c, false, 24, "Footer", 1); btn(f, "Rematch, swap sides", "PrimaryButton", "swap"); btn(f, "Back to lobby", "PaperButton", "back"); save("awards")

func settings() -> void:
	start("Settings", "horse_thieves"); var c := bx(margin(base), true, 14, "Page"); header(c, "Settings"); var t := TabContainer.new(); t.size_flags_vertical = FILL; add(t, c, "Tabs")
	var s := bx(t, false, 70, "Sound and picture"); var v := bx(s, true, 14, "Sound"); v.size_flags_horizontal = FILL
	for q in [["Music", "music", 70], ["Effects", "sound", 85], ["Shouts", "chat", 60]]: var r := bx(v, false, 18); var g := pic(r, "glyphs/" + q[1], 44, 44); g.modulate = Color("5e3b1e"); var l := lab(r, q[0]); l.custom_minimum_size.x = 170; l.size_flags_vertical = MID; var sl := HSlider.new(); sl.value = q[2]; sl.size_flags_horizontal = FILL; sl.size_flags_vertical = MID; add(sl, r, q[0] + "Volume")
	add(HSeparator.new(), v)
	for q in [["Full screen", true], ["Ink lines", true], ["Paper grain", true], ["Camera shake", false]]: var cb := CheckButton.new(); cb.text = q[0]; cb.button_pressed = q[1]; add(cb, v, String(q[0]).to_pascal_case())
	var a := bx(s, true, 14, "Accessibility"); a.size_flags_horizontal = FILL; lab(a, "For this player", "HeadingLabel")
	for q in ["Toggle instead of hold", "One-handed layout", "Large team markers"]: var cb := CheckBox.new(); cb.text = q; cb.button_pressed = q == "Large team markers"; add(cb, a, String(q).to_pascal_case())
	var hr := bx(a, false, 18); lab(hr, "Knock-out time").size_flags_vertical = MID; var hs := HSlider.new(); hs.min_value = 1; hs.max_value = 6; hs.value = 3; hs.size_flags_horizontal = FILL; hs.size_flags_vertical = MID; add(hs, hr, "KnockOutTime"); lab(hr, "3 seconds").size_flags_vertical = MID
	for q in [["pad_a", "key_j", "Action"], ["pad_x", "key_k", "Lasso or bow"], ["pad_y", "key_l", "Skill"]]: var r := bx(a, false, 14); pic(r, "input/" + q[0], 60, 60); pic(r, "input/" + q[1], 60, 60); var l := lab(r, q[2]); l.size_flags_horizontal = FILL; l.size_flags_vertical = MID; var b := btn(r, "Change", "PaperButton"); b.add_theme_font_size_override("font_size", 24)
	save("settings")

func pause() -> void:
	start("Pause", "canyon_run"); var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); add(cc, base, "Center"); var p := pan(cc, "WoodPanel", "Board"); var v := bx(p, true, 12); lab(v, "Paused", "LightTitleLabel", 1)
	for b in [["Carry on", "PrimaryButton", "play"], ["Rules", "PaperButton", "rules"], ["Settings", "PaperButton", "settings"], ["Leave match", "DangerButton", "quit"]]: var x := btn(v, b[0], b[1], b[2]); x.custom_minimum_size.x = 480; x.alignment = HORIZONTAL_ALIGNMENT_LEFT
	save("pause")

func tall_tales() -> void:
	start("TallTales", "tall_tales"); var c := bx(margin(base), true, 22, "Page", 1); var rb := pan(c, "RibbonPanel", "Banner"); rb.size_flags_horizontal = MID; lab(rb, "Vote for the best tale", "LightHeadingLabel", 1)
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = MID; g.add_theme_constant_override("h_separation", 24); g.add_theme_constant_override("v_separation", 12); add(g, c, "Tales")
	for s in ["The bison asked for directions, and got them.", "I lassoed the moon. It lassoed me back.", "Nobody saw the pie. The pie saw everybody.", "My horse still won’t talk about the bridge."]: var p := pan(g, "PaperPanel", "Tale"); p.custom_minimum_size.x = 760; var r := bx(p, false, 16); var l := lab(r, s); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = FILL; l.size_flags_vertical = MID; btn(r, "", "IconPrimaryButton", "vote", "VoteButton")
	var w := bx(c, false, 14, "Write", 1); var e := LineEdit.new(); e.placeholder_text = "Write your one-line legend"; e.custom_minimum_size.x = 900; add(e, w, "Legend"); btn(w, "Tell it", "PrimaryButton", "chat"); save("tall_tales")

func wardrobe() -> void:
	start("Wardrobe", "horse_thieves"); var c := bx(margin(base), true, 16, "Page"); header(c, "Wardrobe"); var r := bx(c, false, 28, "Body"); r.size_flags_vertical = FILL; var p := pan(r, "CowboyPanel", "Preview"); var v := bx(p, true, 10, "", 1); pic(v, "portraits/wrangler_full", 380, 540); lab(v, "The Wrangler", "LightHeadingLabel", 1)
	var t := TabContainer.new(); t.size_flags_horizontal = FILL; add(t, r, "Tabs")
	for q in [["Hats", ["tengallon", "bowler", "tophat", "sombrero", "chef", "boot", "felt", "furcap", "sunhat"], "hat_"], ["Bandanas", ["red", "teal", "ochre", "night"], "bandana_"], ["Saddles and blankets", ["saddle_parade", "saddle_racing", "blanket_star", "blanket_stripe"], ""]]:
		var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14); add(g, t, q[0])
		for i in q[1].size():
			var b := btn(g, "", "PaperButton", "", String(q[2] + q[1][i]).to_pascal_case()); b.custom_minimum_size = Vector2(210, 200); b.icon = tex("unlocks/" + q[2] + q[1][i]); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.expand_icon = true; b.add_theme_constant_override("icon_max_width", 150); b.disabled = i > 5
			for n in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_color_override("icon_%s_color" % n, Color.WHITE)
			b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.45))
	save("wardrobe")

func statistics() -> void:
	start("Statistics", "stampede"); var c := bx(margin(base), true, 16, "Page"); header(c, "Statistics"); var r := bx(c, false, 28, "Body"); r.size_flags_vertical = FILL
	var p := pan(r, "PaperPanel", "Totals"); p.size_flags_horizontal = FILL; var v := bx(p, true, 18, "", 1)
	for q in [["42", "matches played"], ["24", "matches won"], ["Gold Rush", "favourite mode"]]: lab(v, q[0], "TitleLabel"); lab(v, q[1])
	var w := pan(r, "PaperPanel", "WinRate"); w.size_flags_horizontal = FILL; var x := bx(w, true, 22, "", 1); lab(x, "Win rate by side", "HeadingLabel")
	for q in [["cowboy", "Cowboys", 55, "CowboyBar"], ["indian", "Indians", 60, "IndianBar"]]: var h := bx(x, false, 14); pic(h, "hud/marker_" + q[0], 60, 60); var l := lab(h, q[1]); l.size_flags_horizontal = FILL; l.size_flags_vertical = MID; lab(h, str(q[2]) + "%", "HeadingLabel"); var b := ProgressBar.new(); b.theme_type_variation = q[3]; b.value = q[2]; b.show_percentage = false; b.custom_minimum_size.y = 56; add(b, x, q[1] + "Bar")
	save("statistics")

func _init() -> void:
	for f in [main_menu, lobby, character_select, mode_vote, rules_card, hud, round_result, awards, settings, pause, tall_tales, wardrobe, statistics]: f.call()
	quit()
