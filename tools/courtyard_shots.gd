extends SceneTree
func _initialize():call_deferred('run')
func run():
	var g=load('res://main.tscn').instantiate()
	root.add_child(g)
	g.testing=true
	g.set_process(false)
	g.set_physics_process(false)
	g.active=true
	g.light.brightness=1.
	g.hud.hide()
	var tag=OS.get_cmdline_user_args()[0]
	for pair in [ ['lane', Vector3(.34,1.62,11.84),Vector3(-.28,1.42,8.21),65.], ['door', Vector3(.12,1.61,9.4),Vector3(-.11,1.46,8.15),66.], ['yard',Vector3(.14,1.62,6.96),Vector3(-.26,1.34,.19),66.],['west',Vector3(.28,1.61,4.68),Vector3(-2.08,1.32,2.92),62.], ['altar', Vector3(0.,1.61,-1.02),Vector3(0.,1.5,-4.3),62.],['knife',Vector3(-2.25,1.62,3.5),Vector3(-3.25,1.19,1.99),62.], ['soup',Vector3(-2.25,1.62,3.5),Vector3(-3.25,1.19,1.99),62.],['face',Vector3(-2.44,1.62,3.23),Vector3(-3.04,1.34,2.18),39.]]:
		if pair[0]=='yard':
			g.gate_open=true
			g.leaf_l.rotation.y=PI*.495
			g.leaf_r.rotation.y=-PI*.495
		g.cam.global_position=pair[1]
		g.cam.look_at(pair[2]);g.cam.fov=pair[3]
		if pair[0]=='soup':g.cast.greet()
		for i in (110 if pair[0]=='soup' else 15):await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		var path=ProjectSettings.globalize_path('res://../qa/老宅/'+tag+'_'+pair[0])
		img.save_jpg(path+'.jpg',.96)
		img.resize(900,506,Image.INTERPOLATE_LANCZOS)
		img.save_jpg(path+'_s.jpg',.95)
		print('SHOT ',pair[0])
	g.sound.stop_all();g.queue_free()
	for i in 5:await process_frame
	quit()
