extends Node
# Match state, scores and saved data. Autoload "Game".
const FILE := "user://papercut.json"
const PLAYER := {"one_hand": false, "toggle": false, "markers": true, "ko": 3.0, "keys": {}}

var save := {
	"rules": {"size": 2, "rounds": 7, "items": true, "events": true, "bots": true, "level": 1, "length": 1.0, "modes": {"tall_tales": false}},
	"players": {"kb1": PLAYER.duplicate(true), "kb2": PLAYER.duplicate(true), "pad": PLAYER.duplicate(true)},
	"sound": {"music": 60, "effects": 80, "shouts": 70}, "look": {"full": false, "ink": true, "grain": true, "shake": true},
	"worn": {}, # character id -> {hat, bandana, saddle}
	"stats": {"played": 0, "won": 0, "side_played": [0, 0], "side_won": [0, 0], "modes": {}},
}
var seats: Array[Seat] = []
var stars := [0, 0]
var round_no := 0
var total_rounds := 7
var history: Array = [] # {mode, winner}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary: merge(save, d)

func merge(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		if into.get(k) is Dictionary and from[k] is Dictionary: merge(into[k], from[k])
		elif into.get(k) is int and from[k] is float: into[k] = int(from[k])
		else: into[k] = from[k]

func store() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(save))

func rules() -> Dictionary: return save.rules
func team(t: int) -> Array[Seat]:
	var o: Array[Seat] = []
	for s in seats: if s.team == t: o.append(s)
	return o
func humans() -> Array[Seat]:
	var o: Array[Seat] = []
	for s in seats: if s.human(): o.append(s)
	return o
func seat_of(dev: String) -> Seat:
	for s in seats: if s.dev == dev: return s
	return null
func taken(ch: String) -> Seat:
	for s in seats: if s.character == ch: return s
	return null
func free_character(t: int) -> String:
	for c in Data.CAST[t]: if not taken(c): return c
	return ""

func join(dev: String) -> Seat:
	if seat_of(dev): return seat_of(dev)
	var t := 0 if team(0).size() <= team(1).size() else 1
	if team(t).size() >= int(rules().size): t = 1 - t
	if team(t).size() >= int(rules().size): return null
	var s := Seat.new(); s.team = t; s.dev = dev; s.character = free_character(t); seats.append(s); names(); return s

func names() -> void:
	var n := 0; var b := 0
	for s in seats:
		if s.human(): n += 1; s.title = "Player %d" % n
		else: b += 1; s.title = "Bot %d" % b if b > 1 else "Bot"

# Bots take the empty seats just before a match.
func fill() -> void:
	var size := int(rules().size)
	for t in 2:
		if rules().bots:
			while team(t).size() < size: bot(t)
		elif team(t).is_empty(): bot(t)
	seats.sort_custom(func(a: Seat, b: Seat) -> bool: return a.team * 10 + Data.CAST[a.team].find(a.character) < b.team * 10 + Data.CAST[b.team].find(b.character))
	names()
func bot(t: int) -> void:
	var left: Array = Data.CAST[t].filter(func(c: String) -> bool: return taken(c) == null)
	var s := Seat.new(); s.team = t; s.character = left[rng.randi() % left.size()]; seats.append(s)
func drop_bots() -> void: seats = humans(); names()

# In an uneven match the larger team stays down longer.
func ko_time(s: Seat) -> float:
	var t := Data.KO_TIME
	if s.human(): t = save.players[Pads.kind(s.dev)].ko
	return t * maxf(1.0, float(team(s.team).size()) / maxf(1.0, team(1 - s.team).size()))

func start_match() -> void:
	stars = [0, 0]; round_no = 0; history = []; total_rounds = int(rules().rounds)
	for s in seats: s.stats = {}
func trailing() -> int: # -1 when level
	return -1 if stars[0] == stars[1] else (0 if stars[0] < stars[1] else 1)
func playlist() -> Array:
	var all: Array = Data.MODE_ORDER.filter(func(m: String) -> bool: return rules().modes.get(m, true))
	return all if all.size() else ["gold_rush"]
# Up to three modes to choose from, least played first.
func offer() -> Array:
	var p := playlist(); var n := {}
	for m in p: n[m] = history.filter(func(h: Dictionary) -> bool: return h.mode == m).size() + rng.randf() * 0.5 + (5.0 if history.size() and history[-1].mode == m else 0.0)
	p.sort_custom(func(a: String, b: String) -> bool: return n[a] < n[b]); return p.slice(0, 3)
func score(mode: String, winner: int) -> Array: # returns the stars each team got
	var got := [0, 0]; var w := 6 if mode == "showdown" else 3
	if winner < 0: got = [1, 1]
	else: got[winner] = w
	for t in 2: stars[t] += got[t]
	history.append({"mode": mode, "winner": winner}); round_no += 1
	return got
func finish(winner: int) -> void:
	var st: Dictionary = save.stats; st.played += 1; var won := false; var sides := {}
	for s in humans():
		sides[s.team] = true
		if s.team == winner: won = true
	if won: st.won += 1
	for t in sides: st.side_played[t] += 1; st.side_won[t] += 1 if t == winner else 0
	for h in history: st.modes[h.mode] = st.modes.get(h.mode, 0) + 1
	store()
func swap_sides() -> void:
	for s in seats:
		var i: int = Data.CAST[s.team].find(s.character); s.team = 1 - s.team; s.character = Data.CAST[s.team][i]
func unlocked(kind: String, i: int) -> bool: return save.stats.played >= Data.UNLOCK[kind][i]

const AWARDS := [["steal", "Most horses stolen"], ["gold", "Heaviest pockets"], ["lasso", "Longest lasso throw"], ["arrow", "Longest arrow"], ["wagon", "Most wagons loosed"], ["guard", "Best train guard"], ["rustle", "Finest rustler"], ["escort", "Friend of the bison"], ["pen", "Best cattle driver"], ["draw", "Fastest draw"], ["ko", "Most knock-outs"], ["items", "Biggest crate raider"], ["pie", "Best pie thrower"], ["downs", "Most stars seen"], ["emote", "Loudest cheerer"], ["tale", "Tallest tale"], ["dist", "Longest ride"]]
# One award each, giving every award to the player who stands out most in it.
func awards() -> Dictionary:
	var out := {}; var left := seats.duplicate(); var bids: Array = []
	for a in AWARDS:
		var sum := 0.0
		for s in seats: sum += s.stats.get(a[0], 0.0)
		for s in seats: if s.stats.get(a[0], 0.0) > 0.0: bids.append([s.stats[a[0]] / sum, a[1], s])
	bids.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); var used := {}
	for b in bids: if b[2] in left and not used.has(b[1]): out[b[2]] = b[1]; used[b[1]] = true; left.erase(b[2])
	for s in left: out[s] = Data.CHARS[s.character].award
	return out
