extends SceneTree
func _initialize():
	var h=load('res://assets/homestead.glb').instantiate()
	for key in ['D01_Ground','C08_Drain','B01_Kitchen','A05_Window1_Right','A08_PorchLamp']:
		var node=h.find_child(key,true,false)
		for i in node.mesh.get_surface_count():
			var m=node.get_active_material(i)
			print(key,' ',m.resource_name,' ',m.get_class(),' ',m.albedo_color,' ',m.albedo_texture,' ',m.normal_texture,' ',m.roughness,' ',m.roughness_texture,' ',m.emission_energy_multiplier)
	h.free();quit()
