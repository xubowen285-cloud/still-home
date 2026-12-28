extends SceneTree
const Main=preload('res://main.tscn')
const Book=preload('res://night_book.gd')
var g
var s
var stride
var out:String
var fps:int
var label:String
var log_file:FileAccess
var failures=0
var stage=''
var zero=0.
var prev=''
var previous_feet:Vector3
var previous_pos:Vector3
var meters=0.
var npc_meters=0.
var edge=false
var last_t=-1.
var active=false
var low=INF
var tune=0.
var braking=24. if FileAccess.get_file_as_string('res://main.gd').contains('24. if axis.is_zero_approx()') else 7.
var tuning_script:GDScript
var sight_changes=0
var lead_changes=0
var previous_sight=Vector3.INF
var previous_lead=Vector3.INF
var previous_visible=false
var previous_mode=''
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	print('PASS ' if ok else 'FAIL ',label,' ',msg)
	if not ok:failures+=1
func energy():return stride.stamina if stride else s.stamina if s else -1.
func vec(pos:Vector3):return '%.3f,%.3f'%[pos.x,pos.z]
func note(msg:String):
	print('MARK ',label,' ',msg,' t=%.3f p='%[g.elapsed-zero],vec(g.body.position),' energy=%.3f'%energy(),' npc='+vec(s.feet)+' '+s.mode if s else '')
func sample():
	if not active:return
	var p:Vector3=g.body.position
	var t:float=g.elapsed-zero
	meters+=Vector2(p.x-previous_pos.x,p.z-previous_pos.z).length();previous_pos=p
	var mode=s.mode if s else '-'
	var vis=s.visible_player() if s else false
	var npc:Vector3=s.feet if s else Vector3.ZERO
	if s:
		npc_meters+=npc.distance_to(previous_feet)
		if previous_feet.x<5. and npc.x>=5. and npc.z<8.3:
			edge=true;note('EAST_EXIT');check(npc.z>.59 and npc.z<1.91,'side doorway')
		if previous_feet.z<8.26 and npc.z>=8.26:
			note('STREET');check(g.gate_open or absf(npc.x)>5.,'no closed gate crossing')
		previous_feet=npc
	if s and previous_mode in ['lost','search','inspect'] and not previous_visible and s.alert:
		if previous_sight!=s.sight:sight_changes+=1;note('unseen sight changed')
		if previous_lead!=s.lead:lead_changes+=1;note('unseen lead changed sound='+s.last_source)
	if s:
		previous_sight=s.sight;previous_lead=s.lead;previous_visible=vis;previous_mode=mode
	var running=stride.sprint if stride else s.sprint if s else false
	var stamina=energy()
	if stamina>=0:low=minf(low,stamina)
	var sig=str([stage,mode,vis,g.test_sprint,running,g.gate_open,g.opening,g.calling,g.answered,s.crouch if s else false])
	if sig!=prev or t-last_t>=.099:
		if sig!=prev:note(stage+' vis='+str(vis)+' run='+str(running))
		prev=sig;last_t=t
		var row=[label,stage,'%.4f'%t,'%.4f'%g.elapsed,vec(p),'%.3f'%Vector2(g.body.velocity.x,g.body.velocity.z).length(),'%.3f'%meters,g.test_sprint,running,'%.4f'%stamina,s.crouch if s else false,mode,vec(npc),'%.3f'%npc_meters,'%.3f'%p.distance_to(npc),vis,vec(s.lead) if s else '0,0',s.last_source if s else '-',g.gate_open,g.calling,g.answered,'%.3f'%s.lost if s else '0','%.3f'%s.confidence if s else '0',s.alert if s else false,vec(s.sight) if s and s.sight.is_finite() else ',',stride.tired if stride else s.tired if s else false]
		log_file.store_line(','.join(row.map(func(x):return str(x))))
func key(k:int):
	var e=InputEventKey.new();e.keycode=k;e.pressed=true;g._input(e);e.pressed=false;g._input(e)
