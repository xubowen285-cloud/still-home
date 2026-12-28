extends SceneTree
# Derived from the project's audio/field/t05/meter.gd, now testing game/ directly.
const Mix = preload('res://sound.gd')
const BOARD=Vector3(-3.068,.942,1.55)
const PHONE=Vector3(.36,1.61,4.36)
var cam=Camera3D.new()
var a=Mix.new()
var cap=AudioEffectCapture.new()
var results={'checks':{},'locations':{},'failures':[]}
func _initialize():
	run.call_deferred()
func test(label,ok,value):
	results.checks[label]={'ok':ok,'observed':value}
	if not ok: results.failures.append(label)
func hold(seconds):
	await create_timer(seconds,true,false,true).timeout
func measure(key,pos,yaw=0.0,phone=false):
	cam.position=pos
	cam.rotation.y=deg_to_rad(yaw)
	await hold(.24)
	var path=a.route(pos,BOARD)
	cap.clear_buffer()
	var j=a.play_at(a.aliases.father if phone else 'chop',Vector3.ZERO if phone else BOARD,{'index':0,'db':-4,'local':phone,'group':'voice' if phone else 'fx'})
	var hz=a.slots[j].lp.cutoff_hz
	var timeout=Time.get_ticks_msec()+2600
	while cap.get_frames_available()<31680 and Time.get_ticks_msec()<timeout:
		await process_frame
	var data=cap.get_buffer(mini(31680,cap.get_frames_available()))
	var e=Vector2.ZERO
	var diff=0.0
	var last=Vector2.ZERO
	var m=0.0
	for v in data:
		e+=v*v
		diff+=(v-last).length_squared()
		last=v
		m=maxf(m,maxf(absf(v.x),absf(v.y)))
	var res={'room':a.room,'xyz':str(pos),'yaw':yaw,'lr_db':linear_to_db(sqrt(maxf(e.y,1e-20)/maxf(e.x,1e-20))),'rms_db':linear_to_db(maxf(1e-12,sqrt((e.x+e.y)/maxi(1,2*data.size())))),'peak':m,'cutoff':hz,'brightness':diff/maxf(.0000000001,e.x+e.y),'via':[] if phone else path.ids,'meters':0 if phone else path.meters,'wet':a.verb.wet,'frames':data.size()}
	results.locations[key]=res
	test('signal_'+key,m>0.00001 and m<1 and data.size()==31680,[m,data.size()])
	a.slots[j].player.stop()
	return res
