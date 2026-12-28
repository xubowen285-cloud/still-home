extends "res://tour.gd"

# Run the project's actual performance logic on the authoring GLBs in a separate world.
func _ready() -> void:
	get_window().position = Vector2i(-30000,-30000)
	models = ProjectSettings.globalize_path("res://../models").simplify_path()
	qa = models.path_join("../qa/chapter").simplify_path()
	var absolute_shapes := "--absolute-shapes" in OS.get_cmdline_user_args()
	if absolute_shapes: qa = qa.path_join("absolute")
	DirAccess.make_dir_recursive_absolute(qa)
	viewport.size = Vector2i(1440,900)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d = true
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.positional_shadow_atlas_size = 2048
	add_child(viewport)
	camera.near = .02
	camera.far = 100
	viewport.add_child(camera)
	camera.current = true
	lighting()
	lamp(Vector3(-2.528,-3.136,1.788),Color("ffecd9"),2.13,Vector3(.45,.38,.77))
	lamp(Vector3(-3.69,-2.665,1.947),Color("ffb375"),2.44,Vector3(.32,.56,.42))
	lamp(Vector3(-2.672,-1.676,1.587),Color("dbebff"),1.6,Vector3(.24,.17,.17))
	env.ssao_light_affect = .14
	env.ssao_radius = .23
	change_light(2)
	var home := load_model("homestead")
	var actor := load_model("grandma")
	viewport.remove_child(actor)
	var performance := GDScript.new()
	var src := ProjectSettings.globalize_path("res://../../game/grandma.gd").simplify_path()
	if not FileAccess.file_exists(src):
		src = ProjectSettings.globalize_path("res://../../../game/grandma.gd").simplify_path()
	var txt := FileAccess.get_file_as_string(src)
	# Diagnostic only. Keep the project file and the default driver test unchanged.
	if absolute_shapes and txt.contains("Mesh.BLEND_SHAPE_MODE_RELATIVE"):
		txt = txt.replace("Mesh.BLEND_SHAPE_MODE_RELATIVE","Mesh.BLEND_SHAPE_MODE_NORMALIZED")
		txt = txt.replace("slot[Mesh.ARRAY_VERTEX] = offsets","for i in points.size(): offsets[i] += points[i]\n\t\tslot[Mesh.ARRAY_VERTEX] = offsets")
		txt = txt.replace("slot[Mesh.ARRAY_NORMAL] = normals","slot[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]")
		txt = txt.replace("slot[Mesh.ARRAY_TANGENT] = tangents","slot[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]")
	var load_expr := '(load("res://assets/grandma.glb") as PackedScene).instantiate()'
	if not txt.contains(load_expr):
		push_error("Check actor loader in grandma.gd")
		get_tree().quit(3)
		return
	performance.source_code = txt.replace(load_expr,'get_meta("actor_source") as Node3D')
	if performance.reload()!=OK:
		get_tree().quit(3)
		return
	var player = performance.new()
	player.set_meta("actor_source",actor)
	viewport.add_child(player)
	player.set_process(false)
	player.bind_kitchen(home)
	var results = {"script":FileAccess.get_sha256(src),"grandma":FileAccess.get_sha256(models+"/grandma.glb"),"homestead":FileAccess.get_sha256(models+"/homestead.glb"),"poses":{}}
	for name_ in ["chop","hand","reach","spin","bowl","smile","blink","speak"]:
		var target:=Vector3(-3.11,1.18,1.94)
		camera.position = Vector3(-1.80,1.55,3.58)
		camera.fov = 42
		match name_:
			"chop":
				camera.position=Vector3(-2.33,1.54,2.26)
				target=Vector3(-3.11,1.26,1.81)
			"hand":
				camera.position=Vector3(-2.46,1.46,1.97)
				target=Vector3(-3.09,1.014,1.56)
				camera.fov=27
			"reach":player.turn=1.13
			"spin":player.turn=2.1
			"bowl":player.turn=3.59
			_:
				camera.position=Vector3(-2.22,1.569,3.059)
				target=Vector3(-2.97,1.502,2.31)
				camera.fov=19
				player.turn=4.4
				if name_=="blink":player.blink_left=.146
				if name_=="speak":
					player.blink_left=0.0
					player.set_speaking(true)
					player.vowels=.43
					player.mouth=.91
		camera.look_at(target)
		player._update(.001)
		for i in 12:
			if i < 7:player._update(.0001)
			await RenderingServer.frame_post_draw
		shot_image(qa+"/"+name_+".jpg",.95)
		results.poses[name_]=[player.face.get_blend_shape_value(0),player.face.get_blend_shape_value(1),player.face.get_blend_shape_value(2)]
	var f:= FileAccess.open(qa+"/poses.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(results,"\t"))
	f.close()
	print("DONE chapter ",results)
	get_tree().quit(0)


