extends SceneTree
const Main=preload('res://main.tscn')
const Book=preload('res://night_book.gd')
const Pursuit=preload('village_pursuit.gd')
const Base=preload('res://secret_call.gd')
const SHOP=Vector3(8.5,0,34.55)
const REPAIR=Vector3(-10.4,0,18.9)
const BUS=Vector3(-4.94,0,53.65)
const WATCH=Vector3(0,0,53.65)
var g
var s
var fps:int
var out:String
var total=0
var errors=0
var label=''
var csv:FileAccess
var frame=0
var last=''
var prev:Vector3
var distance=0.
var max_delta=0.
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	total+=1
	if not ok:errors+=1
	print('PASS ' if ok else 'FAIL ',label,' ',msg)
func v(p:Vector3):return '%.3f,%.3f'%[p.x,p.z] if p.is_finite() else ','
func record():
	if not s:return
	frame+=1
	var step=prev.distance_to(s.feet);prev=s.feet;distance+=step;max_delta=maxf(max_delta,step)
	var vis=s.visible_player()
	var sig=str([s.mode,s.cue,s.remembered_site,vis,s.lead])
	if sig!=last or frame%maxi(1,roundi(fps*.1))==0:
		csv.store_line(','.join([label,str(frame),'%.3f'%s.elapsed,v(g.body.position),v(s.feet),s.mode,str(vis),v(s.sight),v(s.lead),s.cue,s.remembered_site,v(s.remembered_point),str(s.revisits),str(s.crouch),'%.3f'%distance]))
		last=sig
func key(k:int):
	var e=InputEventKey.new();e.keycode=k;e.pressed=true;g._input(e);e.pressed=false;g._input(e)
func wait(t:float):
	for i in ceili(t*fps):await process_frame
func until(pred:Callable,t:float):
	for i in ceili(t*fps):
		if pred.call():return true
		await process_frame
	return pred.call()
func aim(p:Vector3):
	var d=g.cam.global_position.direction_to(p);g.body.rotation.y=atan2(-d.x,-d.z);g.pitch=asin(d.y)
	await process_frame;await process_frame
func seed_case(name:String,player:Vector3,actor:Vector3,mode='search'):
	label=name;frame=0;last='';distance=0.;max_delta=0.;prev=actor
	g.test_motion=Vector2.ZERO;g.test_sprint=false;g.stride.reset();g.step_dist=0.
	g.place(player+Vector3.UP*.003,actor+Vector3.UP);g.calling=false;g.can_call=true;g.answered=false;g.greeted=true
	s=Pursuit.new();g.secret=s;s.begin(g);s.feet=actor;s.lead=actor;s.mode=mode;s.alert=mode!='home';s.next_round=999.
	s.facing=s._flat(player-actor).normalized();g.physics.stalk_set(actor)
func go(p:Vector3,fast=false):
	var t=g.elapsed;var start=g.body.position
	for i in 14*fps:
		var d=Vector2(p.x-g.body.position.x,p.z-g.body.position.z)
		var speed=Vector2(g.body.velocity.x,g.body.velocity.z).length()
		if d.length()<=maxf(.035,speed*speed/48.) or s.mode=='caught':break
		d=d.normalized();var local=g.body.basis.inverse()*Vector3(d.x,0,d.y)
		g.test_motion=Vector2(local.x,local.z).limit_length();g.test_sprint=fast
		await process_frame
	g.test_motion=Vector2.ZERO;g.test_sprint=false;await wait(.23)
	var err=s._flat(g.body.position-p).length()
	print('WALK ',label,' ',v(start),' -> ',v(g.body.position),' seconds=%.3f error=%.3f'%[g.elapsed-t,err])
	check(err<.15 and g.body.is_on_floor(),'reached '+v(p))
