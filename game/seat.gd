class_name Seat
extends RefCounted
# One place in a team: a person on some input device, or a bot.
var team := 0
var character := ""
var dev := "bot" # bot, kb1, kb2 or pad0..pad7
var title := "Bot"
var lost_dev := "" # the pad that dropped out; a bot plays until it is back
var stats := {}
var ready := false
var sim := false # a pretend person in tools/sim.gd
func human() -> bool: return dev != "bot"
func add(k: String, n := 1.0) -> void: stats[k] = stats.get(k, 0.0) + n
func best(k: String, n: float) -> void: stats[k] = maxf(stats.get(k, 0.0), n)
