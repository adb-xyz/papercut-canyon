extends Control
# The studio boot screen, timed to loading/jingle.mp3. It loads next_scene in the background while it plays.
# PRESS START, Enter, or A or Start on a pad goes to next_scene. Pressing earlier skips the sequence.

@export_file("*.tscn") var next_scene := "res://tools/preview.tscn"

## Show START GAME first. Always on in a browser, where sound needs a click.
@export var wait_for_click := false

const T := {"stop": 5.79, "bonk": 6.94, "name": 7.73, "whisper": 10.81, "sting": 12.39}
const HOT := Color("ff5d47")
const COOL := Color("5fd4c4")
const INK := Color("f4e9d8")
const DIM := Color("8a7cab")
const TIPS := ["Asking nicely for a physics engine...", "Context full. Forgot the whole game. Starting over.", "Pasting the error back into chat...", "Claude refactored the loading bar. It was fine before.", "Typing 'no, make it FUN' in capitals..."]

var clock := 0.0
var phase := ""
var held := false
var leaving := false
var waiting := false
var last_heard := 0.0

func _ready() -> void:
	ResourceLoader.load_threaded_request(next_scene)
	%Press.pressed.connect(go)
	if wait_for_click or OS.has_feature("web"):
		# browsers only allow sound after a click, so ask for one first
		waiting = true
		enter("wait")
	else: begin()

func begin() -> void:
	waiting = false; clock = 0.0; last_heard = 0.0
	%Press.text = "PRESS START"
	%Jingle.play()
	apply(0.0)

func _process(delta: float) -> void:
	if held: return
	if not waiting:
		# follow the music while it is heard, so picture and sound stay together; without sound the clock runs by itself
		clock += delta
		if %Jingle.playing:
			var heard: float = %Jingle.get_playback_position()
			if heard > last_heard and absf(heard - clock) > 0.08: clock = heard
			last_heard = heard
		apply(clock)
	%CreditLine.position.x -= 90.0 * delta
	if %CreditLine.position.x < -%CreditLine.size.x: %CreditLine.position.x = size.x
	if leaving and ResourceLoader.load_threaded_get_status(next_scene) == ResourceLoader.THREAD_LOAD_LOADED:
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(next_scene))

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START): go()

func go() -> void:
	if waiting: begin()
	else: leaving = true

# Freeze the sequence at one moment, for pictures and tests.
func show_at(t: float) -> void:
	held = true; waiting = false; %Press.text = "PRESS START"
	%Jingle.stop()
	%CreditLine.position.x = 40
	for k in ["bonk", "name", "whisper", "sting"]:
		if t > T[k]: apply(T[k] + 0.001)
	apply(t)
	%Stage.position = Vector2.ZERO; %Logo.scale = Vector2.ONE; %Tag.modulate.a = 1.0 if t > T.whisper else 0.0; %Press.modulate.a = 1.0

func enter(p: String) -> void:
	if p == phase: return
	phase = p
	var loading: bool = p in ["load", "err"]
	%Loader.visible = loading; %Logo.visible = not loading; %Tag.visible = not loading
	%Press.visible = p in ["wait", "sting"]; %Reset.visible = %Press.visible
	match p:
		"wait":
			%Tag.visible = false; %Press.text = "START GAME"; %Reset.text = "Sound on. The theme plays while it loads."
			%Press.grab_focus()
		"load":
			%Tag.modulate.a = 0.0
			%Head.text = "LAODING GAME"; paint(COOL, INK, DIM)
		"err":
			%Percent.text = "88%"; %Fill.size.x = %Track.size.x * 0.88
			%Head.text = "WEEKLY LIMIT REACHED"; %Tip.text = "Game is 87% loaded. That is also how finished it is."
			paint(HOT, HOT, INK)
			var s := create_tween()
			for o in [Vector2(-9, 3), Vector2(8, -5), Vector2(-6, -3), Vector2(5, 5), Vector2.ZERO]: s.tween_property(%Stage, "position", o, 0.07)
		"name":
			%Logo.pivot_offset = %Logo.size / 2; %Logo.scale = Vector2(2.4, 2.4)
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(%Logo, "scale", Vector2.ONE, 0.45)
		"whisper": create_tween().tween_property(%Tag, "modulate:a", 1.0, 0.8)
		"sting": %Press.grab_focus()

func paint(main: Color, edge: Color, tip: Color) -> void:
	%Head.add_theme_color_override("font_color", main); %Fill.modulate = main; %Edge.border_color = edge
	%Percent.add_theme_color_override("font_color", HOT if main == HOT else INK); %Tip.add_theme_color_override("font_color", tip)

func apply(t: float) -> void:
	if t < T.bonk:
		enter("load")
		var p := 87.0 + (t - T.stop) / (T.bonk - T.stop)
		if t < 1.6: p = 34.0 * t / 1.6
		elif t < 3.4: p = 12.0 + 49.0 * (t - 1.6) / 1.8
		elif t < T.stop: p = 40.0 + 47.0 * (t - 3.4) / (T.stop - 3.4)
		%Fill.size.x = %Track.size.x * minf(floorf(p / 3.0) * 3.0, 88.0) / 100.0
		%Percent.text = "%d%%" % mini(int(p), 88)
		%Tip.text = TIPS[0] if t < 1.6 else TIPS[1] if t < 2.3 else TIPS[2] if t < 3.4 else TIPS[3] if t < 4.2 else TIPS[4] if t < T.stop else "..."
	elif t < T.name: enter("err")
	elif t < T.whisper: enter("name")
	elif t < T.sting: enter("whisper")
	else:
		enter("sting")
		%Press.modulate.a = 1.0 if fmod(t, 1.0) < 0.5 or %Press.is_hovered() else 0.35
		%Reset.text = "Resets in " + until_monday()

func until_monday() -> String:
	var n := Time.get_datetime_dict_from_system()
	var now: int = n.hour * 3600 + n.minute * 60 + n.second
	var days: int = (8 - n.weekday) % 7
	if days == 0 and now >= 9 * 3600: days = 7
	var s: int = days * 86400 + 9 * 3600 - now
	return "%dd %02dh %02dm %02ds" % [s / 86400, s % 86400 / 3600, s % 3600 / 60, s % 60]
