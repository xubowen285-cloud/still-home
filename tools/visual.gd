extends SceneTree
func _initialize():
	call_deferred('shoot')
func shoot():
	var scene := Node3D.new()
	root.add_child(scene)
	var h = load('res://assets/homestead.glb').instantiate()
	scene.add_child(h)
	print('children:',h.get_child_count())
	var light = load('res://lighting.gd').new()
	scene.add_child(light)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov=66.0
	var i=0
	for pair in [[Vector3(2.0,1.55,12.1),Vector3(-1.7,1.26,8.2)],[Vector3(0,1.6,6.3),Vector3(0,1.6,0)],[Vector3(0,1.74,-1.2),Vector3(0,1.52,-4.6)],[Vector3(-2.36,1.66,3.34),Vector3(-3.12,1.38,2.0)]]:
		cam.position = pair[0]
		cam.look_at(pair[1])
		for k in range(9): await process_frame
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		img.save_jpg(ProjectSettings.globalize_path('res://../qa/look%d.jpg'%i),.9)
		i+=1
	quit()
