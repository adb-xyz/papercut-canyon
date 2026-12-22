extends Node
# Loads every game script, so that mistakes show up at once.
func _ready() -> void:
	for d in ["res://game/", "res://game/modes/", "res://tools/"]:
		for f in DirAccess.get_files_at(d): if f.ends_with(".gd"): load(d + f)
	print("checked"); get_tree().quit()
