extends Node
# Flip through every screen and arena with the left and right arrow keys, or A/D.
var pages: Array[String] = []
var at := 0
var now: Node

func _ready() -> void:
	for d in ["res://screens/", "res://arenas/"]:
		for f in DirAccess.get_files_at(d):
			f = f.trim_suffix(".remap")
			if f.ends_with(".tscn"): pages.append(d + f)
	pages.append("res://loading/loading_screen.tscn")
	var shots := OS.get_environment("SHOTS")
	if shots != "":
		var only := OS.get_environment("ONLY")
		for p in pages:
			if only != "" and not p.contains(only): continue
			show_page(p)
			if p.contains("loading"):
				for t in [2.5, 7.3, 9.0, 13.2]:
					now.show_at(t)
					for i in 4: await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(shots + "/loading_%d.png" % int(t * 10))
				continue
			for i in 6: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shots + "/" + p.trim_prefix("res://").get_basename().replace("/", "_") + ".png")
		get_tree().quit()
	else:
		at = pages.find("res://screens/main_menu.tscn")
		show_page(pages[at])

func show_page(p: String) -> void:
	if now: now.free()
	now = load(p).instantiate()
	add_child(now)
	for a in now.find_children("*", "AnimationPlayer", true, false):
		var l: PackedStringArray = a.get_animation_list()
		if l.size() and not l.has("gallop"): a.play(l[0])
		elif l.size(): a.play("idle")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		if e.physical_keycode in [KEY_RIGHT, KEY_D]: at = (at + 1) % pages.size(); show_page(pages[at])
		if e.physical_keycode in [KEY_LEFT, KEY_A]: at = (at - 1 + pages.size()) % pages.size(); show_page(pages[at])
