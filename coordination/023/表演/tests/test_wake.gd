extends SceneTree
var args:=OS.get_cmdline_user_args()
var dest:=args[0]+"/"
var route:=args[1]
var g
var room
var w
var n:=0
var timeline:=[]


var movie:=false
var origin_frame:=0
var span:=0.


var fatal:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,note:String):
	if fatal:return
	n+=1
	if ok:return
	fatal=true
	print("FAIL ",note," ",g.body.position," ",g.hud.hint)
	if w:print(w.phase," ",w.age," ",w.log_rows.slice(-5))
	quit(1)

func key(code,down=true):
	var ev=InputEventKey.new();ev.keycode=code;ev.pressed=down;g._input(ev)
func tap(code=KEY_E):key(code);key(code,false)
func wait(dt:float):await create_timer(dt,true).timeout
func look(at:Vector3):
	var v:Vector3=g.cam.global_position.direction_to(at)
	g.body.rotation.y=atan2(-v.x,-v.z);g.pitch=asin(v.y)
func move(at:Vector3,amount:=1.):
	var v:Vector3=at-g.body.position
	v.y=0
	var local:Vector3=g.body.basis.inverse()*v.normalized()
	g.test_motion=Vector2(local.x,local.z)*amount
func dist(at:Vector3)->float:
	var v:Vector3=at-g.body.position
	return Vector2(v.x,v.z).length()
func walk(at:Vector3):
	for i in 720:
		if dist(at)<.095:break
		move(at)
		await physics_frame
	g.test_motion=Vector2.ZERO
	await wait(.24)
	check(dist(at)<.19,'path '+str(at))
func mark(s:String):
	if movie:span=(Engine.get_frames_drawn()-origin_frame)/20.
	var line={"action":s,"at":str(g.body.position),"seconds":snappedf(span,.001),"step":room.step,"trace":g.trace.duplicate(true)}
	timeline.append(line);print(s," ",line.at," ",line.seconds)
func until_phase(value:String,limit:=12.):
	var start:float=w.clock
	while w.clock-start<limit and w.phase!=value and w.phase!='done':await physics_frame
	check(w.phase==value,'expected '+value)
func run():
	movie=route in ['baseline','visual','lookback']
	var timeout=create_timer(176.,true)
	timeout.timeout.connect(func():print('FAIL timeout');quit(4))
	g=load('res://main.tscn').instantiate()
	root.add_child(g);current_scene=g;g.testing=true
	g.book.open(true)
	if movie:
		g.quality=0;g.apply_quality();root.scaling_3d_scale=.62
		print('TEST rendering ',root.size,' scale ',root.scaling_3d_scale)
	await wait(1.35)
	g.start_from(3,{'suspicion':2,'hooked':true,'test_guard':'keep'})
	room=g.part
	await wait(1.12)
	for i in 5:
		check(room.step==i,'opening step')
		await walk(room.spot())
		look(room.target());await wait(.19)
		check(room.available(),'opening prompt '+str(i))
		if i==4:
			origin_frame=Engine.get_frames_drawn()
			mark('lid')
			key(KEY_E);await wait(.37);key(KEY_E,false);await wait(.52)
			check(room.step==4 and not g.trace.get('burn',false),'partial lid')
			key(KEY_E);await wait(1.69);key(KEY_E,false)
		else:tap()
		while room.step==i:await wait(.11)
	check(not g.trace.get('burn',false),'lid alone must not confirm')
	print('mark ',room.corpse.mark.global_position,' eyes ',room.granny.eyes)
	look(room.corpse.mark.global_position);await wait(.22)
	check(room.available(),'scar aim')
	mark('scar')
	tap()
	if route=='baseline':
		while room.step!=6:await wait(.1)
		await aim(room.FACE,.6);await walk(Vector3(.12,.19,-1.26));await walk(room.spot());await aim(room.target(),.25)
		check(room.available(),'baseline table');tap();await wait(2.6);mark('old question');finish();return
	w=room.escape
	check(w!=null and room.step==6 and g.trace.burn and not g.locked,'C303')
	if route.begins_with('detour'):await detour()
	else:await exercise()
	finish()
func finish():
	var view_count:=Engine.get_frames_drawn()-origin_frame if movie else 0
	var results={"route":route,"actions":timeline,"checks":n,"start_frame":origin_frame,"frames":view_count,"events":w.log_rows if w else []}
	var file=FileAccess.open(dest+route+'.json',FileAccess.WRITE)
	file.store_string(JSON.stringify(results,'\t'));file.close()
	if fatal:return
	print('PASS ',route,' checks=',n,' frames=',view_count)
	quit(0)
