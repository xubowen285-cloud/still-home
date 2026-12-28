extends SceneTree
# Reuse shipping assets and chapter setup. Hold pose and world clocks for preset pairs.
var g
var out='res://../qa/天亮/画质/' if '--dawn' in OS.get_cmdline_user_args() else 'res://../qa/老宅/画质/'
var failures=[]
func _initialize():call_deferred('run')
func check(ok,label):
	if not ok:failures.append(label)
func frames(n):
	for i in n:await process_frame
func shot(id):
	await frames(4)
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.get_size()==Vector2i(1920,1080),id+' output')
	check(image.save_jpg(ProjectSettings.globalize_path(out+id+'.jpg'),.95)==OK,id+' write')
	image.resize(800,450,Image.INTERPOLATE_LANCZOS)
	image.save_jpg(ProjectSettings.globalize_path(out+id+'_s.jpg'),.94)
func tiers(id):
	paused=true
	var camera=g.cam.global_transform
	for quality in [2,1,0]:
		g.quality=quality;g.apply_quality()
		await shot(id+'_'+str(quality))
		check(g.cam.global_transform.is_equal_approx(camera),id+' viewpoint')
		check(is_equal_approx(root.scaling_3d_scale,1.),id+' scale')
	print('REVIEW ',id)
	paused=false
func run():
	var shader_dirs=ProjectSettings.globalize_path('user://shader_cache')
	var sandbox='StillHomeQA/graphics_%d_%d'%[OS.get_process_id(),Time.get_ticks_usec()]
	ProjectSettings.set_setting('application/config/custom_user_dir_name',sandbox)
	if not OS.get_user_data_dir().ends_with(sandbox) or DirAccess.dir_exists_absolute(OS.get_user_data_dir()):quit(4);return
	# The renderer prepared its shader directories before the test isolated user://.
	# Recreate the directory structure, without copying any preferences or cache files.
	for shader in DirAccess.get_directories_at(shader_dirs):
		for hash_dir in DirAccess.get_directories_at(shader_dirs.path_join(shader)):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path('user://shader_cache').path_join(shader).path_join(hash_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	g=load('res://main.tscn').instantiate();root.add_child(g)
	g.testing=true;g.book.readonly=true;g.set_process(false);g.set_physics_process(false);g.active=true;g.hud.hide()
	g.gate_open=true;g.leaf_l.rotation.y=PI*.495;g.leaf_r.rotation.y=-PI*.495
	g.cam.global_position=Vector3(.14,1.62,6.96);g.cam.look_at(Vector3(-.26,1.34,.19));g.cam.fov=66.
	await frames(8);await tiers('1_yard')
	g.cam.global_position=Vector3(-2.25,1.62,3.5);g.cam.look_at(Vector3(-3.25,1.19,1.99));g.cam.fov=62.
	await frames(4);await tiers('1_knife')
	g._enter(2);var p=g.part
	p.start_tv();p.tv_on=true;g.place(Vector3(-1.68,.19,-1.93),p.SCREEN)
	for mode in [false,true]:
		g.calm=mode;g.light.calm=mode
		for t in [.12,.32,.64,.88]:
			p.tick(t)
			var lum=p.screen.material_override.get_shader_parameter('luminance')
			check(is_equal_approx(p.tv_light.light_energy,.135*lum),'TV source')
			if mode:check(is_equal_approx(lum,1.),'calm')
			print('C2 TV calm=',mode,' screen=',lum,' spill=',p.tv_light.light_energy)
		if not mode:await tiers('2_tv')
		else:await shot('2_calm')
	g.calm=false;g.light.calm=false
	g._enter(3);g.place(Vector3(.61,.19,-1.57),Vector3(1.64,1.23,-3.78));await tiers('3_lid')
	g._enter(4);p=g.part;await tiers('4_glass')
	p.room.hide();g.light.show();g.house.show();g.incense.show();g.ambient=true;p.state='hall';g.place(Vector3(-1.51,.19,-2.08),p.TV);p._start()
	p.seconds=9.;p.paused=true;p.tick(.001)
	var still=p.tvglow.light_energy
	for i in 15:p.tick(.033);check(is_equal_approx(p.tvglow.light_energy,still),'C4 freeze')
	g.place(Vector3(-1.51,.19,-2.08),p.TV);await tiers('4_pause')
	p.rewind=true;p.tick(.23);g.place(Vector3(-1.51,.19,-2.08),p.TV);await shot('4_rewind')
	check(p.seconds<9.,'C4 rewound');p.rewind=false;p.seconds=19.45;p.tick(.001)
	check(is_equal_approx(p.tvglow.light_energy,.006),'C4 dark');g.place(Vector3(-1.51,.19,-2.08),p.TV);await shot('4_dark')
	print('C4 TV pause=',still,' dark=',p.tvglow.light_energy)
	g._enter(5);await tiers('5_bed')
	g._enter(6);await tiers('6_dawn')
	g.sound.stop_all();g.queue_free();await frames(8)
	print('PRESET REVIEW errors=',failures)
	quit(0 if failures.is_empty() else 2)
