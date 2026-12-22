extends Node
# Reads keyboards and gamepads. Autoload "Pads". Keys are physical, so WASD sits in the same place on AZERTY.
const ACTS := ["act", "tool", "skill"]
const KB1 := {"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D], "act": [KEY_J], "tool": [KEY_K], "skill": [KEY_L], "abil": [KEY_Q, KEY_E], "e": [KEY_1, KEY_2, KEY_3, KEY_4]}
const KB2 := {"up": [KEY_UP], "down": [KEY_DOWN], "left": [KEY_LEFT], "right": [KEY_RIGHT], "act": [KEY_KP_1, KEY_COMMA], "tool": [KEY_KP_2, KEY_PERIOD], "skill": [KEY_KP_3, KEY_SLASH], "abil": [KEY_KP_0, KEY_SHIFT], "e": [KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_8]}
const PAD := {"act": [JOY_BUTTON_A], "tool": [JOY_BUTTON_X], "skill": [JOY_BUTTON_Y], "e": [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]}
# One hand: everything beside the stick or the movement keys.
const ONE_KB1 := {"act": [KEY_SPACE], "tool": [KEY_F], "skill": [KEY_R]}
const ONE_KB2 := {"act": [KEY_CTRL], "tool": [KEY_ENTER], "skill": [KEY_BACKSPACE]}
const ONE_PAD := {"act": [JOY_BUTTON_LEFT_SHOULDER], "tool": [-JOY_AXIS_TRIGGER_LEFT - 1], "skill": [JOY_BUTTON_LEFT_STICK]}

signal pressed(dev: String, act: String)
signal pad_changed(dev: String, on: bool)
var last := "kb1" # the device used most recently
var before := {}
var latch := {} # presses since the last physics step, so quick taps are never lost
var toggled := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(func(i: int, on: bool) -> void: pad_changed.emit("pad%d" % i, on))
	# menus also listen to the first player's action key
	var j := InputEventKey.new(); j.physical_keycode = KEY_J; InputMap.action_add_event("ui_accept", j)
	for q in [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]:
		var k := InputEventKey.new(); k.physical_keycode = q[1]; InputMap.action_add_event(q[0], k)

func kind(dev: String) -> String: return "pad" if dev.begins_with("pad") else dev
func map(dev: String) -> Dictionary:
	var k := kind(dev)
	var m: Dictionary = {"kb1": KB1, "kb2": KB2, "pad": PAD}.get(k, KB1).duplicate()
	var o: Dictionary = Game.save.players[k]
	if o.one_hand: m.merge({"kb1": ONE_KB1, "kb2": ONE_KB2, "pad": ONE_PAD}[k], true)
	for a in ACTS:
		if o.keys.has(a): m[a] = [int(o.keys[a])]
	return m

func device_of(e: InputEvent) -> String:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5): return "pad%d" % e.device
	if e is InputEventKey:
		var m := map("kb2")
		for a in m: if e.physical_keycode in m[a]: return "kb2"
		return "kb1"
	return ""

# Which game button an event presses: act, tool, skill, abil, or "" for none.
func act_of(e: InputEvent) -> String:
	var dev := device_of(e)
	if dev == "" or not e.is_pressed() or e.is_echo(): return ""
	var m := map(dev)
	for a in ACTS + ["abil", "up", "down", "left", "right"]:
		if not m.has(a): continue
		for c in m[a]:
			if e is InputEventKey and e.physical_keycode == c: return a
			if e is InputEventJoypadButton and c >= 0 and e.button_index == c: return a
			if e is InputEventJoypadMotion and c < 0 and e.axis == -c - 1: return a
	return ""

func _input(e: InputEvent) -> void:
	var d := device_of(e)
	if d != "" and e.is_pressed(): last = d
	elif e is InputEventMouseButton: last = "kb1"
	var a := act_of(e)
	if a == "" or e is InputEventJoypadMotion: return
	latch[d + a] = true
	pressed.emit(d, a)

func down(dev: String, codes: Array) -> bool:
	for c in codes:
		if dev.begins_with("pad"):
			var i := int(dev.substr(3))
			if c >= 0 and Input.is_joy_button_pressed(i, c): return true
			if c < 0 and Input.get_joy_axis(i, -c - 1) > 0.5: return true
		elif Input.is_physical_key_pressed(c): return true
	return false

func stick(dev: String) -> Vector2:
	if dev.begins_with("pad"):
		var i := int(dev.substr(3)); var v := Vector2(Input.get_joy_axis(i, JOY_AXIS_LEFT_X), Input.get_joy_axis(i, JOY_AXIS_LEFT_Y))
		return Vector2.ZERO if v.length() < 0.22 else v.limit_length()
	var m := map(dev)
	return Vector2(int(down(dev, m.right)) - int(down(dev, m.left)), int(down(dev, m.down)) - int(down(dev, m.up))).normalized()

func read(dev: String) -> Cmd:
	var c := Cmd.new(); var m := map(dev); var s := stick(dev)
	c.move = Vector3(s.x, 0, s.y)
	for a in ACTS:
		var now := down(dev, m[a]); var was: bool = before.get(dev + a, false)
		var hit: bool = (now and not was) or latch.get(dev + a, false)
		before[dev + a] = now; latch.erase(dev + a)
		if hit: c.set(a, true)
		if a == "act": c.act_held = now
	if dev.begins_with("pad"):
		var i := int(dev.substr(3)); c.abil = Input.is_joy_button_pressed(i, JOY_BUTTON_LEFT_SHOULDER) and Input.is_joy_button_pressed(i, JOY_BUTTON_RIGHT_SHOULDER)
	elif dev == "kb1": c.abil = Input.is_physical_key_pressed(KEY_Q) and Input.is_physical_key_pressed(KEY_E)
	else: c.abil = down(dev, m.abil)
	if Game.save.players[kind(dev)].toggle:
		# one press switches a hold on, the next press or moving away switches it off
		if c.act: toggled[dev] = not toggled.get(dev, false)
		if s.length() > 0.4: toggled[dev] = false
		c.act_held = toggled.get(dev, false)
		c.abil = c.abil or (down(dev, m.abil) if not dev.begins_with("pad") else Input.is_joy_button_pressed(int(dev.substr(3)), JOY_BUTTON_RIGHT_SHOULDER))
	for i in 4:
		var now := down(dev, [m.e[i]])
		if now and not before.get(dev + "e%d" % i, false): c.emote = i
		before[dev + "e%d" % i] = now
	return c

func flush() -> void: latch.clear(); toggled.clear()

func code_name(dev: String, c: int) -> String:
	if dev.begins_with("pad"):
		return {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", -JOY_AXIS_TRIGGER_LEFT - 1: "L2", -JOY_AXIS_TRIGGER_RIGHT - 1: "R2", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3"}.get(c, "Button %d" % c)
	var label := DisplayServer.keyboard_get_label_from_physical(c) if not OS.has_feature("web") else c
	return OS.get_keycode_string(label if label else c)
func label(dev: String, a: String) -> String: return code_name(dev, map(dev)[a][0])
func abil_label(dev: String) -> String:
	if dev.begins_with("pad"): return "L1 + R1"
	return "%s + %s" % [code_name(dev, KEY_Q), code_name(dev, KEY_E)] if dev == "kb1" else "Shift or numpad 0"
