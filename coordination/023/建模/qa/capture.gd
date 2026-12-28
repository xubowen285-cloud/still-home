extends "res://village_trees.gd"
# Dummy headless renderer returns identity on MultiMesh.get_instance_transform.
# Store the real inputs on the way into the production setter, then call it as-is.
var captured := {}
func _batch(label: String, mesh: ArrayMesh, poses: Array, reach: float, shadow: bool) -> void:
	captured[label]=poses.duplicate()
	super._batch(label,mesh,poses,reach,shadow)
