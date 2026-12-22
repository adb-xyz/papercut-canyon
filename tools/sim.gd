extends Node
# Bots play many fast rounds without pictures, to check the balance.
# MODE=gold_rush SIZE=2 N=20 godot --headless --path . res://tools/sim.tscn
func _ready() -> void:
	var id := OS.get_environment("MODE"); var n := int(OS.get_environment("N")); if n == 0: n = 10
	Game.save.rules.size = maxi(2, int(OS.get_environment("SIZE"))); Game.save.rules.level = 1; Game.save.rules.bots = true; Game.save.rules.length = 1.0; Game.save.rules.items = true; Game.save.rules.events = true
	var wins := [0, 0, 0]; var secs := 0.0; var ko := 0; var ends := ""; var dt := 1.0 / 30.0
	for i in n:
		Game.seats.clear(); Game.fill(); Game.start_match()
		var w := World.new(); w.fast = true; add_child(w); w.setup(id, Game.seats)
		while not w.over:
			for k in 60: w.step(dt)
			await get_tree().process_frame
			if w.t > 400: print("STUCK ", id); break
		var r: Array = []
		w.finished.connect(func(x: int) -> void: r.append(x)); w.over = false; w.finish(w.mode.winner() if w.t >= w.secs else decided(w)); wins[r[0]] += 1
		secs += w.t; ko += w.kos[0] + w.kos[1]; ends += "%s/%s " % [w.mode.score(0).get_slice(" ", 1), w.mode.score(1).get_slice(" ", 1)]
		w.queue_free(); await get_tree().process_frame
	print("%s %dv%d  Cowboys %d  Indians %d  draw %d  avg %.0fs  ko %.1f | %s" % [id, Game.rules().size, Game.rules().size, wins[0], wins[1], wins[2], secs / n, float(ko) / n, ends])
	get_tree().quit()
var _w := -1
func decided(w: World) -> int: # the winner of a round that ended early
	for a in w.actors: if a.pose == "cheer": return a.seat.team
	return -1
