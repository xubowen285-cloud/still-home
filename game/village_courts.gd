## Cul-de-sacs at z=30.5/48.5 and two vegetable gardens. Register before rebuild_stalk().
extends Node3D

const COURTS: PackedScene = preload("res://facades/courts.res")
var _courts: Node3D

func build(village: Node) -> void:
	if is_instance_valid(_courts):
		return
	_courts = COURTS.instantiate() as Node3D
	add_child(_courts)
	# Stored per mesh in metres. Existing village walls already block the road ends.
	for lot: MeshInstance3D in _courts.get_children():
		for box: AABB in lot.get_meta(&"court_boxes"):
			village.physics.add_village_box(box.get_center(), box.size)
	# Two independent neighbour lamps. The house breaker only controls our own yard.
	_wall_lamp(village, 28.61, Color("ffc179"), 1.72)
	_wall_lamp(village, 46.53, Color("cfe6cf"), 1.53)

func _metal(parent: Node3D, surface: Material, a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.bottom_radius = r0
	mesh.top_radius = r1
	mesh.height = a.distance_to(b)
	mesh.material = surface
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.basis = Basis(Quaternion(Vector3.UP, a.direction_to(b)))
	piece.position = (a + b) * .5
	piece.visibility_range_end = 31.0
	piece.visibility_range_end_margin = 4.0
	parent.add_child(piece)

func _wall_lamp(village: Node, z: float, tint: Color, energy: float) -> void:
	var bracket := Node3D.new()
	bracket.position = Vector3(-41.85, 0., z)
	add_child(bracket)
	var iron: Material = village.materials.iron
	_metal(bracket, iron, Vector3(0,1.82,0), Vector3(.18,2.53,0), .029, .026)
	_metal(bracket, iron, Vector3(.17,2.51,0), Vector3(1.31,2.39,0), .024, .022)
	_metal(bracket, iron, Vector3(.056,2.01,0), Vector3(.78,2.45,0), .013, .013)
	_metal(bracket, iron, Vector3(1.29,2.29,0), Vector3(1.29,2.42,0), .048, .032)
	_metal(bracket, iron, Vector3(1.29,2.23,0), Vector3(1.29,2.32,0), .196, .056)
	# The game switches off the village's direct Light3D children at dawn.
	var bulb := OmniLight3D.new()
	bulb.name = &"WestFuelLamp" if z < 35. else &"WestLinenLamp"
	bulb.position = bracket.position + Vector3(1.29,2.144,0)
	bulb.light_color = tint
	bulb.light_energy = energy
	bulb.light_specular = .32
	bulb.light_volumetric_fog_energy = .29
	bulb.omni_range = 5.45
	bulb.distance_fade_enabled = true
	bulb.distance_fade_begin = 22.0
	bulb.distance_fade_length = 6.0
	village.add_child(bulb)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = tint
	glass.emission_enabled = true
	glass.emission = tint
	glass.emission_energy_multiplier = 3.2
	_metal(bulb, glass, Vector3(0,.062,0), Vector3(0,.082,0), .119, .172)
	var globe := MeshInstance3D.new()
	var shell := SphereMesh.new()
	shell.radius = .051
	shell.height = .128
	shell.radial_segments = 14
	shell.rings = 6
	shell.material = glass
	globe.mesh = shell
	globe.position.y = .015
	bulb.add_child(globe)
	globe.visibility_range_end = 31.0
	globe.visibility_range_end_margin = 4.0
