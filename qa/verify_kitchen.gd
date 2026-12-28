extends SceneTree
func _initialize():
	var child=load('res://kitchen_detail.gd').new()
	root.add_child(child)
	var start=Time.get_ticks_msec()
	child.build(null)
	print('BUILD ',Time.get_ticks_msec()-start,' MS')
	assert(child.get_child_count()==4)
	for part in child.get_children():
		var mesh=part.mesh
		var arr=mesh.surface_get_arrays(0)
		for n in arr[Mesh.ARRAY_NORMAL]:assert(n.is_finite() and n.length()>.9)
		for v in arr[Mesh.ARRAY_VERTEX]:assert(v.is_finite())
		for i in arr[Mesh.ARRAY_INDEX]:assert(i>=0 and i<arr[Mesh.ARRAY_VERTEX].size())
		if part.get_index()>0:assert(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		print(part.name,' ',mesh.get_aabb(),' POINTS ',mesh.surface_get_array_len(0),' TRIS ',mesh.surface_get_array_index_len(0)/3)
	print('PASS KITCHEN')
	quit()
