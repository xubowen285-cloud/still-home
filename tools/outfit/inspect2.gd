extends SceneTree
func _initialize():
	var g=load('res://assets/grandma.glb').instantiate()
	root.add_child(g)
	for n in g.find_children('*','MeshInstance3D',true,false):
		if n.name.contains('lining_R') or n.name.contains('sleeve_R'):
			var a=n.mesh.surface_get_arrays(0)
			for i in a[0].size():
				if a[4][i].x<.0001 and a[4][i].y>.65:
					print(n.name,' ',a[4][i],' ',a[0][i])
	quit()
