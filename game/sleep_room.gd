extends Node3D

var door := Node3D.new()
var wrist := Node3D.new()
var quilt := Node3D.new()
var lamp := OmniLight3D.new()
var moon := OmniLight3D.new()
var wood: StandardMaterial3D
var linen: StandardMaterial3D
var shade: StandardMaterial3D


func _material(tint: String, texture := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.roughness = 0.86
	if texture:
		m.albedo_texture = load("res://assets/" + texture)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _object(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	parent.add_child(item)
	item.position = at
	return item


func _box(parent: Node3D, at: Vector3, dims: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dims
	return _object(parent, mesh, at, mat)


func _lamp(l: OmniLight3D, at: Vector3, color: String, power: float, radius: float) -> void:
	add_child(l)
	l.position = at
	l.light_color = Color(color)
	l.light_energy = power
	l.light_specular = 0.30
	l.omni_range = radius
	l.shadow_enabled = true
	l.shadow_blur = 1.6


func furnish(house: Node3D, actor: Node3D) -> void:
	wood = _material("bf9779", "homestead_wood_table_worn_diff_2k.jpg")
	shade = _material("604537", "homestead_wood.jpg")
	linen = _material("e0ccb0", "homestead_linen.jpg")
	var wall := _material("c0b4a1", "homestead_limewall.jpg")
	var paint := _material("63807a", "homestead_stucco.jpg")
	var floor_mat := _material("8d7772", "homestead_cement.jpg")
	_box(self, Vector3(0,-0.05,-0.5),Vector3(6,0.1,9),floor_mat)
	_box(self, Vector3(0,2.88,-0.5),Vector3(6,0.12,7),shade)
	for z in [-3.06,-1.34,0.42,1.96]:
		_box(self,Vector3(0,2.72,z),Vector3(5,0.22,0.18),wood)
	for x in [-2.30,2.30]:
		_box(self, Vector3(x,1.43,-0.6),Vector3(0.12,2.86,5.8), wall)
		_box(self, Vector3(x,0.5,-0.6),Vector3(0.14,1,5.8), paint)
		_box(self, Vector3(x,1,-0.6),Vector3(0.16,0.045,5.8), wood)
	for x in [-1.40,1.40]:
		_box(self, Vector3(x,1.43,-3.1),Vector3(1.8,2.86,0.12), wall)
		_box(self, Vector3(x,0.5,-3.1),Vector3(1.8,1,0.14), paint)
		_box(self, Vector3(x,1,-3.1),Vector3(1.8,0.047,0.17), wood)
		_box(self, Vector3(signf(x)*0.51,1.09,-3.06),Vector3(0.09,2.18,0.18), shade)
	_box(self, Vector3(0,2.48,-3.1),Vector3(1.05,0.72,0.12),wall)
	_box(self, Vector3(0,2.12,-3.06),Vector3(1.12,0.10,0.18),shade)
	_box(self, Vector3(0,1.4,-4.8),Vector3(6,3,0.12), wall)
	_box(self, Vector3(0,1.4,2.24),Vector3(6,3,0.12), wall)
	add_child(door)
	door.position = Vector3(-0.47,0,-3.08)
	for j in 5:
		_box(door,Vector3(0.094+j*0.188,1.04,0),Vector3(0.186,2.08,0.054),wood)
	for y in [0.18,0.86,1.96]:
		_box(door,Vector3(0.47,y,0.043),Vector3(0.94,0.10,0.046),shade)
	_box(door,Vector3(0.83,1.07,0.055),Vector3(0.032,0.175,0.082),_material("886438"))
	var pane := _material("182a41")
	pane.emission_enabled = true
	pane.emission = Color("354d68")
	_box(self,Vector3(-1.34,1.53,-3.025),Vector3(1.16,1.32,0.05),pane)
	for col in 5:
		_box(self, Vector3(-1.92+col*0.29,1.53,-2.97), Vector3(0.05,1.42,0.08),shade)
	for row in 4:
		_box(self, Vector3(-1.34,0.87+row*0.44,-2.97),Vector3(1.23,0.057,0.087),wood)
	_box(self,Vector3(-1.34,0.826,-2.92),Vector3(1.32,0.07,0.32),wood)
	for prop in ["H_Sideboard","H_Thermos_0","H_Thermos_1","Radio_CS802","Enamel_Mug"]:
		var original := house.find_child(prop,true,false) as Node3D
		if original:
			var copy := original.duplicate() as Node3D
			add_child(copy)
			copy.position = original.position + Vector3(3.84,-0.18,1.75)
	_box(self,Vector3(1.38,1.59,-3.01),Vector3(0.54,0.76,0.022),_material("fff8df","homestead_calendar_2k.png"))
	_box(self,Vector3(1.38,1.96,-2.985),Vector3(0.57,0.032,0.042),shade)
	var chair := house.find_child("H_Mended_bamboo_chair",true,false) as Node3D
	if chair:
		var copy := chair.duplicate() as Node3D
		add_child(copy)
		copy.position = Vector3(-1.42,0,-2.04)
		copy.rotation.y = 0.68
	_lamp(lamp,Vector3(0.57,1.68,-3.95),"ffa45b",2.7,5.9)
	_lamp(moon,Vector3(-1.19,1.65,-2.44),"93bdff",0.55,4.75)
	_lamp(OmniLight3D.new(),Vector3(-0.57,1.08,0.13),"a3bdd8",0.245,2.35)
	_lamp(OmniLight3D.new(),Vector3(1.24,1.08,-0.69),"f49759",0.14,2.8)
	_bed()
	_hand(actor)


func _bed() -> void:
	_box(self,Vector3(0,0.414,0.31),Vector3(2.18,0.14,1.75),wood)
	_box(self,Vector3(0,0.529,0.31),Vector3(2.12,0.12,1.70),linen)
	_box(self,Vector3(-1.07,0.83,0.31),Vector3(0.072,0.92,1.75),wood)
	for z in [-0.54,1.16]:
		for x in [-1.06,1.06]:
			_box(self,Vector3(x,1.23,z),Vector3(0.061,2.46,0.061),shade)
		_box(self,Vector3(0,2.44,z),Vector3(2.17,0.078,0.062),wood)
	add_child(quilt)
	var fabric := _material("8b3934","homestead_linen.jpg")
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 84:
		for j in 52:
			var u := i/83.0
			var v := j/51.0
			var x := 2.13*u-1.07
			var z := 1.73*v-0.56
			var ripple := sin(32*x+1.4*sin(8*z))+0.55*sin(57*z+3*sin(11*x))
			var y := 0.627 + 0.012*ripple + 0.085*smoothstep(-0.14,0.33,x)
			y -= 0.106 * (1.0-smoothstep(0.0,0.054,v))
			y += 0.015 * sin(PI * fposmod(u*8,1)) * sin(PI * fposmod(v*7,1))
			surface.set_uv(Vector2(2*u,1.5*v))
			surface.add_vertex(Vector3(x,y,z))
			if i and j:
				var k := i*52+j
				for index in [k-53,k-1,k,k-53,k,k-52]:
					surface.add_index(index)
	surface.generate_normals()
	_object(quilt,surface.commit(),Vector3.ZERO,fabric)
	var pillow := SphereMesh.new()
	pillow.radius = 0.36
	pillow.height = 0.17
	_object(self,pillow,Vector3(-0.21,0.68,0.21),linen).scale.x = 1.34


func _hand(actor: Node3D) -> void:
	# Reuse one bare hand from the local character mesh, without the second arm or rig.
	var source := actor.find_child("grandma_hands*",true,false) as MeshInstance3D
	var data := source.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var chosen := PackedInt32Array()
	for idx in indices:
		if points[idx].x > 0:
			chosen.append(idx)
	data[Mesh.ARRAY_INDEX] = chosen
	data[Mesh.ARRAY_WEIGHTS] = null
	data[Mesh.ARRAY_BONES] = null
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	add_child(wrist)
	var tint := source.get_active_material(0).duplicate() as StandardMaterial3D
	tint.albedo_color = Color("fff2de")
	_object(wrist,skin,Vector3(-0.194,-0.823,-0.122),tint)
	var cuff := CylinderMesh.new()
	cuff.top_radius = 0.057
	cuff.bottom_radius = 0.042
	cuff.height = 0.40
	_object(wrist,cuff,Vector3(0,0.185,0),_material("4c6668","homestead_linen.jpg"))
	var hem := CylinderMesh.new()
	hem.top_radius = 0.044
	hem.bottom_radius = 0.043
	hem.height = 0.023
	_object(wrist,hem,Vector3(0,-0.008,0),linen)


func pose(open: float, sit: float, pat: float, cover: float, clasp: float, breath: float) -> void:
	door.rotation.y = -1.49 * open
	quilt.position.y = -0.021 * sit - 0.009 * pat + breath * 0.007 + cover * 0.024
	quilt.rotation.x = sit * -0.025
	wrist.position = Vector3(0.105,0.728,-0.155) + Vector3(0.20,-0.14,0.09)*cover
	wrist.position += Vector3(-0.033,-0.001,-0.019)*clasp + Vector3.UP*breath*0.004
	wrist.basis = Basis(Vector3.FORWARD,0.19 + 0.49*clasp - 0.8*cover) * Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT)
