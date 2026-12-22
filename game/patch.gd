class_name Patch
extends Thing
# A patch on the ground: oil, grease, a greased rail, or the mark of a coming lightning strike.
var kind := "oil"
var life := 6.0
var r := 1.1
var dir := Vector3.RIGHT
func _init(k: String, secs: float) -> void:
	kind = k; life = secs
	if k == "strike":
		var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.5; c.bottom_radius = 1.5; c.height = 0.03; var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color = Color(1.0, 0.9, 0.2, 0.5); c.material = mat; m.mesh = c; m.position.y = 0.05; add_child(m); r = 1.5
	else: add_child(Data.model("greased_rail" if k == "rail" else "oil_slick"))
	if k == "rail": add_child(Data.model("track_straight"))
	if k == "grease": r = 1.4; scale = Vector3.ONE * 1.25
func step(dt: float) -> void:
	life -= dt
	if kind == "strike":
		if life <= 0.0: dead = true; w.lightning(position)
		return
	if life < 0.5: scale = Vector3.ONE * maxf(0.05, life * 2.0)
	if life <= 0.0: dead = true; return
	for a in w.actors:
		if a.seat.team == team or not a.touchable() or a.position.y > 0.6: continue
		if gap(a.position, position) > r: continue
		if kind == "rail": a.hit(by, 1, dir * 11.0); a.slide = 0.9; w.sound("slip", position)
		elif a.slide <= 0.0: a.slip(1.1); w.sound("slip", position)
