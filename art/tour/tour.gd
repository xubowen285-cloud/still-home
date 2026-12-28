extends Node

const ROUTE := preload("res://route.gd").S
const FRAMES := 96
const FPS := 24
const W := 1920
const H := 1080
var viewport := SubViewport.new()
var camera := Camera3D.new()
var env := Environment.new()
var sun:DirectionalLight3D
var sky := ProceduralSkyMaterial.new()
var lamps := []
var candle_lamps: Array[OmniLight3D] = []
var period := -1
var granny: Node3D
var mode := "preview"
var output: String
var qa: String
var models: String
var only := ""
var no_actor := false

func _ready() -> void:
	get_window().position = Vector2i(-30000,-30000)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--mode="): mode = s.split("=")[1]
		if s.begins_with("--only="): only = s.split("=")[1]
		if s == "--no-actor": no_actor = true
	models = ProjectSettings.globalize_path("res://").path_join("../models").simplify_path()
	qa = models.path_join("../qa/tour").simplify_path()
	output = OS.get_environment("USERPROFILE").path_join(".cache/huijia-3d/frames")
	DirAccess.make_dir_recursive_absolute(qa)
	if mode == "record": DirAccess.make_dir_recursive_absolute(output)
	if mode not in ["preview","record","benchmark","sample","check"]:
		push_error("Unknown mode")
		get_tree().quit(2)
		return
	viewport.size = Vector2i(960,540) if mode == "preview" else Vector2i(W,H)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d = true
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.positional_shadow_atlas_size = 2048
	add_child(viewport)
	camera.near = .025
	camera.far = 149
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	viewport.add_child(camera)
	camera.current = true
	if mode in ["check","record","preview"]:
		if not validate_path():
			get_tree().quit(6)
			return
		if mode == "check":
			print("DONE check")
			get_tree().quit()
			return
	print("GPU ",RenderingServer.get_video_adapter_name()," ", RenderingServer.get_current_rendering_method()," ",mode," ",viewport.size)
	if not load_model("homestead"): return
	if not no_actor and FileAccess.file_exists(models.path_join("grandma.glb")):
		granny = load_model("grandma")
		if not granny: return
		granny.position = point(Vector3(.082,1.463,.18))
		granny.rotation.y = -1.73
		granny.hide()
	lighting()
	match mode:
		"benchmark": await benchmark()
		"record": await movie()
		_: await preview()
	print("DONE ",mode)
	get_tree().quit(0)

func load_model(key: String) -> Node3D:
	var file := models.path_join(key+".glb")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	var err := doc.append_from_file(file,state)
	if err != OK:
		push_error("Cannot load %s: %s" % [file,error_string(err)])
		get_tree().quit(3)
		return null
	var root := doc.generate_scene(state) as Node3D
	if not root:
		push_error("Missing root node in "+key)
		get_tree().quit(4)
		return null
	viewport.add_child(root)
	for n in root.find_children("*","MeshInstance3D",true,false):
		if n.name.begins_with("Icosphere") or n.name.begins_with("COL_"): n.hide()
		if not n.mesh: continue
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if m.resource_name == "H_screen":
					# Keep both figures legible even when the room itself falls into shadow.
					# Preserve the baked feed and let it provide most of the light on the glass.
					m.albedo_color = Color(.17,.17,.17)
					m.emission_energy_multiplier = .571
					m.roughness = .74
					m.metallic_specular = .085
	print("Loaded ",key," ",root.get_child_count()," children")
	return root

func point(p: Vector3) -> Vector3:
	return Vector3(p.x,p.z,-p.y)

func motion(u:float) -> float:
	return u - .68*sin(TAU*u)/TAU

