class_name Beast
extends Thing
# An animal or tumbleweed. Herd animals are steered by the mode; the others charge in a line and bowl people over.
var kind := "bison"
var herd := false
var vel := Vector3.ZERO
var ttl := 6.0
var hits: Array = []
var anim: AnimationPlayer
var playing := ""
var r := 0.8
var tow: Actor
var home := false # penned, rustled or out of the canyon
var slot := Vector3.ZERO
var zig := 0.0
func _init(k: String) -> void:
	kind = k; var m := Data.model(k); add_child(m)
	if k == "spooked_horse": m.scale = Vector3.ONE * 1.2
	if k == "tumbleweed": m.scale = Vector3.ONE * 1.8; r = 0.7
	var f := m.find_children("*", "AnimationPlayer", true, false)
	if f.size(): anim = f[0]
	show_speed(0.0)
func play(n: String, s := 1.0) -> void:
	if not anim: return
	if n != playing and anim.has_animation(n): playing = n; anim.play(n, 0.2); anim.seek(randf(), true)
	anim.speed_scale = s
func show_speed(v: float) -> void:
	if kind == "tumbleweed": play("roll", 1.6)
	elif v < 0.12: play("idle")
	elif v < 2.6: play("walk", clampf(v, 0.5, 2.0))
	else: play("gallop", clampf(v / 6.0, 0.7, 1.5))
func step(dt: float) -> void:
	if herd: return
	ttl -= dt
	if zig > 0.0: zig -= dt; if zig <= 0.0: vel = vel.rotated(Vector3.UP, w.rng.randf_range(-1.3, 1.3)); zig = 0.6
	position += vel * dt; rotation.y = lerp_angle(rotation.y, atan2(vel.x, vel.z), 0.2); show_speed(vel.length())
	if kind == "spooked_horse":
		if absf(position.x) > 13.0: vel.x = -signf(position.x) * absf(vel.x)
		if position.z < w.zmin or position.z > w.zmax: vel.z = -signf(position.z - 1.0) * absf(vel.z)
	if ttl <= 0.0 or absf(position.x) > 19.0 or absf(position.z) > 15.0: dead = true; return
	for a in w.actors:
		if a.seat.team == team or a in hits or not a.touchable() or a.position.y > 1.0: continue
		if gap(a.position, position) < r + 0.45: hits.append(a); a.hit(by, 1, vel.normalized() * 8.0 + Vector3(0, 0, 2.0 * signf(a.position.z - position.z))); w.sound("thud", position)
	for t in w.things: if t is Beast and t.herd and not t.home and not t in hits and gap(t.position, position) < 1.2: hits.append(t); t.vel += vel * 0.5
