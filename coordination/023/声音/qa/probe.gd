extends SceneTree

var failed := []
var evidence := {}

func test(key:String, ok:bool, info:Variant=true):
	evidence[key]=info if ok else false
	if not ok:failed.append(key)

func _initialize():
	run.call_deferred()

func run():
	var scene:=Node3D.new()
	root.add_child(scene)
	var cam:=Camera3D.new()
	scene.add_child(cam)
	cam.current=true
	var v=preload("res://village_sound.gd").new()
	var mixer=preload("res://home_audio.gd").new()
	scene.add_child(mixer)
	test("mixer_boot",mixer.setup(cam,"res://mix/generated/"))
	mixer.enter("c1")
	var names:Array=[]
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://manifest_patch.json"))
	var decoded:=0
	for key in data.clips:
		names.append(key)
		for index in data.clips[key].size():
			var wav:AudioStreamWAV=mixer.load_clip(key,index)
			if wav and wav.mix_rate==48000 and not wav.stereo and wav.get_length()>.1 and wav.format==AudioStreamWAV.FORMAT_16_BITS:decoded+=1
	test("fx_decode",decoded==31,decoded)
	test("fx_warm",mixer.warm(names))
	var variants:={}
	var repeat:=0
	var missing:=0
	for key in names:
		var last:=-1
		var selected:={}
		for i in 120:
			var id:int=mixer.play_at(key,Vector3(.8,.09,3.6))
			if id<0:
				missing+=1
				continue
			var chosen:int=mixer.previous[key]
			selected[chosen]=true
			if chosen==last:repeat+=1
			last=chosen
			mixer._drop(mixer.slots[id])
		variants[key]=selected.size()
		test("pick_"+key,selected.size()==data.clips[key].size(),selected.size())
	test("fx_missing",missing==0,missing)
	test("fx_repeats",repeat==0,repeat)
	v.bus=mixer.buses.amb
	v.build(scene)
	v.build(scene)
	test("build_twice",v._group.get_child_count()==9 and v._beds.size()==8)
	test("dog_count",v._barks.size()==5,v._barks.size())
	var valid:=0
	for p in v._beds:
		if p.stream and p.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and p.bus==mixer.buses.amb:valid+=1
	test("beds_loops_and_bus",valid==8,valid)
	var start:=Vector3(0,1.56,55)
	cam.position=start
	v._rng.seed=907
	v._wait=.6
	for i in 60:v.update(start,1./60.,1.)
	await process_frame
	await create_timer(.16).timeout
	test("entrance_dog",v._dog.playing and v._dog.get_playback_position()>0.,v._dog.get_playback_position())
	var at_gate:=Vector3(0,1.6,8.12)
	var side:=Vector3(6,1.6,1.4)
	var metrics:={}
	var max_sources:=0
	for loc in [start,Vector3(-3.,1.6,34.),Vector3(-40,1.6,30),Vector3(40,1.6,30),side,at_gate,Vector3(0,1.6,4)]:
		cam.position=loc
		for i in 180:v.update(loc,1./60.,1.)
		await process_frame
		await create_timer(.06).timeout
		var active:=0
		for p in v._beds:
			if p.playing and p.volume_db>-72.:active+=1
		metrics[str(loc)]=[snappedf(v._amount,.001),active]
		test("activity_"+str(loc),active>0 if v.edge(loc)>0 else active==0,active)
		max_sources=maxi(active,max_sources)
	test("spatial_zones",v.edge(start)==1. and v.edge(at_gate)==0. and v.edge(side)>0. and v.edge(side)<.5,metrics)
	for i in 60:v.update(start,1./60.,1.)
	var p0:float=v._beds[0].volume_db
	v.update(start,.01,.5)
	test("volume_half",absf(v._beds[0].volume_db-p0+6.02)<.08,v._beds[0].volume_db-p0)
	v.update(start,.016,0.)
	var inaudible:=true
	for p in v._beds:
		if p.playing and p.volume_db>-90:inaudible=false
	test("volume_zero",inaudible and v._dog.volume_db<=-90.)
	var old_age:float=v._age
	paused=true
	v.update(start,.1,1.)
	test("pause",v._age==old_age and not v._group.can_process())
	paused=false
	var start_us:=Time.get_ticks_usec()
	var original_nodes:int=v._group.get_child_count()
	for i in 36000:
		v.update(Vector3(38.*sin(i*.0011),1.43,30.+25.*cos(i*.001)),1./60.,.85)
	test("sim_36000_updates",v._group.get_child_count()==original_nodes,{"elapsed_us":Time.get_ticks_usec()-start_us,"max_beds_at_probes":max_sources,"nodes":original_nodes})
	v.clear()
	await process_frame
	v.build(scene)
	test("rebuild",v._beds.size()==8 and v._barks.size()==5 and v._age==0.)
	v.clear()
	scene.queue_free()
	await process_frame
	test("release",not is_instance_valid(scene) and v._beds.is_empty())
	var output=FileAccess.open("res://report.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"driver":AudioServer.get_driver_name(),"checks":evidence,"failed":failed}, "  "))
	output.close()
	print("T023 ",evidence.size()," checks failed=",failed)
	quit(0 if failed.is_empty() else 1)
