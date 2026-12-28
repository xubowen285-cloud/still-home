extends SceneTree
func _initialize():run.call_deferred()
func run():
	var h = load('res://assets/homestead.glb').instantiate()
	root.add_child(h)
	for n in h.find_children('*','Node3D',true,false):
		if not n is MeshInstance3D: continue
		if not ['chair','basket','stool','mug','Framed','television','井泵_铁','菜刀','榆木砧板','Coffin_body','bicycle','lamp','Frame','Bolt','Gate','窗','Window','TV_','镜','Glass','玻璃','Radio_CS','门'].any(func(s):return s.to_lower() in n.name.to_lower()):continue
		print(n.name,' at ',n.global_position,' ',n.global_transform * n.get_aabb(),' parent ',n.get_parent().name)
	quit()

