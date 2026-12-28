## Static rear-wall details for the existing village. One material, two local cull bounds.
## Mount under the village at identity, call build(village) once after Village._flush().
extends Node3D

const WALLS: PackedScene = preload("res://facades/roadside_wall.res")
var _detail: Node3D

func build(village: Node3D) -> void:
	if is_instance_valid(_detail):
		return
	if not is_instance_valid(village):
		push_error("Roadside detail requires a village root")
		return
	if get_parent() == null:
		village.add_child(self)
	if get_parent() != village:
		push_error("Mount RoadsideDetail directly below the village")
		return
	if village.has_node(^"RoadsideWall024") and village.get_node(^"RoadsideWall024") != self:
		return
	name = &"RoadsideWall024"
	transform = Transform3D.IDENTITY
	_detail = WALLS.instantiate() as Node3D
	for wall: MeshInstance3D in _detail.get_children():
		wall.visibility_range_end = 52.0
		wall.visibility_range_end_margin = 4.0
		# Existing wall colliders cover the shallow fittings. Dynamic shadowing is
		# retained for the wire, meter recess, lid, hinges and projecting sill hood.
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_detail)