func route(tag:String,a:Vector3,b:Vector3):
	var path:PackedVector3Array=g.physics.stalk_route(a,b)
	var old=a;var length=0.;var clear=true
	for p in path:
		length+=old.distance_to(p)
		if not g.physics.stalk_clear(old+Vector3.UP*.45,p+Vector3.UP*.45):clear=false
		old=p
	print('ROUTE ',tag,' straight=%.3f actual=%.3f'%[a.distance_to(b),length],' path=',path)
	check(clear and not path.is_empty() and old.distance_to(b)<.12,tag+' clear segments and exact destination')
	return length
func access(name:String,points:Array,eye:Vector3,flank:Vector3):
	seed_case(name,points[0],Vector3(0,0,9.5),'home')
	var start=g.elapsed
	for p in points.slice(1):await go(p)
	check(s.cover_at(g.body.position)==name,'landmark bounds')
	var target=g.body.position
	s.feet=eye;s.facing=s._flat(target-eye).normalized();s.alert=true
	var high=s.visible_player();key(KEY_C);var low=s.visible_player()
	s.feet=flank;s.facing=s._flat(target-flank).normalized();var around=s.visible_player()
	print('HIDE ',name,' feet=',v(target),' seconds=%.3f'%(g.elapsed-start),' stand=',high,' crouch=',low,' flank=',around)
	check(high==(name=='shop') and not low and around,'same position sight controls')
	check(route(name,eye,points[-1])>eye.distance_to(points[-1])+.25,'pursuer must detour')
func memory():
	seed_case('memory',SHOP,Vector3(8.5,0,37.5),'chase')
	s._sense(1./60.);check(s.remembered_site=='shop','real visual fix stored')
	var seen=s.sight;key(KEY_C);check(not s.visible_player(),'crouch loses both rays')
	# Controlled split: a later visible point outside the counter, then the
	# player silently leaves. The next search must check only old evidence.
	g.place(Vector3(8.5,0,36.68),SHOP+Vector3.UP);s._sense(1./60.)
	check(s.sight.distance_to(g.body.position)<.01 and s.remembered_point==seen,'memory not overwritten by a road fix')
	g.place(Vector3(0,0,44),SHOP+Vector3.UP)
	var fresh=s.sight
	await wait(.5);check(s.mode=='lost' and s.lead==fresh,'lost uses latest unobstructed fix')
	check(await until(func():return s.revisits==1,5.),'secondary check after fresh evidence')
	check(s.cue=='memory' and s.lead.distance_to(seen)<.1,'revisit only the observed point')
	check(await until(func():return s.mode=='return',16.),'search terminates')
	print('MEMORY old=',v(seen),' latest=',v(fresh),' inspected=',v(s.feet),' revisits=',s.revisits,' walked=',distance)
	check(s.revisits==1 and s.feet.distance_to(seen)<.12 and s.escapes==1,'bounded revisit')
	s.elapsed+=66.;s._sense(1./60.);check(s.remembered_site=='','expiry')
	seed_case('far_memory',SHOP,Vector3(8.5,0,37.5),'chase');s._sense(1./60.)
	g.place(BUS,WATCH+Vector3.UP);s.feet=WATCH;s.mode='search';s.age=1.6;s.lead=WATCH
	s.tick(1./60.)
	check(s.revisits==0 and s.mode=='search' and s.lead==WATCH,'no distant memory shortcut')
	seed_case('door_memory',REPAIR,Vector3(-10.4,0,17.5),'chase')
	s._sense(1./60.);check(s.remembered_site=='repair','flank can witness door hiding spot')
	s.feet=Vector3(-9,0,18.9);s.facing=Vector3.LEFT;s.mode='search';s.lead=s.feet;s.age=1.6
	s.tick(1./60.);check(s.revisits==1 and s.lead.distance_to(REPAIR)<.05,'door memory takes verified route')
	s.noise(Vector3(-8.68,1.16,16.49),11.,'repair')
	check(s.cue=='repair' and s.lead.z>16.9 and s.lead.z<17.2,'bench noise cancels old search and approaches accessible lip')
	seed_case('retry',SHOP,Vector3(8.5,0,37.5),'chase');s._sense(1./60.);s._caught();s.age=.65;key(KEY_R)
	check(s.remembered_site=='' and s.retries==1 and not s.pending.is_finite(),'retry forgets')
