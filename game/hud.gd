class_name Hud
extends Control
# Scores, clock, players and messages on top of a round.
var w: World
var clock: Label
var team_text := []
var chips := {}
var banner: Control
var big: Label
var shown := -1
func setup(world: World) -> Hud:
	w = world; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = load("res://themes/papercut_theme.tres")
	var s := Ui.screen("hud"); add_child(s); Ui.find(s, "Backdrop").free(); s.mouse_filter = MOUSE_FILTER_IGNORE
	clock = Ui.find(s, "Seconds"); banner = Ui.find(s, "EventBanner"); banner.modulate.a = 0.0
	for t in 2:
		var row: Node = Ui.find(s, Data.TEAM[t]).get_node("Row/Column/Row"); row.get_node("Text").text = str(Game.stars[t]); team_text.append(row.get_node("Text2"))
	var bottom: Node = Ui.find(s, "Players"); Ui.clear(bottom)
	for t in 2:
		for a in w.actors: if a.seat.team == t: chips[a] = chip(bottom, a)
		if t == 0: var g := Control.new(); g.custom_minimum_size.x = 60; bottom.add_child(g)
	big = Ui.label(self, "", "LightTitleLabel", 150, 1); big.set_anchors_and_offsets_preset(PRESET_FULL_RECT); big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; big.add_theme_constant_override("outline_size", 40); big.add_theme_color_override("font_outline_color", Color("2b1d14")); big.mouse_filter = MOUSE_FILTER_IGNORE
	w.event_started.connect(func(k: String) -> void: announce(Data.EVENTS[k], "icons/event_" + k)); return self

func put(p: Node, path: String, at: Vector2, size_: float) -> TextureRect:
	var r := Ui.pic(p, path, size_); r.position = at; r.size = Vector2(size_, size_); return r
func chip(p: Node, a: Actor) -> Dictionary:
	var f := Ui.pic(p, "hud/seat_" + Data.TEAM_ID[a.seat.team], 132); var d := {"face": put(f, "portraits/%s_neutral" % a.ch, Vector2(12, 4), 108), "at": "neutral"}
	var cd := TextureProgressBar.new(); cd.texture_under = Data.tex("hud/cooldown_back"); cd.texture_progress = Data.tex("hud/cooldown_ring"); cd.fill_mode = TextureProgressBar.FILL_CLOCKWISE; cd.step = 0.01; cd.scale = Vector2(0.52, 0.52); cd.position = Vector2(76, 72); f.add_child(cd); d.cd = cd; put(cd, "icons/skill_" + a.info.skill, Vector2(22, 18), 84)
	d.ko = put(f, "hud/knockout_badge", Vector2(-10, -14), 66); d.item = put(f, "", Vector2(-10, 70), 62)
	if a.seat.human(): var l := Ui.label(f, a.seat.title.replace("Player ", "P"), "LightLabel", 26); l.position = Vector2(92, -12); l.add_theme_constant_override("outline_size", 12); l.add_theme_color_override("font_outline_color", Color("2b1d14"))
	return d

func _process(_dt: float) -> void:
	var left := maxi(0, ceili(w.secs - w.t)); clock.text = str(left)
	if left != shown:
		shown = left
		if left <= 5 and left > 0 and w.running and not w.over: Sfx.play("tick"); clock.modulate = Color("d9422e")
	for t in 2: team_text[t].text = "   " + w.mode.score(t)
	for a in chips:
		var d: Dictionary = chips[a]; var face := "dizzy" if a.ko > 0.0 else ("cheer" if a.pose == "cheer" else "neutral")
		if face != d.at: d.at = face; d.face.texture = Data.tex("portraits/%s_%s" % [a.ch, face])
		d.ko.visible = a.ko > 0.0; d.cd.value = 100.0 * (1.0 - a.skill_cd / a.info.cd); d.cd.modulate.a = 1.0 if a.skill_cd <= 0.0 else 0.55
		var it: String = a.item; if it != d.get("it", "-"): d.it = it; d.item.texture = Data.tex("icons/item_" + it) if it != "" else null

func announce(t: String, icon := "") -> void:
	var r: Node = banner.get_child(0); r.get_child(1).text = t; r.get_child(0).visible = icon != ""
	if icon != "": r.get_child(0).texture = Data.tex(icon)
	var tw := create_tween(); tw.tween_property(banner, "modulate:a", 1.0, 0.2); tw.tween_interval(2.6); tw.tween_property(banner, "modulate:a", 0.0, 0.4)
func shout(t: String, secs := 0.8) -> void:
	big.text = t; big.pivot_offset = big.size / 2; big.scale = Vector2.ONE * 1.5; big.modulate.a = 1.0; var tw := create_tween(); tw.tween_property(big, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK); tw.tween_interval(secs - 0.3); tw.tween_property(big, "modulate:a", 0.0, 0.15)
