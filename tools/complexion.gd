extends SceneTree
func _initialize():
	call_deferred('shoot')
func shoot():
	var g=load('res://main.tscn').instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.hud.hide()
	g.cam.global_position=Vector3(-2.43,1.69,3.35)
	g.cam.look_at(Vector3(-3.00,1.45,2.31))
	g.cam.fov=30
	g.cast.greet()
	for k in 132:await process_frame
	g.cast.set_process(false)
	var mat=g.cast.face.get_active_material(0)
	var sheet=Image.create(1200,800,false,Image.FORMAT_RGB8)
	var sources=[]
	for n in g.light.get_children():
		if n is Light3D and n.shadow_enabled:sources.append(n)
	for i in 6:
		if i==1:g.light.env.ssao_enabled=false
		if i==2:
			for n in sources:n.shadow_enabled=false
		if i==3:mat.normal_enabled=false
		if i==4:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if i==5:
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.normal_enabled=true
			g.light.env.ssao_enabled=true
			for n in sources:n.shadow_enabled=true
			g.light.light(Vector3(-2.74,1.64,2.92),'fff3db',.14,1.15)
		for k in 7:await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		if i==0:img.save_jpg(ProjectSettings.globalize_path('res://../qa/full.jpg'),.94)
		sheet.blit_rect(img,Rect2i(img.get_width()/2-200,img.get_height()/2-200,400,400),Vector2i(i%3*400,i/3*400))
	sheet.save_jpg(ProjectSettings.globalize_path('res://../qa/complexion.jpg'),.95)
	quit()

