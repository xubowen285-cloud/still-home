extends SceneTree
# Reproduce the lighting review with --fixed-fps 30, using the playable scene.
func _initialize():
	call_deferred('shoot')
func shoot():
	var g=load('res://main.tscn').instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.hud.hide()
	g.active=true
	g.gate_open=true
	g.leaf_l.rotation.y=PI*.495
	g.leaf_r.rotation.y=-PI*.495
	g.light.brightness=1.
	for i in 384:
		var cam=g.cam
		if i<108:
			var u=float(i)/108.
			cam.global_position=Vector3(.18-.38*u,1.623,6.84-2.38*u)
			cam.look_at(Vector3(-.12-1.55*u*u,1.32,.14))
			cam.fov=61
		else:
			var u=smoothstep(0.,270.,float(i-108))
			cam.global_position=Vector3(-2.21-.25*u,1.645,3.62-.38*u)
			cam.look_at(Vector3(-3.14+.1*u,1.249+.087*u,2.05+.16*u))
			cam.fov=49.-10.*u
		if i==174:g.cast.greet()
		if g.sound.loaded:
			g.sound.portal('gate',1.)
			g.sound.space(cam.global_position,i>174,1./30.)
		await process_frame
		if i in [64,141,275,347]:
			await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			img.save_jpg(ProjectSettings.globalize_path('res://../qa/shot%d.jpg'%i),.97)
			img.resize(900,506,Image.INTERPOLATE_LANCZOS)
			img.save_jpg(ProjectSettings.globalize_path('res://../qa/s_shot%d.jpg'%i),.95)
	quit()