func validate_path() -> bool:
	var path := models.path_join("collision.json")
	if not FileAccess.file_exists(path):
		push_warning("No collision.json, path checks skipped")
		return mode != "check"
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("boxes"):
		push_error("Could not read collision boxes")
		return false
	var entries := []
	var minimum := INF
	for i in ROUTE.size():
		var shot = ROUTE[i]
		var nearest := INF
		var label := ""
		var frame := -1
		for item in data.boxes:
			var p = item.min
			var q = item.max
			var low := Vector3(p[0],p[1],p[2])
			var high := Vector3(q[0],q[1],q[2])
			for j in FRAMES:
				var cam:Vector3 = shot[2].lerp(shot[3],motion(j/float(FRAMES-1)))
				var gap := cam.distance_to(cam.clamp(low,high))
				if gap < nearest:
					nearest = gap
					label = item.name
					frame = i*FRAMES+j
		minimum = minf(minimum,nearest)
		entries.append({"section":shot[0],"near_box":label,"frame":frame,"gap_m":nearest})
	var report := {"frames":ROUTE.size()*FRAMES,"boxes":data.boxes.size(),"near_clip_m":camera.near,
		"min_camera_box_distance_m":minimum,"checks":entries,"collision_sha256":FileAccess.get_sha256(path)}
	var audit := FileAccess.open(qa.path_join("route.json"),FileAccess.WRITE)
	audit.store_string(JSON.stringify(report,"\t"))
	print("Min. camera origin clearance ",snappedf(minimum,.0001)," m across ",entries.size()*FRAMES," frames")
	if minimum <= camera.near:
		push_error("Camera path enters a collider. See route.json.")
		return false
	return true

func lamp(p:Vector3, rgb:Color, reach:float, energies:Vector3, shadows:=false) -> void:
	var l := OmniLight3D.new()
	l.position = point(p)
	l.light_color = rgb
	l.omni_range = reach
	l.omni_attenuation = 1.53
	l.shadow_enabled = shadows
	l.shadow_bias = .026
	l.shadow_normal_bias = .5
	viewport.add_child(l)
	lamps.append([l,energies])

func lighting() -> void:
	sun = DirectionalLight3D.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.2
	env.ssao_enabled = true
	env.ssao_radius = .405
	env.ssao_intensity = 2.3
	env.ssao_power = 1.6
	env.ssao_light_affect = .53
	env.glow_enabled = true
	env.glow_intensity = .48
	env.glow_bloom = .026
	env.fog_enabled = true
	env.fog_sun_scatter = .02
	env.fog_density = .003
	env.fog_height_density = 0
	camera.environment = env
	viewport.add_child(sun)
	sun.shadow_enabled = true
	sun.shadow_bias = .028
	sun.shadow_normal_bias = .75
	sun.directional_shadow_max_distance = 34
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# Day / dusk / night intensities. Blend the Blender area lights with nearby practicals.
	lamp(Vector3(-3.84,-9.57,4.31),Color("ffc486"),6,Vector3(0,.58,1.37))
	lamp(Vector3(0,-4.62,4.82),Color("b8dcff"),7,Vector3(2.3,1.6,.35))
	lamp(Vector3(-1.3,-5.62,2.604),Color("d4dcff"),4,Vector3(.52,.67,.19))
	lamp(Vector3(2.36,-4.72,2.87),Color("d9e4ff"),4,Vector3(.76,.6,.12))
	lamp(Vector3(2.18,-2.25,1.79),Color("ffdab7"),2.44,Vector3(.48,.53,.045))
	lamp(Vector3(-2.65,-6.47,1.92),Color("fff3d8"),2.63,Vector3(.83,.47,.017))
	lamp(Vector3(-1.33,-10.54,3.71),Color("ffbe76"),6,Vector3(1.1,2.1,1.18))
	lamp(Vector3(0,-.644,2.41),Color("ffb465"),4,Vector3(.51,.81,.71),true)
	lamp(Vector3(.56,1.65,2.338),Color("ffcc92"),4,Vector3(2.15,1.74,.104),true)
	lamp(Vector3(-.49,.41,1.61),Color("cbddff"),3.6,Vector3(1.42,.84,.098))
	lamp(Vector3(-2.87,2.2,1.26),Color("96caff"),2.65,Vector3(.074,.16,.33))
	lamp(Vector3(-.7494,2.07,1.576),Color("afd4f8"),1.9,Vector3(0,0,.227))
	# A narrow edge of moonlight separates the grey coat and hair from the plaster.
	lamp(Vector3(.621,1.084,1.86),Color("8499bb"),1.26,Vector3(0,0,.18))
	for j in [-1,1]:
		lamp(Vector3(.59*j,4.138,1.64),Color("ffad5b"),2.22,Vector3(.17,.19,.229))
		candle_lamps.append(lamps[-1][0])
	lamp(Vector3(.32,3.98,1.253),Color("ffb25e"),1.12,Vector3(.092,.095,.074))
	lamp(Vector3(2.077,3.12,1.75),Color("d6d2ec"),1.94,Vector3(.16,.12,.18))
	lamp(Vector3(1.996,2.98,.952),Color("ffca8e"),1.47,Vector3(.09,.068,.105))
	lamp(Vector3(-2.684,3.716,1.9),Color("ffce97"),1.82,Vector3(.33,.31,.039))
	lamp(Vector3(-3.46,-2.79,2.131),Color("ffd9a3"),3.6,Vector3(1.82,1.61,.19),true)
	lamp(Vector3(-2.179,-3.21,1.431),Color("c4ddff"),2.93,Vector3(.73,.51,.037))
	lamp(Vector3(-3.73,-2.93,.445),Color("ff7429"),1.6,Vector3(.23,.26,.14))