func hearing():
	seed_case('hearing',BUS,WATCH)
	var old=s.lead
	s.noise(BUS,8.5,'run');check(s.lead==old,'4.94m muffled run rejected')
	s.noise(Vector3(-4.7,0,53.65),10.6,'stone')
	check(s.cue=='stone' and s.lead.distance_to(Vector3(-4.7,0,53.65))>.5,'muffled stone localizes corner only')
	print('LURE muffled=',v(s.lead))
	old=s.lead;s.noise(Vector3(.3,0,54),2.55,'step');check(s.lead==old,'brief stone priority')
	check(not s._reachable(Vector3(9,0,16),24.).is_finite(),'sealed building inaccessible')
	seed_case('no_path',BUS,Vector3(4.4,0,16))
	s.noise(Vector3(9,0,16),10.6,'stone')
	check(s.mode=='search' and s.lead==s.feet,'unreachable sound never becomes a false arrival')
	seed_case('visible',Vector3(0,0,55),WATCH,'chase');s._sense(1./60.);old=s.sight
	s.noise(Vector3(2,0,51),10.6,'stone');check(s.lead==old and not s.pending.is_finite(),'visible target beats stone')
	g.place(BUS,WATCH+Vector3.UP);s._sense(1./60.);s.noise(Vector3(-4.94,0,48.9),10.6,'stone')
	check(s.pending.is_finite(),'stone held during grace')
	g.place(old,WATCH+Vector3.UP);s._sense(1./60.)
	check(not s.pending.is_finite() and s.lead==old,'reacquisition clears pending stone')
	for type in [Base,Pursuit]:
		var probe=type.new();probe.g=g;probe.feet=WATCH;probe.mode='chase';probe.alert=true;probe.sight=old;probe.lead=old
		g.place(BUS,WATCH+Vector3.UP);probe.facing=Vector3.LEFT
		for i in 25:probe._sense(1./60.)
		var impact=Vector3(-4.94,0,48.9);probe.noise(impact,10.6,'stone');probe._sense(1./60.)
		print('BOUNDARY ', 'module' if type==Pursuit else 'base',' frame=25 mode=',probe.mode,' lead=',v(probe.lead))
		if type==Pursuit:check(probe.mode=='inspect' and probe.lead.distance_to(impact)<.12,'accepted stone survives loss')
	seed_case('run_boundary',Vector3(0,0,54.5),WATCH,'chase')
	s._sense(1./60.);g.place(BUS,WATCH+Vector3.UP)
	for i in 25:s._sense(1./60.)
	s.noise(Vector3(1,0,54.5),8.5,'run');s._sense(1./60.)
	check(s.mode=='inspect' and s.lead.distance_to(Vector3(1,0,54.5))<.05,'frame 25 running cue retained')
func wall_hit():
	seed_case('wall_impact',BUS,WATCH)
	await wait(.2);await aim(WATCH+Vector3.UP*1.5);key(KEY_Q)
	check(s.lure_pos.x< -4.3 and s.lure_pos.x> -4.8,'physical throw hits near face')
	await wait(.4)
	print('LURE wall hit=',v(s.lure_pos),' approach=',v(s.lead))
	check(s.cue=='stone' and s.lead.distance_to(s.lure_pos)>.70,'wall strike cannot reveal far side')
