extends SceneTree
# Rebuilds the eight arena scenes and their mood environments from tools/arenas.json.
var models: Dictionary
var base: Node3D

func child(n: Node, p: Node, nm: String) -> Node:
	n.name = nm; p.add_child(n, true); n.owner = base; return n

func place(p: Node, a: Array) -> Node3D:
	var n: Node3D = load(models[a[0]]).instantiate()
	child(n, p, String(a[0]).to_pascal_case())
	n.position = Vector3(a[1], a[5] if a.size() > 5 else 0.0, a[2])
	n.rotation_degrees.y = a[3] if a.size() > 3 else 0.0
	n.scale = Vector3.ONE * (a[4] if a.size() > 4 else 1.0)
	return n

func _init() -> void:
	models = JSON.parse_string(FileAccess.get_file_as_string("res://tools/models.json"))
	for A in JSON.parse_string(FileAccess.get_file_as_string("res://tools/arenas.json")):
		base = Node3D.new(); base.name = String(A.id).to_pascal_case()
		var E = A.env
		# keep a flat, fully lit floor just under its own paper colour, so nothing washes out
		var lum := func(c: Color) -> float: var l := c.srgb_to_linear(); return maxf(l.r, maxf(l.g, l.b)) * 0.5 + l.get_luminance() * 0.5
		var lit: float = lum.call(Color(E.ambient)) * 0.5 + lum.call(Color(E.sun)) * E.light * 0.47
		var dim: float = minf(1.0, 0.56 / lit)
		var env := Environment.new(); env.resource_name = A.theme
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/paper_sky.gdshader"); sm.set_shader_parameter("top_color", Color(E.sky)); sm.set_shader_parameter("horizon_color", Color(E.horizon))
		var sky := Sky.new(); sky.sky_material = sm
		env.background_mode = Environment.BG_SKY; env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(E.ambient); env.ambient_light_energy = 0.5 * dim
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		var ep := "res://themes/mood_%s.tres" % A.id
		ResourceSaver.save(env, ep)
		var we := WorldEnvironment.new(); we.environment = load(ep); child(we, base, "Mood")
		var sun := DirectionalLight3D.new(); sun.light_color = Color(E.sun); sun.light_energy = E.light * 0.47 * dim; sun.rotation_degrees = Vector3(E.angle[0], E.angle[1], 0); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 45.0; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.0; child(sun, base, "Sun")
		if A.has("fire"):
			var o := OmniLight3D.new(); o.light_color = Color("ff9a3c"); o.light_energy = 3.2; o.omni_range = 9.0; o.position = Vector3(A.fire[0], 1.3, A.fire[1]); child(o, base, "FireLight")
		var cam := Camera3D.new(); cam.fov = 38; cam.look_at_from_position(Vector3(A.cam[0], A.cam[1], A.cam[2]), Vector3(A.cam[0], A.cam[3], -1)); child(cam, base, "SharedCamera")
		place(base, ["floor_" + A.id, 0, 0])
		var st := child(Node3D.new(), base, "Scenery"); for i in A.items: place(st, i)
		var cr := child(Node3D.new(), base, "ItemSpots"); for i in A.extra: place(cr, i)
		var sp := child(Node3D.new(), base, "Spawns")
		for side in ["cowboys", "indians"]:
			for i in 4:
				var m := Marker3D.new(); m.position = Vector3(A.spawns[side][i][0], 0, A.spawns[side][i][1]); child(m, sp, "%s%d" % [side.capitalize(), i + 1])
		# sample cast, only there to show the scale: delete this node in the real game
		var pv := child(Node3D.new(), base, "PreviewCast"); pv.set_script(load("res://tools/preview_cast.gd"))
		for a in A.actors:
			var n := place(pv, a)
			if a.size() > 6: n.set_meta("riding", true)
		var ps := PackedScene.new(); ps.pack(base)
		print(A.id, " ", error_string(ResourceSaver.save(ps, "res://arenas/%s.tscn" % A.id)))
		base.free()
	quit()