func change_light(k:int) -> void:
	period = k
	sun.position = point([Vector3(5,-6,8),Vector3(-7,-6,3.71),Vector3(5,-4,7)][k])
	sun.look_at(Vector3.ZERO)
	sun.light_color = [Color("ffefdb"),Color("ffac69"),Color("84b2e6")][k]
	sun.light_energy = [1.64,1.21,.286][k]
	env.ambient_light_color = [Color("dfeeff"),Color("cad9fa"),Color("91afc9")][k]
	env.ambient_light_energy = [.421,.327,.066][k]
	env.tonemap_exposure = [.965,1.047,1.122][k]
	env.glow_bloom = .012 if k == 2 else .026
	sky.sky_top_color = [Color("7196b6"),Color("586583"),Color("050c17")][k]
	sky.sky_horizon_color = [Color("c5ced6"),Color("df9c74"),Color("12263b")][k]
	sky.ground_horizon_color = sky.sky_horizon_color
	env.fog_light_color = sky.sky_horizon_color
	env.fog_density = [.005,.006,.008][k]
	for line in lamps:
		line[0].light_energy = line[1][k]

func pose(index:int,u:float) -> void:
	var s = ROUTE[index]
	if period != s[1]: change_light(s[1])
	if granny: granny.visible = index == ROUTE.size()-1
	if period == 2:
		var seconds := (float(index) + u) * 4.0
		for j in candle_lamps.size():
			# The flames vary independently and gently. Use shot time for repeatable recording.
			var phase := seconds + float(j)*1.71
			candle_lamps[j].light_energy = .229 + .009*sin(7.21*phase) + .005*sin(13.81*phase)
	var t := motion(u)
	camera.position = point(s[2].lerp(s[3],t))
	camera.look_at(point(s[4].lerp(s[5],t)))
	camera.fov = rad_to_deg(2.*atan(18./s[6]))

func shot_image(path:String,quality:float) -> void:
	var img := viewport.get_texture().get_image()
	var err := img.save_jpg(path,quality)
	if err != OK:
		push_error("Cannot write %s: %s" % [path,error_string(err)])
		get_tree().quit(5)

func preview() -> void:
	for i in ROUTE.size():
		if not only.is_empty() and ROUTE[i][0] not in only.split(","): continue
		for j in 3:
			pose(i,j*.5)
			for wait in 3: await RenderingServer.frame_post_draw
			shot_image(qa.path_join("%02d_%s_%d.jpg"%[i+1,ROUTE[i][0],j]),.94)
		print("Preview ",i+1," ",ROUTE[i][0])