func aim(at:Vector3):
	var v=g.cam.global_position.direction_to(at);g.body.rotation.y=atan2(-v.x,-v.z);g.pitch=asin(v.y)
	await process_frame;await process_frame
func wait(sec:float):
	for i in ceili(sec*fps):await process_frame
func until(pred:Callable,sec:float):
	for i in ceili(sec*fps):
		if pred.call():return true
		await process_frame
	return pred.call()
func stop():g.test_motion=Vector2.ZERO;g.test_sprint=false
func drive(d:Vector2,fast:bool):
	var v:Vector3=g.body.basis.inverse()*Vector3(d.x,0,d.y)
	g.test_motion=Vector2(v.x,v.z).limit_length();g.test_sprint=fast
func go(x:float,z:float,name:String,fast=false,limit=12.):
	stage=name
	var target=Vector2(x,z);var start=g.elapsed
	for i in ceili(limit*fps):
		var d=target-Vector2(g.body.position.x,g.body.position.z)
		var speed=Vector2(g.body.velocity.x,g.body.velocity.z).length()
		if d.length()<=maxf(.038,speed*speed/(2.*braking)) or (s and s.mode=='caught'):break
		drive(d.normalized(),fast);await process_frame
	stop();await wait(.14+Vector2(g.body.velocity.x,g.body.velocity.z).length()/braking)
	var err=target.distance_to(Vector2(g.body.position.x,g.body.position.z))
	note('arrive '+name+' dt=%.3f error=%.3f'%[g.elapsed-start,err])
	if not s or s.mode!='caught':check(err<.21,'reached '+name)
func start():
	previous_mode='';sight_changes=0;lead_changes=0
	Book.test_path=out.path_join(label+'.cfg')
	if FileAccess.file_exists(Book.test_path):quit(3);return
	set_meta('again',true);g=Main.instantiate()
	g.name='Home';root.add_child(g);current_scene=g
	stride=g.get('stride');s=null;stage='start';zero=0.;meters=0.;npc_meters=0.;edge=false;low=INF
	previous_pos=g.body.position;prev='';active=true
	check(g.testing and g.book.path==Book.test_path and g.book.entry.is_empty() and g.hud.phone,'private save '+Book.test_path)
	key(KEY_E)
	await go(0,9.46,'village',false,40.);await aim(g.GATE);check(g.action=='gate','front gate');key(KEY_E);await wait(1.65)
	await go(0,-1.87,'hall');await aim(g.PHOTO);await wait(.85);check(g.seen and g.action=='altar','portrait');key(KEY_E);await wait(3.1)
	check(g.incense._offered,'incense');await go(0,3.24,'yard');await go(-2.42,3.24,'kitchen');await aim(g.FACE)
	check(await until(func():return g.secret!=null,23.),'secret unlocked')
	s=g.secret
	if not s:quit(2);return
	if tuning_script:
		# Replace only the script in this one test scene, preserving all live fields.
		var alt=tuning_script.new()
		for prop in s.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:alt.set(prop.name,s.get(prop.name))
		s=alt;g.secret=alt
	previous_feet=s.feet
	await go(0,3.24,'leave');await go(0,5.25,'dial_point');await aim(Vector3(-2.04,1.36,3.08))
	stage='dial';key(KEY_F);check(await until(func():return s.mode=='chase',8.),'chase from F')
	check(s.exposure and not g.calling and g.can_call and not g.answered,'interruption and exposure')
	zero=g.elapsed;meters=0.;npc_meters=0.;low=energy();stage='reaction';await wait(.46)
