@tool
extends Node3D
# Seats the sample riders and hides the Rider's rolled blanket. Only for the preview: delete PreviewCast in the real game.

func _ready() -> void:
	for n in get_children():
		var b := n.find_child("Blanket", true, false)
		if b: b.visible = false
		if n.has_meta("riding"):
			for q in [["LegL", 1.0], ["LegR", -1.0]]:
				n.find_child(q[0], true, false).rotation = Vector3(-1.15, 0, q[1] * 0.5)
