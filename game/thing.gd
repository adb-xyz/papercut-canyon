class_name Thing
extends Node3D
# Anything in the arena that is not a player: shots, patches, loot, charging animals. World calls step() until dead is true.
var w: World
var dead := false
var team := -1
var by: Actor
func step(_dt: float) -> void: pass
static func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
static func gap(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
