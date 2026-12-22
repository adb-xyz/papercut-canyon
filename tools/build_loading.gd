extends SceneTree
# Lays out the studio boot screen. Its timing and jokes are in loading/loading_screen.gd.
var base: Control
var arcade: Font = load("res://fonts/PressStart2P-Regular.ttf")
var term: Font = load("res://fonts/VT323-Regular.ttf")
const MID := Control.SIZE_SHRINK_CENTER
const FULL := Control.PRESET_FULL_RECT

func add(n: Node, p: Node, nm: String, unique := false) -> Node:
	n.name = nm; p.add_child(n); n.owner = base; n.unique_name_in_owner = unique; return n
func lab(p: Node, nm: String, t: String, f: Font, s: int, c: String, unique := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", Color(c)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return add(l, p, nm, unique)
func flat(bg: Color, border: Color, w: int, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(w); s.set_content_margin_all(pad); s.anti_aliasing = false; return s

func _init() -> void:
	base = Control.new(); base.name = "LoadingScreen"; base.set_anchors_preset(FULL); base.set_script(load("res://loading/loading_screen.gd"))
	var g := Gradient.new(); g.set_color(0, Color("2b1f52")); g.set_color(1, Color("17112b"))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.4); gt.fill_to = Vector2(1.0, 0.75); gt.width = 480; gt.height = 270
	var bg := TextureRect.new(); bg.texture = gt; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.set_anchors_preset(FULL); add(bg, base, "Background")
	var st := Control.new(); st.set_anchors_preset(FULL); add(st, base, "Stage", true)
	var a := lab(st, "Presents", "VC GAMES PRESENTS", term, 34, "8a7cab"); a.position = Vector2(32, 24)
	var b := lab(st, "Build", "BUILD 0.0.1-final-FINAL(2)", term, 34, "8a7cab"); b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); b.grow_horizontal = Control.GROW_DIRECTION_BEGIN; b.offset_right = -32; b.offset_top = 24
	var cc := CenterContainer.new(); cc.set_anchors_preset(FULL); add(cc, st, "Center")
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 30); add(v, cc, "Column")
	# studio logo
	var lo := VBoxContainer.new(); lo.add_theme_constant_override("separation", 24); add(lo, v, "Logo", true)
	var h := TextureRect.new(); h.texture = load("res://loading/hourglass.png"); h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; h.custom_minimum_size = Vector2(198, 234); h.size_flags_horizontal = MID; add(h, lo, "Hourglass")
	var stamp := lab(h, "Stamp", "PLACEHOLDER\nlogo_v7_REAL.png", term, 28, "5fd4c4"); stamp.add_theme_stylebox_override("normal", flat(Color(0.09, 0.067, 0.17, 0.8), Color("5fd4c4"), 3, 10)); stamp.add_theme_constant_override("line_spacing", -4); stamp.size = Vector2(212, 72); stamp.position = Vector2(-7, 62); stamp.pivot_offset = Vector2(106, 36); stamp.rotation_degrees = -14
	var m := HBoxContainer.new(); m.alignment = BoxContainer.ALIGNMENT_CENTER; m.add_theme_constant_override("separation", 5); add(m, lo, "Meter")
	for i in 10:
		var c := ColorRect.new(); c.color = Color("ff5d47"); c.custom_minimum_size = Vector2(18, 18); c.size_flags_vertical = MID; add(c, m, "Used%d" % (i + 1))
	lab(m, "UsedText", "  100% USED", term, 34, "ff5d47")
	lab(lo, "Line1", "YOU'VE REACHED YOUR", arcade, 32, "8a7cab")
	var w := lab(lo, "Line2", "WEEKLY LIMIT", arcade, 80, "f4e9d8"); w.add_theme_color_override("font_shadow_color", Color("ff5d47")); w.add_theme_constant_override("shadow_offset_x", 8); w.add_theme_constant_override("shadow_offset_y", 8)
	var wide := FontVariation.new(); wide.base_font = arcade; wide.spacing_glyph = 28
	lab(lo, "Line3", "STUDIOS", wide, 40, "5fd4c4")
	# loader
	var ld := VBoxContainer.new(); ld.custom_minimum_size.x = 960; ld.add_theme_constant_override("separation", 28); add(ld, v, "Loader", true)
	lab(ld, "Head", "LAODING GAME", arcade, 32, "5fd4c4", true)
	var ed := ReferenceRect.new(); ed.editor_only = false; ed.border_width = 6; ed.border_color = Color("f4e9d8"); ed.custom_minimum_size = Vector2(840, 60); ed.size_flags_horizontal = MID; add(ed, ld, "Edge", true)
	var tr := ColorRect.new(); tr.color = Color("231a40"); tr.set_anchors_preset(FULL); tr.offset_left = 6; tr.offset_top = 6; tr.offset_right = -6; tr.offset_bottom = -6; tr.show_behind_parent = true; add(tr, ed, "Panel")
	var tk := Control.new(); tk.set_anchors_preset(FULL); tk.offset_left = 12; tk.offset_top = 12; tk.offset_right = -12; tk.offset_bottom = -12; add(tk, ed, "Track", true)
	var fi := TextureRect.new(); fi.texture = load("res://loading/stripe.png"); fi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; fi.stretch_mode = TextureRect.STRETCH_TILE; fi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; fi.size = Vector2(0, 36); add(fi, tk, "Fill", true)
	lab(ld, "Percent", "0%", arcade, 28, "f4e9d8", true); lab(ld, "Tip", "...", term, 42, "8a7cab", true)
	lab(v, "Tag", "It resets Monday.", term, 42, "8a7cab", true)
	var p := Button.new(); p.text = "PRESS START"; p.size_flags_horizontal = MID; p.add_theme_font_override("font", arcade); p.add_theme_font_size_override("font_size", 28)
	for s in ["normal", "hover", "pressed", "hover_pressed"]: p.add_theme_stylebox_override(s, flat(Color.TRANSPARENT if s == "normal" else Color("231a40"), Color("f4e9d8"), 6, 26))
	var fo := flat(Color.TRANSPARENT, Color("5fd4c4"), 5); fo.draw_center = false; fo.set_expand_margin_all(10); p.add_theme_stylebox_override("focus", fo)
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: p.add_theme_color_override(s, Color("f4e9d8"))
	add(p, v, "Press", true); lab(v, "Reset", "", term, 40, "ff5d47", true)
	var cl := lab(st, "CreditLine", "CREDITS   Programming: Claude  ·  Art: Claude  ·  Music: Claude  ·  Writing: Claude  ·  QA: nobody  ·  Typing \"continue\": Guy  ·  Creative vision: Guy (disputed)  ·  Gameplay: TODO", term, 34, "8a7cab", true)
	cl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); cl.offset_left = 1920; cl.offset_top = -58; cl.offset_bottom = -20; cl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sl := TextureRect.new(); sl.texture = load("res://loading/scanlines.png"); sl.stretch_mode = TextureRect.STRETCH_TILE; sl.set_anchors_preset(FULL); sl.mouse_filter = Control.MOUSE_FILTER_IGNORE; add(sl, base, "Scanlines")
	var au := AudioStreamPlayer.new(); au.stream = load("res://loading/jingle.mp3"); add(au, base, "Jingle", true)
	var ps := PackedScene.new(); ps.pack(base); print("loading_screen ", error_string(ResourceSaver.save(ps, "res://loading/loading_screen.tscn")))
	quit()
