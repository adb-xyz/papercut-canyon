class_name Ui
# Small helpers for building menus at run time in the paper theme.
const FILL := Control.SIZE_EXPAND_FILL
const MID := Control.SIZE_SHRINK_CENTER
static func screen(id: String) -> Control:
	var s: Control = load("res://screens/%s.tscn" % id).instantiate(); s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return s
static func clear(n: Node) -> void:
	for c in n.get_children(): n.remove_child(c); c.queue_free()
static func box(p: Node, vertical: bool, sep := 12, al := 0) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.alignment = al; p.add_child(b); return b
static func label(p: Node, t: String, v := "", size := 0, al := 0) -> Label:
	var l := Label.new(); l.text = t; l.horizontal_alignment = al
	if v != "": l.theme_type_variation = v
	if size: l.add_theme_font_size_override("font_size", size)
	p.add_child(l); return l
static func pic(p: Node, path: String, w: float, h := 0.0) -> TextureRect:
	var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(w, h if h else w); t.size_flags_horizontal = MID; t.size_flags_vertical = MID
	if path != "": t.texture = Data.tex(path)
	p.add_child(t); return t
static func button(p: Node, t: String, v := "PaperButton", glyph := "") -> Button:
	var b := Button.new(); b.text = t; b.theme_type_variation = v
	if glyph != "": b.icon = Data.tex("glyphs/" + glyph)
	p.add_child(b); return b
static func panel(p: Node, v: String) -> PanelContainer:
	var c := PanelContainer.new(); c.theme_type_variation = v; p.add_child(c); return c
static func option(p: Node, t: String, items: Array, at: int, f: Callable) -> OptionButton:
	var r := box(p, false, 12); var l := label(r, t); l.size_flags_horizontal = FILL; l.size_flags_vertical = MID; var o := OptionButton.new()
	for i in items: o.add_item(i)
	o.selected = at; r.add_child(o); o.item_selected.connect(f); return o
static func toggle(p: Node, t: String, on: bool, f: Callable) -> CheckButton:
	var c := CheckButton.new(); c.text = t; c.button_pressed = on; p.add_child(c); c.toggled.connect(f); return c
static func find(s: Node, n: String) -> Node: return s.find_child(n, true, false)
static func focus(b: Control) -> void: if b: (func() -> void: if is_instance_valid(b) and b.is_inside_tree(): b.grab_focus()).call_deferred()
