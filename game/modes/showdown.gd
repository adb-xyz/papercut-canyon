extends Mode
# A brawl on the main street. Each team shares a pool of respawns.
var pool := [0, 0]
func setup() -> void:
	for i in 2: pool[i] = maxi(6, 4 * maxi(Game.team(0).size(), Game.team(1).size()))
	w.crate_t = 3.0; w.crate_spots.append(Vector3(6.4, 0, 1.4)); w.zmin = -1.2
func on_ko(a: Actor, _who: Actor) -> void:
	pool[a.seat.team] -= 1
	if pool[a.seat.team] <= 0: w.finish(1 - a.seat.team)
func grit() -> float: return 3.0
func score(t: int) -> String: return "Respawns %d" % maxi(0, pool[t])
func winner() -> int: return -1 if pool[0] == pool[1] else (0 if pool[0] > pool[1] else 1)
func plan(_a: Actor) -> Dictionary: return {"go": Vector3(0, 0, 3), "fight": 0.95}