func hide():
	if label=='crawl':key(KEY_C)
	await go(0,9.17,'exit',label not in ['walk','crawl'])
	if s.mode=='caught':return
	stage='close';await aim(g.GATE);key(KEY_R);await wait(.95)
	if s.mode=='caught' or g.gate_open:
		note('not_closed '+s.gate_note);check(label in ['walk','crawl'],'close required');return
	if label not in ['late','stand','crawl']:key(KEY_C)
	if label=='east':await go(2.36,9.38,'east')
	else:
		await go(-.95,9.69,'corner');await go(-1.02,11.53,'round');await go(-3.25,11.58,'sink')
		if label=='late':key(KEY_C)
	stage='hide';await until(func():return not s.alert or s.mode=='caught',35.)
	if label in ['east','west','stand','late']:
		check(sight_changes==0 and lead_changes==0,'no unseen retarget during silent cover')
	if label=='east':check(edge and s.mode=='caught','east recapture after detour')
	if label=='west':
		check(s.escapes==1 and not s.alert and edge,'escaped west via east detour')
		if s.mode=='caught':return
		stage='redial';key(KEY_C);key(KEY_F);await until(func():return g.answered or s.mode=='caught',35.)
		check(g.answered and not g.calling and g.trace.get('phone_seen',false) and g.trace.get('phone_escapes',0)==1,'redial complete with seen branch')
func scenario():
	await start()
	match label:
		'west','east','late','stand','walk','crawl':await hide()
		'retry':
			stage='caught';drive(Vector2(-.8,-.6),true);await wait(.36);stop();await until(func():return s.mode=='caught',12.)
			check(s.mode=='caught','caught after short sprint');key(KEY_R);check(s.retries==0,'early R rejected');await wait(.65);key(KEY_R);await wait(.25)
			check(s.mode=='home' and s.retries==1 and not s.exposure and not s.alert and not s.crouch and not g.calling and g.can_call and not g.answered and not g.light.phone and g.gate_open and g.book.entry.is_empty() and not FileAccess.file_exists(Book.test_path),'retry reset')
			check(not stride or (stride.stamina==100 and not stride.sprint and not stride.tired),'retry stamina reset')
			stage='retry';await go(0,3.24,'again');await go(0,5.25,'reenter');key(KEY_F);check(await until(func():return s.mode=='chase',8.),'repeat pursuit')
		'hold','split','road','budget','burst':
			stage=label;var start_time=g.elapsed
			while g.body.position.z<50 and g.elapsed-start_time<35 and s.mode!='caught':
				var t=g.elapsed-start_time
				drive(Vector2.DOWN,label=='hold' or (label=='split' and fmod(t,6.)<3.) or (label=='budget' and fmod(t,7.)<2.5) or (label=='burst' and t<3.));await process_frame
			stop();note(('finish50' if g.body.position.z>=50 else 'short')+' dt=%.3f'%(g.elapsed-start_time))
			await until(func():return s.mode=='caught' or not s.alert,25.)
			if stride and label=='hold' and g.body.position.z>=50:check(low<.01,'ran to exhaustion')
			if stride and label=='budget':check(low>0,'managed above zero')
		'loop':
			stage='side_loop'
			for pt in [Vector2(1.27,1.29),Vector2(5.96,1.24),Vector2(6.,9.62),Vector2(1.88,9.63)]:
				for i in 6*fps:
					var d=pt-Vector2(g.body.position.x,g.body.position.z)
					if d.length()<.48 or s.mode=='caught':break
					drive(d.normalized(),d.length()>1.65);await process_frame
				note('turn '+str(pt))
				if s.mode=='caught':break
				check(pt.distance_to(Vector2(g.body.position.x,g.body.position.z))<.48,'passed turn')
			stop();await until(func():return not s.alert or s.mode=='caught',32.)
		'side':
			for pt in [Vector2(0,1.33),Vector2(2.36,1.1),Vector2(5.98,1.15),Vector2(6.04,9.62),Vector2(1.88,9.63)]:
				if s.mode=='caught':break
				await go(pt.x,pt.y,'side_'+str(pt.x),true)
			stop();await until(func():return not s.alert or s.mode=='caught',32.)
		'sense':perception()
		_:check(false,'unknown scenario')
	if s.alert and s.mode!='caught' and label in ['crawl','walk']:await until(func():return s.mode=='caught' or not s.alert,24.)
	note('end');print('RESULT ',label,' mode=',s.mode,' escapes=',s.escapes,' retries=',s.retries,' east=',edge,' low=%.3f'%low,' t=%.3f'%(g.elapsed-zero),' answered=',g.answered)
	active=false;log_file.flush();s=null;stride=null;g.queue_free();await process_frame;await process_frame
