class_name Loot
extends Thing
# A gold nugget or a parachuted crate.
var kind := "nugget"
var worth := 1
var held: Actor
var target: Actor
var strong := false
var age := 0.0
static func nugget(n: int) -> Loot:
	var l := Loot.new(); l.worth = n; var m := Data.model(["nugget_small", "nugget_medium", "nugget_large"][n - 1]); m.scale = Vector3.ONE * [2.0, 1.7, 1.45][n - 1]; l.add_child(m); return l
static func crate(good: bool) -> Loot:
	var l := Loot.new(); l.kind = "crate"; l.strong = good; l.add_child(Data.model("item_crate_strong" if good else "item_crate")); l.position.y = 9.0; return l
func fly_to(a: Actor) -> void: target = a
func step(dt: float) -> void:
	age += dt
	if held: return
	if kind == "crate":
		position.y = maxf(0.0, position.y - dt * 4.0); rotation.z = sin(age * 3.0) * 0.12 * minf(1.0, position.y)
		if position.y > 0.3 or age > 25.0: dead = age > 25.0; return
	if target:
		if target.ko > 0.0: target = null; return
		var v := flat(target.position - position); position += v.normalized() * 13.0 * dt
		if v.length() < 0.6: var t := target; target = null; take(t)
		return
	if kind == "crate":
		for a in w.actors: if a.up() and a.item == "" and gap(a.position, position) < 1.15 and a.position.y < 0.7: take(a); return
func take(a: Actor) -> void:
	if kind == "crate":
		if a.item == "": a.get_item(strong); dead = true; w.puff(position, "dust_cloud", 0.7)
	else: w.mode.grab(a, self)
