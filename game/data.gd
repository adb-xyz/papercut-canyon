class_name Data
# Fixed facts about the cast, modes, items and events. Tune the balance numbers here.

const COWBOYS := 0
const INDIANS := 1
const TEAM := ["Cowboys", "Indians"]
const TEAM_ID := ["cowboy", "indian"]
const COLOR := [Color("3f6fb0"), Color("1f8a80")]
const CAST := [["sheriff", "wrangler", "prospector", "engineer"], ["rider", "archer", "scout", "herder"]]

# cd: seconds between uses of the skill. seat: how high the character sits on a horse.
const CHARS := {
	"sheriff": {"team": 0, "skill": "stand_off", "skill_name": "Stand-off", "cd": 10.0, "seat": 0.88, "horse": "horse_cowboy_bay", "award": "Longest stare", "blurb": "Freezes rivals in front"},
	"wrangler": {"team": 0, "skill": "wide_loop", "skill_name": "Wide loop", "cd": 8.0, "seat": 0.88, "horse": "horse_cowboy_palomino", "award": "Widest loop", "blurb": "Next lasso catches a whole arc"},
	"prospector": {"team": 0, "skill": "dynamite", "skill_name": "Dynamite", "cd": 9.0, "seat": 1.2, "horse": "horse_cowboy_grey", "award": "Biggest blast", "blurb": "Throws a stick that knocks rivals back"},
	"engineer": {"team": 0, "skill": "oil_slick", "skill_name": "Oil slick", "cd": 9.0, "seat": 0.55, "horse": "horse_cowboy_chestnut", "award": "Slipperiest slick", "blurb": "Pours a patch that makes rivals slide"},
	"rider": {"team": 1, "skill": "gallop", "skill_name": "Gallop", "cd": 10.0, "seat": 0.88, "horse": "horse_indian_paint", "award": "Fastest hooves", "blurb": "Double speed for three seconds"},
	"archer": {"team": 1, "skill": "long_shot", "skill_name": "Long shot", "cd": 8.0, "seat": 0.88, "horse": "horse_indian_sorrel", "award": "Straightest shot", "blurb": "Next arrow crosses the whole map"},
	"scout": {"team": 1, "skill": "decoy", "skill_name": "Decoy", "cd": 9.0, "seat": 1.42, "horse": "horse_indian_appaloosa", "award": "Best disappearing act", "blurb": "Leaves a paper double and slips away"},
	"herder": {"team": 1, "skill": "bison_call", "skill_name": "Bison call", "cd": 13.0, "seat": 0.88, "horse": "horse_indian_buckskin", "award": "Loudest herd", "blurb": "Three bison charge the way you point"},
}

# secs: round length. goal: one line per team. act: what button 1 does.
const MODES := {
	"train_raid": {"name": "Train Raid", "type": "Attack and defend", "secs": 100.0, "goal": ["Keep the train whole until the station.", "Board the train and pull the pins, back to front."], "act": "Climb aboard, hold to pull a pin"},
	"canyon_run": {"name": "Canyon Run", "type": "Attack and defend", "secs": 100.0, "goal": ["Lasso bison and bring them to your corral.", "Ride beside the herd to lead it out of the canyon."], "act": "Mount, shove, use an item"},
	"stampede": {"name": "Stampede", "type": "Race", "secs": 110.0, "goal": ["Drive the longhorns into the top corral.", "Drive the bison into the bottom corral."], "act": "Shout at the herd, use an item"},
	"gold_rush": {"name": "Gold Rush", "type": "Collect", "secs": 90.0, "goal": ["Carry nuggets to your camp. Heavy loads are slow.", "Carry nuggets to your camp. Heavy loads are slow."], "act": "Grab a nugget, use an item"},
	"horse_thieves": {"name": "Horse Thieves", "type": "Capture", "secs": 110.0, "goal": ["Steal their horses and ride them to your paddock.", "Steal their horses and ride them to your paddock."], "act": "Mount or dismount, use an item"},
	"high_noon": {"name": "High Noon", "type": "Duel", "secs": 120.0, "goal": ["Wait for DRAW, then shoot first. Best of five.", "Wait for DRAW, then shoot first. Best of five."], "act": "Not duelling? Shout to distract the rival"},
	"tall_tales": {"name": "Tall Tales", "type": "Creative", "secs": 120.0, "goal": ["Write a one-line legend. The best tale wins.", "Write a one-line legend. The best tale wins."], "act": "Vote"},
	"showdown": {"name": "Showdown", "type": "Brawl", "secs": 120.0, "goal": ["Knock the rivals out until their pool is empty.", "Knock the rivals out until their pool is empty."], "act": "Shove, use an item"},
}
const MODE_ORDER := ["train_raid", "canyon_run", "stampede", "gold_rush", "horse_thieves", "high_noon", "tall_tales"]