func perception():
	active=false
	# Only these unit probes override transforms. No route uses placement or forces chase.
	s.feet=Vector3(0,0,7);s.facing=Vector3.BACK;g.body.position=Vector3(0,0,9)
	check(s.visible_player(),'open line');g.physics.set_gate_open(false);check(not s.visible_player(),'closed line')
	for trial in [[9.,false,false,false],[9.,true,false,true],[11.7,true,false,false],[8.33,false,true,false]]:
		s.mode='search';s.lead=Vector3.INF;g.body.position.z=trial[0];s.crouch=trial[2]
		if stride:stride.sprint=trial[1]
		if not stride or 'sprint' in s:s.sprint=trial[1]
		s.footstep()
		check(s.lead.is_finite()==trial[3],'wall hearing '+str(trial))
	s.crouch=false;s.mode='chase';s.age=1.;s.sight=Vector3(0,0,6.);s.lead=s.sight;s.feet.z=7.75;g.body.position.z=8.49
	for i in 26:s._sense(1./60.)
	check(s.mode=='lost' and s.contact==0 and s.lead==Vector3(0,0,6.),'no through-door capture or tracking')
	for frame in [24,25,26]:
		s.mode='chase';s.lost=0.;s.last_source='';s.lead=s.sight
		for i in frame:s._sense(1./60.)
		s.noise(g.body.position,8.5,'run')
		var accepted=s.lead==g.body.position
		s._sense(1./60.)
		print('HEARING tick=',frame,' accepted=',accepted,' retained=',s.lead==g.body.position,' mode=',s.mode,' source=',s.last_source)
	s.feet=Vector3(-3.25,0,9.38);g.body.position=Vector3(-3.25,0,11.58)
	check(s.visible_player(),'standing exposed');s.crouch=true;check(not s.visible_player(),'sink blocks crouch')
	s.crouch=false;s.mode='search';s.alert=true;s.confidence=0.;s.facing=Vector3.FORWARD
	check(not s.visible_player(),'rear cone')
	s.facing=Vector3.BACK;s.feet=Vector3(0,0,12);g.body.position=Vector3(0,0,22.02)
	check(not s.visible_player(),'10m max sight')
	g.body.position.z=21.98;check(s.visible_player(),'visible at 9.98m')
	s.alert=false;s.crouch=true;g.body.position.z=16.8;check(not s.visible_player(),'quiet crouch range')
	s.crouch=false;check(s.visible_player(),'quiet standing range')
func run():
	var args=OS.get_cmdline_user_args();fps=int(args[2]);out=ProjectSettings.globalize_path('res://../coordination/023/追逐/'+args[4]).simplify_path()
	if DisplayServer.get_name()!='headless' or not '--night-test' in args or not DirAccess.dir_exists_absolute(out):quit(3);return
	tune=float(args[5])
	print('VERSION ',Engine.get_version_info().string,' fps=',fps,' physics=',Engine.physics_ticks_per_second,' out=',out,' chase_override=',tune)
	if tune>0.:
		var text=FileAccess.get_file_as_string('res://secret_call.gd')
		var pattern=RegEx.new();pattern.compile('_walk\\(sight,[0-9.]+,dt\\)')
		if pattern.search_all(text).size()!=1:print('FAIL expected one chase speed');quit(3);return
		tuning_script=GDScript.new()
		tuning_script.source_code=pattern.sub(text,'_walk(sight,%.3f,dt)'%tune)
		if tuning_script.reload()!=OK:quit(3);return
	log_file=FileAccess.open(out.path_join('curve.csv'),FileAccess.WRITE)
	log_file.store_line('case,stage,t,game_s,x,z,speed,meters,shift,sprint,stamina,crouch,mode,nx,nz,npc_meters,gap,visible,lx,lz,source,gate,call,answered,lost,confidence,alert,sight_x,sight_z,tired')
	process_frame.connect(sample)
	for test in args[3].split(','):
		label=test;await scenario()
	log_file.close();print('DONE failures=',failures);quit(1 if failures else 0)