func aim(at:Vector3,seconds:float):
	var v:Vector3=g.cam.global_position.direction_to(at)
	var y:float=g.body.rotation.y
	var p:float=g.pitch
	var count:=maxi(1,roundi(60.*seconds))
	for i in count:
		var f:=smoothstep(0.,1.,float(i+1)/count)
		g.body.rotation.y=lerp_angle(y,atan2(-v.x,-v.z),f)
		g.pitch=lerpf(p,asin(v.y),f)
		await physics_frame
func count(kind:String,attempt:int)->int:
	var num:=0
	for row in w.log_rows:
		if row.kind==kind and row['try']==attempt:num+=1
	return num
func pause_and_resume():
	var stop:float=w.clock
	var where:Vector3=g.body.global_position
	var risk:float=w.risk
	tap(KEY_ESCAPE);await wait(.55)
	check(g.mode=='pause' and w.clock==stop and g.body.global_position==where and risk==w.risk,'pause')
	tap(KEY_ESCAPE);check(g.mode=='play','resume')
func fail_cross():
	move(Vector3(.12,.19,-1.26))
	await until_phase('caught',6.)
	mark('detected')
	check(g.locked and w.risk>=w.LIMIT and w.seen,'failed visually')
	var pose:Vector3=g.body.global_position
	tap(KEY_R);tap();check(w.phase=='caught' and g.body.global_position==pose,'too early')
	await wait(1.44)
	check(g.body.global_position==pose,'no walking while caught')
	var yaw:float=g.body.rotation.y
	var facts:Dictionary=g.trace.duplicate(true)
	var tried:int=w.retries
	tap(KEY_R);tap(KEY_R)
	check(w.phase=='recover' and w.retries==tried+1 and w.risk==0,'one R')
	check(g.body.global_position.distance_to(w.checkpoint.feet)<.01 and g.body.rotation.y==yaw,'restore behind black')
	check(g.trace==facts and g.trace.burn and not g.trace.has('key') and room.step==6,'story checkpoint')
	check(w._owned.is_empty() and room.lid.transform!=room.lid_rest,'no stale cue or lid reset')
	await until_phase('scar')
	check(not g.locked and not w.lead.is_finite() and not w.crouch,'safe retry')
	mark('retry')
func strategic_go(at:Vector3):
	for i in 1600:
		if dist(at)<.095 or w.phase in ['caught','done']:break
		if w.phase=='eat':move(at)
		else:g.test_motion=Vector2.ZERO
		await physics_frame
	g.test_motion=Vector2.ZERO
	check(dist(at)<.195 and w.phase!='caught','timed route '+str(at))
