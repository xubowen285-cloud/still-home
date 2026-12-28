extends SceneTree
func _initialize():
	var obj=load('res://assets/hero.glb').instantiate()
	var sk=obj.find_children('*','Skeleton3D',true,false)[0]
	for k in ['head','hand.R','arm.R','forearm.R','finger3-2.R']:
		print(k,sk.get_bone_global_rest(sk.find_bone(k)).origin)
	for k in ['hero_eyes','hero_hands','hero_face_neck']:
		print(k,obj.find_child(k,true,false).mesh.get_aabb())
	obj.free()
	quit()