const ITEMS := {
	"custard_pie": {"name": "Custard pie", "strong": false},
	"horseshoe": {"name": "Horseshoe", "strong": false},
	"grease_bucket": {"name": "Grease bucket", "strong": false},
	"trail_coffee": {"name": "Trail coffee", "strong": false},
	"dynamite": {"name": "Dynamite", "strong": true},
	"greased_rail": {"name": "Greased rail", "strong": true},
	"spooked_horse": {"name": "Spooked horse", "strong": true},
}
const EVENTS := {"dust_storm": "Dust storm!", "thunderstorm": "Thunderstorm!", "tumbleweeds": "Tumbleweed wave!", "loose_herd": "Loose herd!"}
const EMOTES := ["cheer", "taunt", "help", "sorry"]

# Per team: walking and riding speed, seconds to climb on a horse.
const WALK := [4.1, 4.5]
const RIDE := [6.3, 7.0]
const MOUNT := [0.35, 0.0]
const LASSO_RANGE := 5.8
const LASSO_CD := 2.3
const BOW_RANGE := 7.5
const BOW_CD := 1.4
# Wait between lasso throws and between arrows, per game and team size, found with tools/sim.gd. 1 is normal.
const TUNE := {
	"horse_thieves": {2: [1.3, 1.0], 3: [1.8, 0.8], 4: [2.4, 0.7]},
	"gold_rush": {2: [0.7, 1.0], 3: [1.3, 1.0], 4: [1.5, 0.9]},
	"showdown": {2: [1.0, 0.97], 3: [0.95, 1.2], 4: [1.0, 1.2]},
}
static func tune(mode: String, size: int, team: int) -> float: return TUNE.get(mode, {}).get(size, [1.0, 1.0])[team]
const KO_TIME := 3.0

const HATS := ["tengallon", "bowler", "tophat", "sombrero", "chef", "boot", "felt", "furcap", "sunhat"]
const BANDANAS := ["red", "teal", "ochre", "night"]
const SADDLES := ["saddle_parade", "saddle_racing", "blanket_star", "blanket_stripe"]
# Matches played before each piece unlocks, in the order above.
const UNLOCK := {"hat": [0, 0, 1, 1, 2, 3, 4, 5, 6], "bandana": [0, 1, 2, 4], "saddle": [1, 2, 3, 5]}

const DIRS := {"horse": "animals", "bison": "animals", "bison_calf": "animals", "longhorn_red": "animals", "longhorn_cream": "animals", "dynamite": "items", "tumbleweed": "sky_and_weather", "storm_cloud": "sky_and_weather"}
static var _index := {}
static func model(id: String) -> Node3D:
	if _index.is_empty(): _index = JSON.parse_string(FileAccess.get_file_as_string("res://tools/models.json"))
	return load(_index[id]).instantiate()
static func has_model(id: String) -> bool:
	if _index.is_empty(): _index = JSON.parse_string(FileAccess.get_file_as_string("res://tools/models.json"))
	return _index.has(id)
static func tex(p: String) -> Texture2D: return load("res://ui/%s.png" % p)
static func full_name(id: String) -> String: return "The " + id.capitalize()
# Lift a piece out of a loaded model so that it can hang on another one.
static func lift(src: Node, piece: Node3D) -> Node3D:
	for n in src.find_children("*", "", true, false): n.owner = null
	piece.get_parent().remove_child(piece); piece.transform = Transform3D(); return piece