func run():
	var baseline=AudioServer.bus_count
	root.add_child(cam);cam.current=true;cam.position=PHONE
	root.add_child(a);await hold(.4)
	test('single_router',a.loaded and a.yard!=null and a.fire!=null,[a.loaded,a.bank.size(),a.slots.size()])
	cap.buffer_length=3.0;AudioServer.add_bus_effect(0,cap)
	a.rng.seed=140312
	var req=['step_path','step_cement','step_wood','step_soil','wind','fire','chop','gate','dog','wood_tick','buzz','connect','dial','hangup',a.aliases.grandma,a.aliases.father,a.aliases.father2]
	test('warm',a.warm(req),req)
	var deadline=Time.get_ticks_msec()+2500
	while cap.get_frames_available()<4096 and Time.get_ticks_msec()<deadline:
		await process_frame
	a.level('amb',0)
	var gate=Vector3(0,1.61,9.12)
	var c=await measure('gate_closed',gate)
	var g=a.play('gate',-4,Vector3(0,1.32,8.11));a.space(gate,false,.69)
	var gap=a.doors.gate
	a.space(gate,false,.71)
	test('gate_motion',g!=null and gap>.42 and gap<.58 and a.doors.gate>.99,[gap,a.doors.gate])
	await hold(1.75)
	var o=await measure('gate_open',gate)
	test('gate_filter',o.rms_db>c.rms_db+4 and o.cutoff>c.cutoff*2 and o.brightness>c.brightness,[o.rms_db-c.rms_db,o.brightness/maxf(1e-12,c.brightness)])
	test('gate_repeat',a.play('gate',-4,Vector3(0,1.32,8.11))==null and a.doors.gate>.99,a.gate_elapsed)
	a.space(gate,false,.1)
	test('gate_stays_open_after_replay',a.doors.gate>.99,a.doors.gate)
	a.space(gate,false,1.4)
	var y=await measure('telephone_point',PHONE)
	var flip=await measure('turn_180',PHONE,180)
	test('flip',y.lr_db<-.5 and flip.lr_db>.5,[y.lr_db,flip.lr_db])
	var h=await measure('hall',Vector3(.25,1.79,-2.42),180)
	var k=await measure('kitchen',Vector3(-2.87,1.69,2.7))
	test('distance',k.rms_db>y.rms_db and y.rms_db>o.rms_db,[k.rms_db,y.rms_db,o.rms_db])
	test('room',h.wet>k.wet and k.wet>y.wet and h.via.size()==2,[h.wet,k.wet,y.wet,h.via])
	var w=Vector3(-1.55,1.61,1.96)
	var shut=await measure('window_closed',w,90)
	a.portal('small',1)
	var opened=await measure('window_open',w,90)
	test('window_changes_route',opened.via!=shut.via and opened.cutoff>shut.cutoff,[opened.via,shut.via,opened.cutoff-shut.cutoff])
	a.portal('small',0);a.portal('kitchenDoor',0)
	var wall=await measure('wall_test',w,90)
	test('wall',wall.rms_db<shut.rms_db-5 and wall.cutoff<shut.cutoff*.5,[wall.rms_db,shut.rms_db])
	a.portal('kitchenDoor',1)
	var p=await measure('father_front',PHONE,0,true)
	var q=await measure('father_turned',PHONE,180,true)
	test('handset_local',absf(p.lr_db)<.35 and absf(q.lr_db)<.35 and absf(p.rms_db-q.rms_db)<1.5 and p.cutoff==4200,[p.lr_db,q.lr_db,p.rms_db-q.rms_db])
	a.level('amb',1);a.space(PHONE,true,.02)
	var f=a.play('father');await hold(.36)
	var t=f.get_playback_position();var tau=a.elapsed
	paused=true;await hold(.37)
	test('tree_pause',absf(f.get_playback_position()-t)<.05 and absf(tau-a.elapsed)<.03,[t,f.get_playback_position(),tau,a.elapsed])
	paused=false;await hold(.25)
	test('tree_resume',f.get_playback_position()>t+.12,[t,f.get_playback_position()])
	a.set_paused(true)
	var saved=JSON.parse_string(JSON.stringify(a.snapshot()))
	var prior=f.get_playback_position();var b=a.restore(saved)
	await hold(.14);a.set_paused(false);await hold(.23)
	var fp=-1.0
	for s in a.slots:
		if s.spec.get('event','')=='c1.father':fp=s.player.get_playback_position()
	test('restore',b and fp>prior+.08 and fp<prior+.43 and a.yard!=null and a.fire!=null,[b,prior,fp])
	test('voice_once',a.play('father')==null,a.seen)
	test('no_extra_knock',a.play('chop2',-2,BOARD,.79)==null,a.seen)
	var collision=[]
	for id in ['step_cement','step_path','chop','step_wood','step_soil']:
		var last=-1;var used={}
		for i in 40:
			var z=a.play_at(id,BOARD)
			var choice=a.slots[z].spec.index;used[choice]=true
			if choice==last: collision.append(id)
			last=choice;a.slots[z].player.stop()
		test('variants_'+id,used.size()>=5,used.size())
	test('adjacent_repeat',collision.is_empty(),collision)
	# Previously tested exactly one insect while the restored parent was talking.
	# During a line we now require zero, then one (never two) after release.
	a.next_events.insect_l=0;a.next_events.insect_r=0;a.space(PHONE,false,.02)
	test('voice_protected',a.duck>.5 and not a.slots.any(func(s):return s.spec.get('id','')=='insect'),a.duck)
	await hold(2.65)
	a.next_events.insect_l=0;a.next_events.insect_r=0;a.space(PHONE,false,.02)
	await hold(.12);var count=0
	for s in a.slots:
		if s.spec.get('id','')=='insect':count+=1
	test('insect_no_stack',count==1,count)
	a.space(PHONE,true,.01);await hold(.35);var insect=[]
	for s in a.slots:
		if s.spec.get('id','')=='insect':insect.append([s.player.volume_db,s.player.stream.get_length()])
	results.insect_during_call=insect
	test('capture_clean',cap.get_discarded_frames()==0,cap.get_discarded_frames())
	a.queue_free();await hold(.13);test('cleanup',AudioServer.bus_count==baseline,[baseline,AudioServer.bus_count])
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	var file=FileAccess.open('res://../qa/声音专项/verified.json',FileAccess.WRITE);file.store_string(JSON.stringify(results));file.close();print(JSON.stringify(results.failures))
	quit(0 if results.failures.is_empty() else 1)


