@tool
extends EditorScenePostImport
# Gives every imported model the shared paper materials and ink line, and makes its animations loop.
# Change one file in res://materials to recolour that paper everywhere.

func _post_import(scene: Node) -> Object:
	_walk(scene)
	return scene

func _walk(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m:
				var p := "res://materials/paper_%s.tres" % m.resource_name
				if ResourceLoader.exists(p):
					n.mesh.surface_set_material(i, load(p))
	if n is AnimationPlayer:
		for a in n.get_animation_list():
			n.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for c in n.get_children():
		_walk(c)
