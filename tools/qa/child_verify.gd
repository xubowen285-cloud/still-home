extends SceneTree
var g
var out:='res://../qa/童年专项/'
var failures:=[]
func _initialize():call_deferred('run')
func check(ok,label):
	if not ok:failures.append(label)
func sample(f):
	var c=f.child
	return [c.hand.transform,c.elbow,c.shirt.position,c.head.transform,c.hand.get_blend_shape_value(0),f.other.transform,f.other.visible,f.camera.transform]
func skin_distance(f,adult:PackedVector3Array,idle:PackedVector3Array)->float:
	# Sample both skins close to the support point. This is a vertex distance
	# (an upper bound on the surface gap), not a penetration-depth test.
	var c=f.child
	var best:=INF
	var near:=PackedVector3Array()
	for pt in adult:
		if pt.distance_squared_to(c.support_local)<.025*.025:
			near.append(f.other.transform*pt)
	for i in idle.size():
		var pt:Vector3=c.hand.transform*idle[i]
		if pt.distance_squared_to(c.support_point)<.025*.025:
			for v in near:best=minf(best,pt.distance_squared_to(v))
	# The bake script checks a 0.25 mm bound on finger blend influence here.
	return sqrt(best)+.00025
func run():
	var dirs=ProjectSettings.globalize_path('user://shader_cache')
	var sandbox='StillHomeQA/child_%d_%d'%[OS.get_process_id(),Time.get_ticks_usec()]
	ProjectSettings.set_setting('application/config/custom_user_dir_name',sandbox)
	if not OS.get_user_data_dir().ends_with(sandbox) or DirAccess.dir_exists_absolute(OS.get_user_data_dir()):quit(4);return
	if DirAccess.dir_exists_absolute(dirs):
		for shader in DirAccess.get_directories_at(dirs):
			for hash_dir in DirAccess.get_directories_at(dirs.path_join(shader)):
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path('user://shader_cache').path_join(shader).path_join(hash_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	g=load('res://main.tscn').instantiate();root.add_child(g)
	g.testing=true;g.book.readonly=true;g.set_process(false);g.set_physics_process(false);g.active=true;g.hud.hide()
	g._enter(4);var p=g.part
	p.room.hide();g.light.show();g.house.show();g.incense.show();g.ambient=true;p.state='hall';g.place(Vector3(-1.51,.19,-2.08),p.TV);p._start()
	var f=p.film
	if not f or not f.other:quit(5);return
	var c=f.child
	var poses=[]
	var err:=0.
	var gap:=0.
	var jolt:=0.
	var last=Vector3.ZERO
	var total:=0
	var sleeve_gap:=0.
	var marker:=0.
	var wrist_step:=0.
	var last_wrist=Vector3.ZERO
	var adult=f.other.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var idle=c.hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(488):
		var t=i/25.
		f.seek(t,false)
		poses.append(sample(f))
		err=maxf(err,absf(c.elbow.distance_to(c.shoulder)-c.UPPER))
		err=maxf(err,absf(c.hand.position.distance_to(c.elbow)-c.FORE))
		if t>=13.25 and t<=15.48:
			gap=maxf(gap,c.support_point.distance_to(f.other.transform*c.support_local))
			marker=maxf(marker,skin_distance(f,adult,idle))
			total+=1
		var cuff=c.arm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var center:=Vector3.ZERO
		for j in c.SI:center+=cuff[-1-j]/c.SI
		sleeve_gap=maxf(sleeve_gap,center.distance_to(c.hand.position+c.hand.basis.y*.024))
		if i>0:
			jolt=maxf(jolt,c.elbow.distance_to(last))
			wrist_step=maxf(wrist_step,f.other.position.distance_to(last_wrist))
		last=c.elbow
		last_wrist=f.other.position
	for i in range(487,-1,-1):
		f.seek(i/25.,true)
		check(sample(f)==poses[i],'reverse %d'%i)
	check(err<.00002,'arm stretch');check(gap<.00002,'palm contact');check(jolt<.04,'elbow snap')
	check(sleeve_gap<.001,'loose cuff');check(marker<.005,'visible separation')
	check(c.hand.mesh.get_blend_shape_count()==1,'finger blend')
	print('skin vertex gap bound (mm) ',marker*1000,' cuff position error mm ',sleeve_gap*1000,' adult wrist max step mm ',wrist_step*1000)
	print('488 poses x 2 at 25 fps. arm error mm ',err*1000,' support marker gap mm ',gap*1000,' over ',total,' frames. max elbow step mm ',jolt*1000)
	print('adult palm marker ',c.support_local,' child wrist-to-tip ', -c.hand.mesh.get_aabb().position.y)
	p.paused=true;p.seconds=13.6;p.tick(.001)
	var still=sample(f)
	for i in 25:p.tick(.04);check(still==sample(f),'pause')
	if DisplayServer.get_name()!='headless':
		for t in [4.7,10.4,12.5,13.4,14.25,14.95,15.42,16.1,17.4,19.45]:
			p.seconds=t;p.tick(.001)
			for i in 4:await process_frame
			await RenderingServer.frame_post_draw
			var shot=f.get_texture().get_image()
			check(shot.save_png(ProjectSettings.globalize_path(out+'t%04d.png'%roundi(t*100)))==OK,'film capture')
			var image=root.get_texture().get_image()
			image.resize(1152,648,Image.INTERPOLATE_LANCZOS)
			check(image.save_jpg(ProjectSettings.globalize_path(out+'tv%04d.jpg'%roundi(t*100)),.95)==OK,'TV capture')
	print('failures ',failures.size(), ' ',failures.slice(0,5))
	p.cleanup()
	quit(0 if failures.is_empty() else 1)




