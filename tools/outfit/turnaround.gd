extends SceneTree
# Costume turnaround under diffuse inspection lighting. The kitchen uses lighting.gd.
func _initialize():
	call_deferred('shoot')
func shoot():
	var world=Node3D.new()
	root.add_child(world)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('31373b')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('dbe7f2')
	env.ambient_light_energy=.48
	env.ssao_enabled=true
	env.ssao_radius=.15
	env.ssao_intensity=1.5
	var camera=Camera3D.new()
	world.add_child(camera)
	camera.environment=env
	camera.position=Vector3(0,1.09,6.4)
	camera.look_at(Vector3(0,.79,0))
	camera.fov=15.65
	for i in 2:
		var key=DirectionalLight3D.new()
		world.add_child(key)
		key.light_color=Color('ffebd6' if i==0 else 'c2ddeb')
		key.rotation_degrees=Vector3(-37,-29 if i==0 else 142,0)
		key.shadow_enabled=true
		key.shadow_blur=3.5
		key.light_energy=1.44 if i==0 else 1.75
	var deck=MeshInstance3D.new()
	world.add_child(deck)
	deck.mesh=PlaneMesh.new()
	deck.mesh.size=Vector2(12,9)
	deck.position.y=-.003
	deck.material_override=StandardMaterial3D.new()
	deck.material_override.albedo_color=Color('2a3033')
	deck.material_override.metallic_specular=.05
	for i in 3:
		var cast=load('res://grandma.gd').new()
		world.add_child(cast)
		cast.set_process(false)
		var actor=cast.actor
		load('res://wardrobe.gd').fit(actor)
		actor.reparent(world)
		cast.queue_free()
		actor.find_children('*','Skeleton3D',true,false)[0].reset_bone_poses()
		actor.position=Vector3((i-1)*.92,0,0)
		actor.rotation.y=[.16,-1.03,PI+.23][i]
	for j in 18:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_jpg(ProjectSettings.globalize_path('res://../qa/奶奶服装检查.jpg'),.97)
	img.resize(960,540,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path('res://../qa/wardrobe.jpg'),.95)
	quit()
