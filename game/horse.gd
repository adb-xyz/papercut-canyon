class_name Horse
extends Node3D
# A horse. With a rider it follows the rider's position; without one it trots back to its owner.
var w: World
var team := 0
var rider: Actor
var owner_actor: Actor
var called: Actor
var anim: AnimationPlayer
var playing := ""
var free_t := 0.0
func setup(id: String, t: int, worn := {}) -> Horse:
	team = t; var m := Data.model(id); add_child(m); anim = m.find_children("*", "AnimationPlayer", true, false)[0]
	if worn.get("saddle", "") != "":
		var tack: Node3D = m.find_child("Tack", true, false); var src := Data.model(worn.saddle); var b: Node3D = src.find_child("Body", true, false)
		Data.lift(src, b); src.free()
		if tack:
			b.transform = tack.transform; tack.get_parent().add_child(b); tack.visible = false
	gait(0.0); return self
func gait(v: float) -> void:
	var n := "idle" if v < 0.3 else ("walk" if v < 2.2 else "gallop")
	if n != playing: playing = n; anim.play(n, 0.15)
	anim.speed_scale = 1.0 if n == "idle" else clampf(v / (1.6 if n == "walk" else 6.0), 0.6, 1.6)
func step(dt: float) -> void:
	free_t += dt
	if rider: free_t = 0.0; return
	var to: Actor = called if called else owner_actor
	if to and (to.ko > 0.0 or to.mount): called = null; to = null
	if to and to.position.y < 0.5:
		var v := Thing.flat(to.position - position)
		if v.length() > 1.3:
			position = w.push_out(position + v.normalized() * 6.0 * dt, 0.6, -1); rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 0.25); gait(6.0); return
	gait(w.mode.scroll)