func stone(throw_it:bool):
	seed_case('throw' if throw_it else 'quiet',BUS,WATCH)
	key(KEY_C);await wait(.33);await aim(Vector3(-4.94,0,48.9))
	var old=s.lead
	if throw_it:
		key(KEY_Q);var impact=s.lure_pos;key(KEY_Q)
		check(s.lure_pos==impact and s.signal_cooldown>11.9,'physical Q and cooldown')
	await wait(.2);check(s.lead==old and not s.visible_player(),'no cue before impact')
	await wait(.2)
	var goal=s.lead
	print('LURE ',label,' landing=',v(s.lure_pos),' goal=',v(goal),' mode=',s.mode)
	check((s.mode=='inspect' and goal.z<50.) if throw_it else s.mode=='search' and goal==old,'throw changes route only on impact')
	await go(Vector3(-4.94,0,54.75))
	check(s.lead==goal and not s.sight.is_finite() and s.remembered_site=='','silent relocation invisible')
	if throw_it:
		check(await until(func():return s.mode=='search',10.),'walk to real impact')
		check(s.feet.distance_to(goal)<.12 and distance>6.,'reached decoy, not player')
	else:check(distance<.01,'quiet control stays put')
	print('LURE ',label,' actor=',v(s.feet),' player=',v(g.body.position),' travel=%.3f'%distance)
	check(max_delta<2.65/fps+.01,'no teleport')
func cross():
	seed_case('cross',BUS,Vector3(0,0,47.7),'chase')
	# Observe the road, then break sight. No new sound is injected.
	g.place(Vector3(0,0,52.4),WATCH+Vector3.UP);s._sense(1./60.)
	var old=s.sight;g.place(BUS,WATCH+Vector3.UP);s.facing=Vector3.BACK
	check(not s.visible_player(),'shelter blocks road')
	await wait(.5);check(s.mode=='lost' and s.lead==old,'no unseen tracking across district')
	check(await until(func():return s.mode=='search',7.),'reach last road sighting')
	print('CROSS road to shelter last=',v(old),' actor=',v(s.feet),' player=',v(g.body.position),' travel=%.3f'%distance)
	check(s.feet.distance_to(old)<.1 and s.remembered_site=='','no knowledge behind wall')
func run():
	var args=OS.get_cmdline_user_args();fps=int(args[3]);out=ProjectSettings.globalize_path('res://../coordination/024/追逐/'+args[2]).simplify_path()
	if not '--night-test' in args or DisplayServer.get_name()!='headless' or not DirAccess.dir_exists_absolute(out):quit(3);return
	print('VERSION ',Engine.get_version_info().string,' fps=',fps,' physics=',Engine.physics_ticks_per_second)
	Book.test_path=out.path_join('night.cfg');set_meta('again',true);g=Main.instantiate();root.add_child(g);current_scene=g
	check(g.testing and g.book.path==Book.test_path and g.book.entry.is_empty(),'isolated book')
	csv=FileAccess.open(out.path_join('paths.csv'),FileAccess.WRITE)
	csv.store_line('case,frame,time,x,z,nx,nz,mode,visible,sight_x,sight_z,lead_x,lead_z,cue,memory,old_x,old_z,revisits,crouch,npc_travel')
	process_frame.connect(record);key(KEY_E);await wait(.2)
	await access('shop',[Vector3(0,0,39.5),Vector3(7.5,0,39.5),Vector3(7.5,0,36.5),Vector3(6.25,0,36.5),Vector3(6.25,0,34.55),SHOP],Vector3(8.5,0,37.5),Vector3(6.25,0,34.55))
	await access('repair',[Vector3(0,0,20.45),Vector3(-9,0,20.45),Vector3(-9,0,17.5),Vector3(-10.4,0,17.5),REPAIR],Vector3(-9,0,18.90),Vector3(-10.4,0,17.5))
	await access('shelter',[Vector3(0,0,50),Vector3(-4.94,0,50),BUS],WATCH,Vector3(-4.94,0,50))
	await access('shelter',[Vector3(0,0,56.1),Vector3(-4.94,0,56.1),BUS],WATCH,Vector3(-4.94,0,56.1))
	route('repair-shop',REPAIR,SHOP);route('shop-bus',SHOP,BUS)
	await memory();hearing();await wall_hit();await stone(false);await stone(true);await cross()
	check(not FileAccess.file_exists(Book.test_path),'no checkpoint pollution')
	csv.close();s=null;g.queue_free();await process_frame;await process_frame
	print('END checks=',total,' failures=',errors);quit(1 if errors else 0)
