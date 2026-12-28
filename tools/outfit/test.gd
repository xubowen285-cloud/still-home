extends SceneTree
func _initialize():
	call_deferred('showcase')
func showcase():
	var world=Node3D.new()
	root.add_child(world)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('686c71')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('ecf1ff')
	env.ambient_light_energy=.54
	var light=DirectionalLight3D.new()
	light.shadow_enabled=true
	world.add_child(light)
	light.rotation_degrees=Vector3(-32,40,0)
	light.light_energy=1.3
	var c=Camera3D.new()
	c.environment=env
	world.add_child(c)
	c.fov=42
	var g=load('res://assets/grandma.glb').instantiate()
	world.add_child(g)
	load('res://wardrobe.gd').fit(g)
	var idx=0
	for v in [Vector3(0.64,1.28,1.62),Vector3(-.72,1.6,-1.24),Vector3(.21,1.53,.7)]:
		c.position=v
		c.look_at(Vector3(0,1.03 if idx!=2 else 1.24,0.0))
		for j in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path('res://../tools/outfit/still%d.jpg'%idx),.94)
		idx+=1
	g.visible=false
	var rig=load('res://grandma.gd').new()
	world.add_child(rig)
	if not rig.actor.find_child('Work apron',true,false):load('res://wardrobe.gd').fit(rig.actor)
	rig.set_process(false)
	for v in [Vector3(-2.4,1.48,3.3),Vector3(-2.3,1.54,3.014), Vector3(-2.5,1.21,2.62)]:
		c.position=v
		c.look_at(Vector3(-3.105,1.14,2.053))
		if idx>=4:
			rig.turn=3.1
			rig._update(.016)
		for j in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path('res://../tools/outfit/still%d.jpg'%idx),.94)
		idx+=1
	quit()
