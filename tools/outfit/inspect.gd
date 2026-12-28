extends SceneTree
func _initialize():
	var g=load('res://assets/grandma.glb').instantiate()
	root.add_child(g)
	for n in g.find_children('*','MeshInstance3D',true,false):
		if n.name.contains('jacket') or n.name.contains('lining') or n.name.contains('sleeve') or n.name.contains('hands') or n.name.contains('face') or n.name.contains('trousers'):
			var a=n.mesh.surface_get_arrays(0)
			print(n.name, n.get_aabb(),n.transform,' bones ',a[Mesh.ARRAY_BONES].size(),'vertices ',a[0].size(), ' skin ',n.skin, ' skeleton ',n.skeleton)
			if n.name.contains('jacket') or n.name.contains('sleeve'):
				var samples=[0,1,2,4,100,500,1400,2000,2300,a[0].size()-1]
				for j in samples:
					print(a[0][j],' normal ',a[1][j], ' uv ', a[4][j], ' weights ',a[Mesh.ARRAY_WEIGHTS].slice(j*4,j*4+4),' bones ',a[Mesh.ARRAY_BONES].slice(j*4,j*4+4))
	var s=g.find_children('*','Skeleton3D',true,false)[0]
	for i in 49:
		if i<=12 or 'hand' in s.get_bone_name(i) or 'forearm' in s.get_bone_name(i):print(i, ' ', s.get_bone_name(i),' ',s.get_bone_global_rest(i).origin)
	quit()

