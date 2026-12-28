extends Node3D
## Chapter 1. All positions are in Godot metres (Blender x, z, -y).
## Keep thin clutter and the door sill off the collision surface.

var _solid: StaticBody3D
var _gate_closed: StaticBody3D
var _gate_open: StaticBody3D
const StalkMap = preload("res://stalk_map.gd")
var _stalk_body: StaticBody3D
var _stalk_map: StalkMap
var _village: StaticBody3D
var _covers: Node3D
const COVER_PARTS := {
	"T023_Cotton": [Vector3(1.566, .255, -1.469), Vector3(1.694, 2.35, -.133)],
	"T023_PostFoot": [Vector3(1.522, .18, -1.452), Vector3(1.738, .365, -1.402)],
	"T023_WallFoot": [Vector3(1.522, .18, -.197), Vector3(1.738, .365, -.147)],
	"T023_Rick": [Vector3(-2.535, -.009, 5.589), Vector3(-1.992, 1.190, 6.515)],
}
const EAST_START := .60
const EAST_END := 1.90
const TREE_X := 3.59


func build(house: Node3D) -> void:
	_solid = _body("Homestead")
	_village = _body("Village")
	# The road joins the village on three sides, retaining the original floor.
	_box(-5.5, 5.5, -5.3, 12.7, 0.0, -0.4)
	_box(-5.4, 5.4, -5.2, -4.78)
	_box(-5.28, -5.0, -4.9, 8.26, 1.96)
	_box(5.0, 5.28, -4.9, EAST_START, 1.98)
	_box(5.0, 5.28, EAST_END, 8.26, 1.98)
	for side in [-1.0, 1.0]:
		var s := float(side)
		_box(s * 1.04, s * 5.12, 7.98, 8.26, 1.93)
		_box(s * 1.03, s * 1.48, 7.84, 8.36)
	_round(-4.37, 8.89, 0.14, 3.0) # Streetlight
	_gate(house)
	_courtyard()
	_hall()
	_kitchen()
	_east_passage(house)
	_covers = preload("res://assets/cover_023.glb").instantiate()
	_covers.name = "ChapterOneCovers"
	house.add_child(_covers)
	for key in COVER_PARTS:
		var low: Vector3 = COVER_PARTS[key][0]
		var high: Vector3 = COVER_PARTS[key][1]
		_add_box(_solid, (low + high) * .5, high - low)
		_solid.get_child(-1).name = key
	_prop_box(house, "P03_BambooLadder")
	# Older exports grouped the frame, ceiling and chimney as KitchenDoor.
	# Only the split export contains the open wooden leaf beside the bellows.
	if house.find_child("B02_KitchenFrame", true, false):
		_prop_box(house, "B02_KitchenDoor")
	_stalk_body = _body("Grandmother")
	var figure := CylinderShape3D.new()
	figure.radius = StalkMap.RADIUS
	figure.height = 1.52
	_attach(_stalk_body, figure, Vector3.UP * (figure.height * 0.5))
	stalk_set(Vector3(-3.12, 0.08, 2.03))
	rebuild_stalk()


func set_cover_active(active: bool) -> void:
	_covers.visible = active
	for key in COVER_PARTS:
		_solid.get_node(key).disabled = not active


func add_village_box(center: Vector3, size: Vector3) -> void:
	_add_box(_village, center, size)