func exercise():
	var point:=Vector3(.12,.19,-1.26)
	var checkpoint:Dictionary=g.trace.duplicate(true)
	var yaw:float=g.body.rotation.y
	var angle:float=g.pitch
	for i in 20:tap()
	await wait(.28)
	check(not room.available() and room.step==6 and g.trace==checkpoint,'E spam')
	check(g.body.rotation.y==yaw and g.pitch==angle and not g.locked,'no forced turn')
	await until_phase('warn')
	await aim(room.FACE,.60)
	if not movie:await pause_and_resume()
	await fail_cross()
	if not movie:
		# Same foot contacts, with and without a glance. The original sightline stays open.
		await until_phase('eat')
		move(point)
		await until_phase('warn')
		g.test_motion=Vector2.ZERO
		await aim(room.FACE,.4)
		await until_phase('watch')
		await wait(.32)
		check(w._answer=='held' and count('withheld',1)==1 and count('reply_contact',1)==0,'saw the sticks, no reply')
		mark('look back')
		await fail_cross()
	await until_phase('eat')
	var trial:int=w.retries
	mark('cross')
	move(point)
	await until_phase('warn')
	g.test_motion=Vector2.ZERO
	await aim(room.FACE if route=='lookback' else Vector3(1.5,1.2,0),.42)
	await until_phase('watch')
	if not movie:await pause_and_resume()
	await wait(1.31)
	if route=='lookback':
		check(count('WAK023',trial)==1 and count('withheld',trial)==1 and count('reply_contact',trial)==0,'watched contact withheld')
		mark('withheld')
	else:
		check(count('WAK023',trial)==1 and count('reply_contact',trial)==2 and w._answer=='answered','two unobserved steps')
		mark('echo')
	await aim(room.FACE,.66)
	check(w.phase!='caught','stop on warning')
	await strategic_go(point)
	tap(KEY_C)
	await strategic_go(Vector3(-1.38,.18,-1.41))
	await wait(.52)
	check(w.crouch and g.head.position.y<.56,'lowered head')
	await until_phase('watch')
	await wait(.28)
	check(not w.seen and not w._clear(room.granny.eyes,g.cam.global_position),'table hides lowered head')
	var spot:Vector3=g.body.global_position
	mark('behind table')
	if not movie:
		var start:float=w.clock
		while w.clock-start<11.:
			tap();await wait(.31)
		check(room.escape!=null and w.phase!='caught' and not g.trace.has('key'),'hiding does not solve')
		await until_phase('eat')
		await until_phase('watch')
	tap(KEY_C);await wait(.57)
	check(w.seen and w._clear(room.granny.eyes,g.cam.global_position) and g.body.global_position.distance_to(spot)<.04,'same point exposed standing')
	await until_phase('done')
	check(room.escape==null and not g.locked and g.trace==checkpoint,'only survival, no key')
	mark('seat')
	for row in w.log_rows:
		if row.kind=='sound':check(row.slot>=0,'real mixer '+row.clip)
		if row.kind in ['reply_contact','meal_contact']:check(row.lift<=.011,'stick contact at bowl')
	check(count('WAK023',trial)==1,'no repeated echo')
	await aim(room.FACE,.4);await wait(.2)
	check(room.available(),'C304 reachable')
	tap();tap();await wait(.73)
	check(g.hud.sub.contains('你刚才去看我了') and not g.trace.has('key'),'original question before key')
	while room.step<7:await wait(.13)
	await aim(room.HAND,.28);await wait(.2)
	check(room.available(),'offer available')
	tap();await wait(.31)
	check(g.trace.key and g.trace.burn and g.trace.hooked and g.trace.test_guard=='keep','key preserved')
	mark('key')
	if movie:await wait(1.4)
	for i in 90:
		if g.chapter_id==4:break
		await wait(.12)
	check(g.chapter_id==4 and g.trace.key and not g.trace.has('replaced'),'next chapter no ending')
	check(g.book.entry.get('chapter')==4 and g.book.entry.state.key,'host saved fourth chapter')
	print('counts=',w.retries,' retries, ',w.log_rows.size(),' events')

func detour():
	var facts:Dictionary=g.trace.duplicate(true)
	await until_phase('watch')
	await wait(.34)
	check(w.seen and not w.sound_lead.is_finite(),'visible but quiet, no inferred sound')
	var route_out:=[Vector3(.1,.18,-1.24),Vector3(.02,0,1.65),Vector3(1.68,0,1.66),Vector3(1.68,.18,.57)]
	for finish_point in route_out:await strategic_go(finish_point)
	await until_phase('eat')
	await until_phase('watch')
	await wait(.34)
	var head:Vector3=g.cam.global_position
	var eye:Vector3=room.granny.eyes
	check(not w.seen and not w._clear(eye,head),'solid house wall')
	var foot:Vector3=g.body.position+Vector3.UP*.07
	var previous_lead:Vector3=w.sound_lead
	var before:int=w.log_rows.size()
	# A real mixer contact at this physical location, injected to compare acoustics in place.
	w.footstep();await wait(.16)
	var samples=w.log_rows.slice(before).filter(func(row):return row.kind=='step')
	check(eye.distance_to(foot)<4.55 and samples.size()==1 and samples[0].blocked and not samples[0].heard,'within range but occluded')
	check(w.sound_lead==previous_lead and w.risk==0.,'no hidden position leak')
	mark('behind exterior wall')
	await until_phase('eat')
	w.footstep();await wait(.62);w.footstep();await wait(.12)
	check(w._steps.is_empty(),'no echo sampling through wall')
	for i in [2,1,0]:await strategic_go(route_out[i])
	await strategic_go(Vector3(-1.38,.18,-1.31))
	await until_phase('done')
	check(g.trace==facts and w.retries==0 and not w.crouch,'standing route after reentry')
	await aim(room.FACE,.36);await wait(.21)
	check(room.available(),'reentry returned to C304')
	mark('standing route')
