extends Node
# Every sound is drawn in code, so there are no sound files to license. Autoload "Sfx".
const RATE := 22050
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var at := 0
var tune := ""
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in ["Music", "Effects", "Shouts"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	music = AudioStreamPlayer.new(); music.bus = "Music"; add_child(music)
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); voices.append(p)
	volumes()
func volumes() -> void:
	for q in [["Music", "music"], ["Effects", "effects"], ["Shouts", "shouts"]]:
		var v: float = Game.save.sound[q[1]] / 100.0; var i := AudioServer.get_bus_index(q[0]); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001))); AudioServer.set_bus_mute(i, v <= 0.0)
func song(id: String) -> void:
	if id == tune: return
	tune = id
	if id == "": music.stop(); return
	var s: AudioStreamOggVorbis = load("res://game/sound/%s.ogg" % id); s.loop = true; music.stream = s; music.play()
const SHOUTS := ["shout", "cheer", "taunt", "help", "sorry", "neigh"]
func play(k: String) -> void:
	if DisplayServer.get_name() == "headless": return
	if not bank.has(k): bank[k] = make(k)
	var p := voices[at]; at = (at + 1) % voices.size(); p.stream = bank[k]; p.bus = "Shouts" if k in SHOUTS else "Effects"; p.pitch_scale = randf_range(0.93, 1.07); p.play()

# [seconds, start Hz, end Hz, noise 0-1, wave: sine/square/saw, loudness, wobble Hz]
const RECIPE := {
	"lasso": [0.35, 300, 900, 0.5, "sine", 0.35, 18], "bow": [0.22, 520, 180, 0.15, "saw", 0.4, 0], "whoosh": [0.2, 500, 200, 0.95, "sine", 0.4, 0], "thud": [0.18, 170, 55, 0.35, "sine", 0.8, 0],
	"boom": [0.7, 120, 30, 0.75, "sine", 1.0, 0], "ko": [0.7, 900, 180, 0.0, "square", 0.28, 9], "mount": [0.16, 210, 130, 0.4, "sine", 0.5, 0], "clang": [0.5, 1250, 1180, 0.05, "square", 0.3, 30], "splat": [0.25, 300, 70, 0.7, "sine", 0.7, 0],
	"slip": [0.45, 400, 1500, 0.05, "sine", 0.35, 0], "pour": [0.4, 220, 420, 0.4, "sine", 0.4, 14], "fuse": [0.5, 3000, 3000, 1.0, "sine", 0.2, 0], "freeze": [0.5, 1800, 700, 0.1, "sine", 0.35, 22], "ready": [0.25, 500, 1000, 0.0, "square", 0.22, 0],
	"gallop": [0.4, 160, 160, 0.3, "sine", 0.7, 12], "rumble": [0.9, 65, 45, 0.6, "sine", 0.9, 11], "item": [0.3, 600, 1200, 0.0, "square", 0.22, 15], "coin": [0.35, 1300, 1950, 0.0, "square", 0.2, 0], "grab": [0.1, 500, 800, 0.0, "sine", 0.4, 0],
	"sip": [0.4, 700, 1100, 0.4, "sine", 0.3, 20], "event": [0.9, 300, 600, 0.0, "saw", 0.3, 5], "ability": [0.6, 250, 750, 0.1, "saw", 0.35, 0], "draw": [0.5, 880, 880, 0.0, "square", 0.45, 0], "pop": [0.12, 900, 150, 0.4, "sine", 0.9, 0],
	"shout": [0.35, 420, 780, 0.1, "saw", 0.3, 7], "cheer": [0.45, 500, 900, 0.05, "saw", 0.28, 9], "taunt": [0.5, 600, 350, 0.05, "saw", 0.28, 12], "help": [0.4, 700, 700, 0.05, "saw", 0.28, 6], "sorry": [0.5, 450, 260, 0.05, "saw", 0.28, 4], "neigh": [0.7, 1100, 500, 0.15, "saw", 0.25, 16],
	"click": [0.06, 900, 500, 0.2, "sine", 0.4, 0], "tick": [0.08, 700, 700, 0.0, "square", 0.25, 0], "go": [0.5, 1050, 1050, 0.0, "square", 0.3, 0], "win": [0.9, 520, 1040, 0.0, "square", 0.25, 8], "join": [0.3, 400, 800, 0.0, "square", 0.22, 0]}
func make(k: String) -> AudioStreamWAV:
	var q: Array = RECIPE[k]; var n := int(q[0] * RATE); var data := PackedByteArray(); data.resize(n * 2); var ph := 0.0; var low := 0.0; var r := RandomNumberGenerator.new(); r.seed = hash(k)
	for i in n:
		var x := float(i) / n; var f: float = lerpf(q[1], q[2], x); if q[6] > 0: f *= 1.0 + 0.12 * sin(TAU * q[6] * i / RATE)
		ph = fmod(ph + f / RATE, 1.0); var s := sin(TAU * ph)
		if q[4] == "square": s = (1.0 if ph < 0.5 else -1.0) * 0.6 + s * 0.4
		elif q[4] == "saw": s = (ph * 2.0 - 1.0) * 0.7 + s * 0.3
		low = lerpf(low, r.randf_range(-1, 1), clampf(f / 2500.0, 0.05, 1.0)); s = lerpf(s, low * 1.6, q[3])
		data.encode_s16(i * 2, int(clampf(s * q[5] * minf(1.0, i / 60.0) * pow(1.0 - x, 1.4), -1, 1) * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = data; return w