func movie() -> void:
	var scene_hash := FileAccess.get_sha256(models.path_join("homestead.glb"))
	var actor_hash := FileAccess.get_sha256(models.path_join("grandma.glb")) if granny else ""
	for i in ROUTE.size():
		pose(i,0)
		for wait in 4: await RenderingServer.frame_post_draw
		for j in FRAMES:
			pose(i,j/float(FRAMES-1))
			await RenderingServer.frame_post_draw
			shot_image(output.path_join("%05d.jpg"%(i*FRAMES+j)),.974)
		print("Frames ",(i+1)*FRAMES,"/",ROUTE.size()*FRAMES)
	var log_file := FileAccess.open(qa.path_join("record.json"),FileAccess.WRITE)
	log_file.store_string(JSON.stringify({"frames":FRAMES*ROUTE.size(),"fps":FPS,"homestead_sha256":scene_hash,
		"grandma_sha256":actor_hash,"gpu":RenderingServer.get_video_adapter_name(),"godot":Engine.get_version_info().string,
		"date_utc": Time.get_datetime_string_from_system(true)}, "\t"))

func benchmark() -> void:
	for i in ROUTE.size():
		pose(i,.5)
		for wait in 5: await RenderingServer.frame_post_draw
	pose(0,0)
	for wait in 90: await RenderingServer.frame_post_draw
	var times := PackedFloat64Array()
	var intervals := PackedFloat64Array()
	var counts := PackedInt32Array()
	counts.resize(ROUTE.size())
	intervals.resize(ROUTE.size())
	var start := Time.get_ticks_usec()
	var last := start
	while last-start < 96_000_000:
		var elapsed := (last-start)*.000001
		var i := floori(elapsed*.25)
		pose(i,elapsed*.25-i)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.push_back((now-last)*.001)
		intervals[i] += (now-last)*.000001
		counts[i] += 1
		last = now
	var seconds := (last-start)*.000001
	var sections := {}
	for i in ROUTE.size():
		sections[ROUTE[i][0]] = snappedf(counts[i]/maxf(.001,intervals[i]),.01)
	var raw := FileAccess.open(qa.path_join("frametimes.csv"),FileAccess.WRITE)
	raw.store_line("frame,elapsed_ms,frame_ms")
	var stamp := 0.0
	for i in times.size():
		stamp += times[i]
		raw.store_line("%d,%.3f,%.3f" % [i,stamp,times[i]])
	raw.close()
	times.sort()
	var bottom := maxi(1,ceili(times.size()*.01))
	var tail_sum := 0.0
	for j in bottom: tail_sum += times[-1-j]
	var report := {
		"godot": Engine.get_version_info().string, "gpu":RenderingServer.get_video_adapter_name(),
		"renderer":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),
		"cpu": OS.get_processor_name(), "environment": "Standalone SubViewport, realtime, no frame readback or recording, warmed all 24 shots",
		"resolution": [viewport.size.x,viewport.size.y], "vsync":DisplayServer.window_get_vsync_mode(),
		"msaa":2,"fxaa":true,"ssao":true,"glow":true,"sun_shadow":4096,
		"grandma":granny != null,"measured_seconds":seconds,"frames":times.size(),
		"average_fps":snappedf(times.size()/seconds,.01),"p99_ms":times[floori(times.size()*.99)],
		"one_percent_low_fps":snappedf(1000.*bottom/tail_sum,.01),
		"p95_ms":times[floori(times.size()*.95)],"frame_max_ms":times[-1],"per_shot_fps": sections,
		"homestead_sha256":FileAccess.get_sha256(models.path_join("homestead.glb")),
		"grandma_sha256":FileAccess.get_sha256(models.path_join("grandma.glb")) if granny else "",
		"measured_utc":Time.get_datetime_string_from_system(true)
	}
	var log_file := FileAccess.open(qa.path_join("performance.json"),FileAccess.WRITE)
	log_file.store_string(JSON.stringify(report,"\t"))
	print(JSON.stringify(report))
