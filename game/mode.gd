class_name Mode
extends RefCounted
# The base of every mini-game. A mode sets up its arena, keeps the score and tells bots where to go.
var w: World
var scroll := 0.0 # speed of the passing landscape
func setup() -> void: pass
func step(_dt: float) -> void: pass
func rides(_a: Actor) -> bool: return false # starts and returns on a horse
func locked(_a: Actor) -> bool: return false
func no_tools() -> bool: return false
func grit() -> float: return 5.0 # hits before a knock-out
func pace(_a: Actor) -> float: return 1.0
func hold(_a: Actor, _dt: float, _held: bool) -> bool: return false
func interact(_a: Actor) -> bool: return false
func may_dismount(_a: Actor) -> bool: return false
func falls_off(_a: Actor) -> bool: return true
func can_mount(a: Actor, h: Horse) -> bool: return h.rider == null and (h.owner_actor == null or h.owner_actor == a)
func on_mount(_a: Actor, _h: Horse) -> void: pass
func on_off(_a: Actor, _h: Horse) -> void: pass
func on_hit(_a: Actor, _who: Actor, _force: float) -> void: pass
func on_ko(_a: Actor, _who: Actor) -> void: pass
func on_spawn(_a: Actor) -> void: pass
func on_lasso(_b: Beast, _a: Actor) -> bool: return false
func grab(_a: Actor, _l: Loot) -> void: pass
func score(_t: int) -> String: return ""
func winner() -> int: return -1 # when the time is up
func focus() -> Array: return []
func hint(_a: Actor) -> String: return ""
func deck_from() -> float: return 0.0
func deck_to() -> float: return 0.0
func deck_y(_x: float) -> float: return 0.0
# Where a bot should go: {go, near (how close is close enough), act, hold, fight (0 to 1)}
func plan(_a: Actor) -> Dictionary: return {}
func crates() -> bool: return true
