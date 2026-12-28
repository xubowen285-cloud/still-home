extends SceneTree
func _initialize(): call_deferred('probe')
func probe():
	var g=load('res://main.gd').new()
	root.add_child(g)
	for node in g.village.find_children('*','MultiMeshInstance3D',true,false):
		var mm=node.multimesh
		var count=0
		var sample:Transform3D
		for i in mm.instance_count:
			var t=mm.get_instance_transform(i)
			if (t.origin.z>33.4 and t.origin.z<34.2 and t.origin.x>3.55 and t.origin.x<11.3 and t.origin.y>1.92) or t.origin.distance_to(Vector3(6.755,1.13,37.89))<.01 or t.origin.distance_to(Vector3(3.82,1.36,38.77))<.01:
				count+=1
				sample=t
		if count: print('COUNT ',node.get_parent().name,' ',mm.mesh.get_class(),' ',count,'/',mm.instance_count,' ',sample)
	print('ENV ',DisplayServer.get_name(),' ',g.village.get_child_count())
	g.free()
	quit()
