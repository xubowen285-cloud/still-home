extends RefCounted
## T023, chapter 1. Load this script and its sibling cover_023.res together.
## Call build(house, physics) after physics.build(house) in the scene tree.
## Positions are local to homestead. The art and colliders share that transform.
const ART: PackedScene = preload("cover_023.res")
const ROOT := &"ChapterOneCovers"
# Solid portals use collision.gd's Homestead body: StalkMap reads its direct children.
# The two short feet are separate so a shoe cannot clip the frame at the open end.
const PARTS := {
	&"T023_Cotton": [Vector3(1.566, .255, -1.469), Vector3(1.694, 2.35, -.133)],
	&"T023_PostFoot": [Vector3(1.522, .18, -1.452), Vector3(1.738, .365, -1.402)],
	&"T023_WallFoot": [Vector3(1.522, .18, -.197), Vector3(1.738, .365, -.147)],
	&"T023_Rick": [Vector3(-2.535, -.009, 5.589), Vector3(-1.992, 1.190, 6.515)],
}

static func build(house: Node3D, physics: Node3D) -> Node3D:
	var solid := physics.get_node_or_null(^"Homestead") as StaticBody3D
	if not solid or not solid.is_inside_tree() or not house.is_inside_tree():
		push_error("T023 needs an active house and Homestead after physics.build(house)")
		return null
	var visual := house.get_node_or_null(NodePath(ROOT)) as Node3D
	if not visual:
		visual = ART.instantiate() as Node3D
		visual.name = ROOT
		house.add_child(visual)
	var relative := solid.global_transform.affine_inverse() * visual.global_transform
	for id: StringName in PARTS:
		var c := solid.get_node_or_null(NodePath(id)) as CollisionShape3D
		var ends: Array = PARTS[id]
		var low: Vector3 = ends[0]
		var high: Vector3 = ends[1]
		if not c:
			c = CollisionShape3D.new()
			c.name = id
			var box := BoxShape3D.new()
			box.size = high - low
			c.shape = box
			solid.add_child(c)
		c.transform = relative * Transform3D(Basis.IDENTITY, (low + high) * .5)
		c.disabled = false
	visual.show()
	return visual

## Call outside a physics query, e.g. at the start of _enter(ch) for later chapters.
## Can be enabled again on chapter 1 reload. No extra player or save state required.
static func set_active(house: Node3D, physics: Node3D, active: bool) -> void:
	var visual := house.get_node_or_null(NodePath(ROOT)) as Node3D
	if not visual:
		if active:
			build(house, physics)
		return
	visual.visible = active
	for id: StringName in PARTS:
		var c := physics.get_node_or_null(NodePath("Homestead/" + String(id))) as CollisionShape3D
		if c:
			c.disabled = not active
