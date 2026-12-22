class_name Decoy
extends Thing
var vel := Vector3.ZERO
var ttl := 4.0
func _init() -> void: add_child(Data.model("scout_decoy"))
func step(dt: float) -> void:
	ttl -= dt; var p := position + vel * dt
	position = w.push_out(p, 0.4, team); rotation.y = atan2(vel.x, vel.z); position.y = absf(sin(ttl * 9.0)) * 0.15
	if ttl <= 0.0: pop()
func pop() -> void:
	if dead: return
	dead = true; w.puff(position + Vector3(0, 0.5, 0), "dust_cloud", 0.6)