func add_village_post(x: float, z: float, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_attach(_village, shape, Vector3(x, height * .5, z))


func rebuild_stalk() -> void:
	_stalk_map = StalkMap.new(_solid, _gate_open, _gate_closed, _village)


func _east_passage(house: Node3D) -> void:
	var ladder := house.find_child("P03_BambooLadder", true, false) as Node3D
	if ladder:
		ladder.position.z -= 1.93
	var tree := house.find_child("D04_Persimmon", true, false) as Node3D
	if tree:
		tree.position.x += TREE_X - 3.95
	var wall := house.find_child("C01_Boundary", true, false) as MeshInstance3D
	if not wall:
		return
	# Slice the east wall's four continuous courses. Interpolate the old UVs
	# at each cut, preserving the existing brick scale and the other walls.
	var src := wall.mesh
	var clipped := ArrayMesh.new()
	for surface in src.get_surface_count():
		var arrays := src.surface_get_arrays(surface)
		var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(src.surface_get_material(surface))
		for k in range(0, indices.size(), 3):
			var a := positions[indices[k]]
			var b := positions[indices[k + 1]]
			var c := positions[indices[k + 2]]
			if minf(a.x, minf(b.x, c.x)) < 4.9 or maxf(a.z, maxf(b.z, c.z)) <= EAST_START or minf(a.z, minf(b.z, c.z)) >= EAST_END:
				for j in 3:
					var id := indices[k + j]
					st.set_normal(normals[id])
					st.set_uv(uv[id])
					st.add_vertex(positions[id])
				continue
			for cut: float in [EAST_START, EAST_END]:
				var polygon := []
				for j in 3:
					var i := indices[k + j]
					var next := indices[k + (j + 1) % 3]
					var keep := positions[i].z <= cut if cut == EAST_START else positions[i].z >= cut
					var keep_next := positions[next].z <= cut if cut == EAST_START else positions[next].z >= cut
					if keep:
						polygon.append([positions[i], normals[i], uv[i]])
					if keep != keep_next:
						var t := inverse_lerp(positions[i].z, positions[next].z, cut)
						polygon.append([positions[i].lerp(positions[next], t), normals[i].lerp(normals[next], t).normalized(), uv[i].lerp(uv[next], t)])
				for j in range(2, polygon.size()):
					for i in [0, j - 1, j]:
						st.set_normal(polygon[i][1])
						st.set_uv(polygon[i][2])
						st.add_vertex(polygon[i][0])
		st.index()
		st.generate_tangents()
		st.commit(clipped)
	wall.mesh = clipped
	var brick := wall.get_active_material(1).duplicate() as StandardMaterial3D
	if brick:
		brick.uv1_triplanar = true
		brick.uv1_world_triplanar = true
		brick.uv1_scale = Vector3.ONE * .47
	for z: float in [EAST_START - .07, EAST_END + .07]:
		var jamb := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.37, 2., .14)
		mesh.material = brick if brick else wall.get_active_material(1)
		jamb.mesh = mesh
		jamb.position = Vector3(5.12, .98, z)
		wall.add_child(jamb)
		_add_box(_solid, jamb.position, mesh.size)


func stalk_set(feet: Vector3) -> void:
	if feet.is_finite():
		_stalk_body.global_position = feet


func stalk_enable(active: bool) -> void:
	_stalk_body.collision_layer = 1 if active else 0


func stalk_route(from: Vector3, to: Vector3) -> PackedVector3Array:
	return _stalk_map.route(from, to)


func stalk_clear(a: Vector3, b: Vector3) -> bool:
	return _stalk_map.clear_sight(a, b)


func set_gate_open(open: bool) -> void:
	# Switch only at the end of the visual opening, so the player cannot clip the leaves.
	_gate_closed.collision_layer = 0 if open else 1
	_gate_open.collision_layer = 1 if open else 0


func _gate(house: Node3D) -> void:
	_gate_closed = _body("GateClosed")
	_gate_open = _body("GateOpen")
	for pivot_name in ["C03_Gate-1", "C03_Gate1"]:
		var hinge := house.find_child(pivot_name, true, false) as Node3D
		var x := -1.04 if pivot_name == "C03_Gate-1" else 1.04
		var z := 8.112
		if hinge:
			x = hinge.position.x
			z = hinge.position.z
		_add_box(_gate_closed, Vector3(x * 0.5, 1.16, z), Vector3(absf(x), 2.32, 0.17))
		_add_box(_gate_open, Vector3(x, 1.16, z - 0.51), Vector3(0.18, 2.32, 1.04))
	set_gate_open(false)


func _courtyard() -> void:
	_box(-3.73, -1.95, 7.37, 7.84, 1.08) # Bicycle
	_box(-4.41, -2.58, 5.59, 6.26, 1.04) # Firewood
	_box(-1.90, -1.21, 1.54, 2.14, 0.60) # Pepper tray
	_box(-1.96, -1.70, 2.18, 2.49, 1.20)
	_box(-1.96, -1.65, 4.11, 5.50, 1.40)
	_box(2.08, 5.0, 4.17, 7.76, 0.58) # Fenced vegetables
	_round(1.83, 6.93, 0.05, 2.45)
	_round(4.41, 3.39, 0.05, 2.45)
	_round(TREE_X, 1.83, 0.22, 2.55) # Persimmon tree
	_box(2.29, 3.47, 2.14, 3.35, 0.35) # Well platform
	_box(3.0, 3.75, 2.43, 2.71, 0.89)
	_round(3.38, 3.41, 0.16, 0.45)
	_box(4.58, 5.0, 2.0, 5.0, 1.87, 0.62) # Hanging corn


