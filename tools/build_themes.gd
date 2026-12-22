extends SceneTree
# Rebuilds the three UI themes from the pictures in res://ui. Run: godot --headless --path . -s res://tools/build_themes.gd
const INK := Color("2b1d14")
const CREAM := Color("fbf5e6")
var slices: Dictionary
var title: FontFile = load("res://fonts/AlfaSlabOne-Regular.ttf")
var bold: FontFile = load("res://fonts/ZillaSlab-Bold.ttf")
var semi: FontFile = load("res://fonts/ZillaSlab-SemiBold.ttf")

func box(p: String, pad := [0, 0, 0, 0], grow := 0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://ui/%s.png" % p)
	var m = slices.get(p, [0, 0, 0, 0])
	s.texture_margin_left = m[0]; s.texture_margin_top = m[1]; s.texture_margin_right = m[2]; s.texture_margin_bottom = m[3]
	s.content_margin_left = pad[0]; s.content_margin_top = pad[1]; s.content_margin_right = pad[2]; s.content_margin_bottom = pad[3]
	s.set_expand_margin_all(grow)
	if p.begins_with("panels/") and not p.contains("ribbon"):
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT; s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s

func button(t: Theme, type: String, kind: String, light: bool) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var dy: int = {"normal": 0, "hover": -3, "pressed": 4, "disabled": 0}[st]
		t.set_stylebox(st, type, box("buttons/%s_%s" % [kind, st], [44, 26 + dy, 44, 32 - dy]))
	t.set_stylebox("hover_pressed", type, t.get_stylebox("pressed", type))
	t.set_stylebox("focus", type, box("buttons/focus"))
	var c := CREAM if light else INK
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		t.set_color(n, type, c)
	t.set_color("font_disabled_color", type, Color(INK, 0.6)); t.set_color("icon_disabled_color", type, Color(INK, 0.6))
	t.set_font("font", type, title); t.set_font_size("font_size", type, 34)
	t.set_constant("h_separation", type, 16); t.set_constant("icon_max_width", type, 44)

func label(t: Theme, type: String, f: Font, size: int, c: Color) -> void:
	t.set_type_variation(type, "Label"); t.set_font("font", type, f); t.set_font_size("font_size", type, size); t.set_color("font_color", type, c)

func make(main: String, panel: String, light: bool) -> Theme:
	var t := Theme.new()
	t.default_font = bold; t.default_font_size = 28
	button(t, "Button", main, light)
	for v in [["PrimaryButton", "primary", false], ["PaperButton", "paper", false], ["CowboyButton", "cowboy", true], ["IndianButton", "indian", true], ["DangerButton", "danger", true]]:
		t.set_type_variation(v[0], "Button"); button(t, v[0], v[1], v[2])
	for v in [["IconButton", "paper", false], ["IconPrimaryButton", "primary", false], ["IconCowboyButton", "cowboy", true], ["IconIndianButton", "indian", true]]:
		t.set_type_variation(v[0], "Button"); button(t, v[0], "paper", v[2])
		for st in ["normal", "hover", "pressed"]:
			t.set_stylebox(st, v[0], box("buttons/icon_%s_%s" % [v[1], st], [30, 26 + (4 if st == "pressed" else 0), 30, 34 - (4 if st == "pressed" else 0)]))
		t.set_stylebox("hover_pressed", v[0], t.get_stylebox("pressed", v[0]))
	# text
	t.set_color("font_color", "Label", INK); t.set_font("font", "Label", bold); t.set_font_size("font_size", "Label", 28)
	label(t, "TitleLabel", title, 76, INK); label(t, "HeadingLabel", title, 44, INK); label(t, "SmallLabel", semi, 24, INK)
	label(t, "LightLabel", bold, 28, CREAM); label(t, "LightHeadingLabel", title, 44, CREAM); label(t, "LightTitleLabel", title, 76, CREAM); label(t, "NumberLabel", title, 58, INK)
	for l in ["LightTitleLabel", "LightHeadingLabel"]:
		t.set_color("font_shadow_color", l, Color(INK, 0.55)); t.set_constant("shadow_offset_x", l, 0); t.set_constant("shadow_offset_y", l, 5); t.set_constant("shadow_outline_size", l, 8)
	# panels
	var pads := {"paper": [48, 44, 48, 52], "wood": [48, 44, 48, 52], "cowboy": [48, 44, 48, 52], "indian": [52, 46, 52, 54], "night": [48, 44, 48, 52], "ribbon": [120, 26, 120, 46], "hud_strip": [32, 20, 32, 32]}
	t.set_stylebox("panel", "PanelContainer", box("panels/" + panel, pads[panel])); t.set_stylebox("panel", "Panel", box("panels/" + panel))
	for v in [["PaperPanel", "paper"], ["WoodPanel", "wood"], ["CowboyPanel", "cowboy"], ["IndianPanel", "indian"], ["NightPanel", "night"], ["RibbonPanel", "ribbon"], ["StripPanel", "hud_strip"]]:
		t.set_type_variation(v[0], "PanelContainer"); t.set_stylebox("panel", v[0], box("panels/" + v[1], pads[v[1]]))
	t.set_stylebox("panel", "TooltipPanel", box("panels/night", [36, 32, 36, 40])); t.set_color("font_color", "TooltipLabel", CREAM); t.set_font_size("font_size", "TooltipLabel", 24)
	t.set_stylebox("panel", "PopupMenu", box("panels/paper", [36, 32, 36, 40])); t.set_stylebox("panel", "PopupPanel", box("panels/paper", [36, 32, 36, 40]))
	var hov := StyleBoxFlat.new(); hov.bg_color = Color("e39a2d"); hov.set_corner_radius_all(6)
	t.set_stylebox("hover", "PopupMenu", hov); t.set_color("font_color", "PopupMenu", INK); t.set_color("font_hover_color", "PopupMenu", INK); t.set_font("font", "PopupMenu", bold); t.set_font_size("font_size", "PopupMenu", 28); t.set_constant("v_separation", "PopupMenu", 14)
	# switches
	var none := StyleBoxEmpty.new(); none.set_content_margin_all(6)
	for ty in ["CheckBox", "CheckButton"]:
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: t.set_stylebox(st, ty, none)
		t.set_stylebox("focus", ty, box("buttons/focus", [0, 0, 0, 0], 4)); t.set_font("font", ty, bold); t.set_font_size("font_size", ty, 28); t.set_constant("h_separation", ty, 14); t.set_constant("icon_max_width", ty, 0)
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(n, ty, INK)
	for d in ["", "_disabled"]:
		t.set_icon("checked" + d, "CheckBox", load("res://ui/controls/check_on.png")); t.set_icon("unchecked" + d, "CheckBox", load("res://ui/controls/check_off.png"))
		t.set_icon("radio_checked" + d, "CheckBox", load("res://ui/controls/radio_on.png")); t.set_icon("radio_unchecked" + d, "CheckBox", load("res://ui/controls/radio_off.png"))
		t.set_icon("checked" + d, "CheckButton", load("res://ui/controls/toggle_on.png")); t.set_icon("unchecked" + d, "CheckButton", load("res://ui/controls/toggle_off.png"))
	# slider, bars, fields, lists
	t.set_stylebox("slider", "HSlider", box("controls/slider_track", [0, 20, 0, 20])); t.set_stylebox("grabber_area", "HSlider", box("controls/slider_fill", [0, 20, 0, 20])); t.set_stylebox("grabber_area_highlight", "HSlider", box("controls/slider_fill", [0, 20, 0, 20]))
	t.set_icon("grabber", "HSlider", load("res://ui/controls/slider_grabber.png")); t.set_icon("grabber_highlight", "HSlider", load("res://ui/controls/slider_grabber_hover.png")); t.set_icon("grabber_disabled", "HSlider", load("res://ui/controls/slider_grabber.png"))
	for v in [["ProgressBar", "gold"], ["CowboyBar", "cowboy"], ["IndianBar", "indian"]]:
		if v[0] != "ProgressBar": t.set_type_variation(v[0], "ProgressBar")
		t.set_stylebox("background", v[0], box("controls/bar_back")); t.set_stylebox("fill", v[0], box("controls/bar_" + v[1])); t.set_color("font_color", v[0], CREAM); t.set_font_size("font_size", v[0], 22)
	for ty in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", ty, box("controls/field_normal", [38, 28, 38, 36])); t.set_stylebox("focus", ty, box("controls/field_focus", [38, 28, 38, 36])); t.set_stylebox("read_only", ty, box("controls/field_normal", [38, 28, 38, 36]))
		t.set_color("font_color", ty, INK); t.set_color("caret_color", ty, INK); t.set_color("font_placeholder_color", ty, Color(INK, 0.6)); t.set_color("selection_color", ty, Color("f0b429")); t.set_font("font", ty, bold); t.set_font_size("font_size", ty, 30)
	button(t, "OptionButton", "paper", false); t.set_icon("arrow", "OptionButton", load("res://ui/controls/arrow_down.png")); t.set_constant("arrow_margin", "OptionButton", 34); t.set_font_size("font_size", "OptionButton", 28)
	for ty in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", ty, box("controls/scroll_track", [18, 18, 18, 18])); t.set_stylebox("scroll_focus", ty, box("controls/scroll_track", [18, 18, 18, 18]))
		for g in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(g, ty, box("controls/scroll_grabber", [18, 24, 18, 24]))
	for ty in ["TabBar", "TabContainer"]:
		t.set_stylebox("tab_selected", ty, box("panels/tab_on", [44, 26, 44, 12])); t.set_stylebox("tab_unselected", ty, box("panels/tab_off", [44, 34, 44, 8])); t.set_stylebox("tab_hovered", ty, box("panels/tab_on", [44, 30, 44, 8])); t.set_stylebox("tab_focus", ty, box("buttons/focus"))
		for n in ["font_selected_color", "font_unselected_color", "font_hovered_color"]: t.set_color(n, ty, INK)
		t.set_font("font", ty, title); t.set_font_size("font_size", ty, 28)
	t.set_stylebox("panel", "TabContainer", box("panels/paper", pads["paper"]))
	var sep := StyleBoxLine.new(); sep.color = Color("8a5a2e", 0.5); sep.thickness = 3
	t.set_stylebox("separator", "HSeparator", sep)
	for b in ["HBoxContainer", "VBoxContainer"]: t.set_constant("separation", b, 16)
	return t

func _init() -> void:
	slices = JSON.parse_string(FileAccess.get_file_as_string("res://tools/slices.json"))
	for v in [["papercut", "primary", "paper", false], ["cowboy", "cowboy", "cowboy", true], ["indian", "indian", "indian", true]]:
		var e := ResourceSaver.save(make(v[1], v[2], v[3]), "res://themes/%s_theme.tres" % v[0])
		print(v[0], " ", error_string(e))
	quit()