func _hall() -> void:
	_box(-4.03, 4.03, -4.95, 1.08, 0.18)
	# A continuous walkable surface replaces the two porch risers.
	_ramp(Vector3(0, 0.18, 1.08), Vector3(0, 0, 1.65), Vector3(4.03, 0, 0))
	for side in [-1.0, 1.0]:
		var s := float(side)
		_box(s * 3.57, s * 3.85, -4.9, 0.24)
		_box(s * 0.76, s * 3.60, -0.01, 0.26)
		_box(s * 0.67, s * 0.80, -0.65, 0.12, 2.40) # Open leaves
		for pillar in [1.13, 3.62]:
			var x := s * float(pillar)
			_box(x - 0.15, x + 0.15, 0.73, 1.04)
	_box(2.14, 3.02, 0.44, 0.83, 0.79) # Pickle jars
	_box(-0.96, 0.96, -4.79, -3.96, 1.08) # Offering table
	_box(-1.44, 1.44, -4.79, -4.34) # Curtains
	_box(1.25, 3.31, -4.18, -3.30, 1.21) # Coffin
	_box(-3.53, -2.91, -2.77, -1.63, 1.50) # Television
	_box(-3.25, -1.70, -4.76, -4.07, 1.05) # Radio sideboard
	_box(2.90, 3.48, -2.52, -1.97, 0.89)
	_round(2.91, -1.76, 0.20, 0.42)


func _kitchen() -> void:
	_box(-5.10, -1.91, 0.89, 5.61, 0.08)
	_ramp(Vector3(-1.91, 0.08, 3.25), Vector3(-1.58, 0, 3.25), Vector3(0, 0, 0.66))
	_box(-5.10, -4.89, 0.88, 5.61)
	_box(-5.10, -1.95, 0.88, 1.11)
	_box(-5.10, -1.95, 5.39, 5.62)
	_box(-2.17, -1.93, 0.89, 2.71)
	_box(-2.17, -1.93, 3.79, 5.61)
	_box(-4.91, -3.64, 1.78, 3.51, 0.92) # Stove
	_box(-3.93, -2.82, 3.00, 3.44, 0.45) # Bellows
	_box(-3.83, -2.40, 1.16, 1.78, 0.87) # Prep table
	_box(-4.90, -4.32, 4.69, 5.12, 0.86)
	_box(-4.08, -3.30, 4.98, 5.40, 0.52)
	_round(-2.70, 4.96, 0.30, 0.74)


func _body(label: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	return body


func _attach(body: StaticBody3D, shape: Shape3D, center: Vector3) -> void:
	var collider := CollisionShape3D.new()
	collider.position = center
	collider.shape = shape
	body.add_child(collider)


func _add_box(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_attach(body, shape, center)


func _prop_box(house: Node3D, prop_name: String) -> void:
	var prop := house.find_child(prop_name, true, false) as MeshInstance3D
	if prop:
		var bounds := prop.transform * prop.get_aabb()
		_add_box(_solid, bounds.get_center(), bounds.size)


func _box(x0: float, x1: float, z0: float, z1: float, top := 2.65, bottom := -0.12) -> void:
	var center := Vector3(x0 + x1, top + bottom, z0 + z1) * 0.5
	_add_box(_solid, center, Vector3(absf(x1 - x0), top - bottom, absf(z1 - z0)))


func _round(x: float, z: float, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_attach(_solid, shape, Vector3(x, height * 0.5, z))


func _ramp(high: Vector3, low: Vector3, half_width: Vector3) -> void:
	var points := PackedVector3Array()
	for edge in [high + half_width, high - half_width, low + half_width, low - half_width]:
		points.append(edge)
		points.append(Vector3(edge.x, -0.15, edge.z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	shape.margin = 0.001
	_attach(_solid, shape, Vector3.ZERO)
