extends SceneTree
# Isolate the NightBook before Main._ready(). again suppresses the bundled test driver.
const Main=preload('res://main.tscn')
const Book=preload('res://night_book.gd')
const EXIT=Vector3(0,.01,9.2)
const START=Vector3(-2.42,.09,3.24)
const EYE=Vector3(-2.04,1.6,2.)
var g
var s
var fps:int
var dir:String
var label:String
var errors=0
var bugs=0
var timeline:FileAccess
var t=0
var prior=''
var observed=0
var seen_tick=0
var last_feet:Vector3
var max_step=0.
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	print('CHECK ',label,' ','OK ' if ok else 'FAIL ',what)
	if not ok:errors+=1
func issue(happens:bool,what:String):
	print('REPRO ',label,' ','YES ' if happens else 'NO ',what)
	if happens:bugs+=1
func snap(note:String):
	print('OBS ',label,' ',note,' t=%.3f '%s.elapsed,s.mode,' pos=',g.body.position,' npc=',s.feet,' lead=',s.lead,' call=',g.calling,' dial=',g.dialing,' ring=',s.ringing,' can=',g.can_call,' answered=',g.answered,' cancelled=',s.cancelled,' sms=',g.hud.phone,' open=',g.gate_open,' moving=',g.opening,' hud=',g.hud.call,' hint=',g.hud.hint,' sub=',g.hud.sub if g.hud.sub_left>0 else '-')
func _process(_dt):
	t+=1
	if s==null or not is_instance_valid(g) or g.chapter_id!=1:return false
	if g.changing and observed==0:
		observed=1;director_state()
	var signature=str([s.mode,g.calling,g.dialing,g.answered,g.hud.phone,g.opening,g.gate_open,g.mode,s.ringing])
	max_step=maxf(max_step,last_feet.distance_to(s.feet));last_feet=s.feet
	if signature!=prior or t-seen_tick>=fps/4:
		seen_tick=t;prior=signature
		timeline.store_csv_line(PackedStringArray([label,str(t),str(snappedf(s.elapsed,.001)),s.mode,str(g.body.position),str(s.feet),str(s.lead),str(s.visible_player()),str(g.test_motion),str(g.test_sprint),str(g.calling),str(g.dialing),str(s.ringing),str(g.answered),str(g.hud.phone),str(g.gate_open),str(g.opening),g.mode,str(s.alert),str(s.cancelled),str(s.retries),str(s.escapes),str(snappedf(s.dial_time,.001)),g.hud.call,g.hud.hint]))
	return false
func key(k:int):
	var e=InputEventKey.new();e.keycode=k;e.pressed=true
	print('KEY ',label,' frame=',t,' ',OS.get_keycode_string(k),' t=',snappedf(s.elapsed,.001) if s else -1)
	g._input(e);e.pressed=false;g._input(e)
func aim(p:Vector3):
	var v:Vector3=g.cam.global_position.direction_to(p)
	var e=InputEventMouseMotion.new()
	var factor=.00205*g.sensitivity*g.cam.fov/66.
	e.screen_relative=Vector2(-angle_difference(g.body.rotation.y,atan2(-v.x,-v.z)),g.pitch-asin(v.y))/factor
	g.testing=false;g._input(e);g.testing=true
func wait(seconds:float):
	for i in ceili(seconds*fps):await process_frame
func until(pred:Callable,seconds:float)->bool:
	for i in ceili(seconds*fps):
		if pred.call():return true
		await process_frame
	return pred.call()
func stop():g.test_motion=Vector2.ZERO;g.test_sprint=false
func drive(x:float,z:float,run_fast=false):
	var local:Vector3=g.body.basis.inverse()*Vector3(x,0,z)
	g.test_motion=Vector2(local.x,local.z).limit_length();g.test_sprint=run_fast
func go(x:float,z:float,seconds:float,run_fast=false,tol=.13)->bool:
	var target=Vector2(x,z)
	for i in ceili(seconds*fps):
		var d=target-Vector2(g.body.position.x,g.body.position.z)
		if d.length()<=tol or s.mode=='caught':break
		drive(d.normalized().x,d.normalized().y,run_fast)
		await process_frame
	stop()
	print('WALK ',label,' target=',target,' actual=',g.body.position,' run=',run_fast,' t=',snappedf(s.elapsed,.001))
	return target.distance_to(Vector2(g.body.position.x,g.body.position.z))<=tol
func setup(id:String,p:Vector3,look:Vector3=EYE,early=false):
	if is_instance_valid(g):
		s=null;g.queue_free();await process_frame;await process_frame
	label=id;prior='';max_step=0.
	Book.test_path=dir.path_join(label+'.cfg.log')
	if FileAccess.file_exists(Book.test_path):print('ABORT stale slot');quit(2);return
	set_meta('again',true);g=Main.instantiate();root.add_child(g);current_scene=g
	check(g.testing and g.book.path==Book.test_path and g.book.entry.is_empty() and g.hud.phone,'isolated slot '+g.book.path)
	key(KEY_E);g.place(EXIT,g.GATE);await wait(.18);key(KEY_E);await wait(1.8)
	g.place(START,g.FACE)
	if early:
		check(await until(func():return g.greeted,1.),'greeting started before exit')
		drive(1,0);await until(func():return g.body.position.x>.82,4.4);stop();await wait(.2)
		await wait(.4)
		aim(EYE);await wait(.2)
		print('OBS ',id,' early arrival=',g.body.position,' before_unlock=',not g.can_call,' yard=',g.in_yard,' facing=',g.faces(EYE,.956))
		check(g.in_yard and not g.can_call and g.faces(EYE,.956),'arrived at end trigger during greeting on foot')
	var ready=await until(func():return g.secret!=null,22.)
	check(ready and g.gate_open and g.greeted and g.can_call,'greeting and unlock')
	if not ready:quit(2);return
	s=g.secret;last_feet=s.feet
	if not early:g.place(p,look)
	await wait(.2);snap('fixture')
func voice():
	var ids=[]
	for slot in g.sound.slots:
		var id=slot.spec.get('id','')
		if id in ['dial','connect','hangup',g.sound.aliases.father,g.sound.aliases.father2]:ids.append(id)
	return ids
func finish():
	aim(EYE);stop();await wait(3.8)
	var disk=Book.new();disk.open(true)
	print('SAVE ',label,' chapter=',g.chapter_id,' disk=',disk.entry,' path=',disk.path)
	check(g.chapter_id==2 and disk.entry.get('chapter')==2 and not g.save_error and disk.path==Book.test_path,'entered supper and reloaded independent chapter 2 checkpoint')
func phone():
	await setup('tail',Vector3(3.4,.01,9.2))
	for i in 12:
		key(KEY_F);await wait(.10);key(KEY_TAB);await wait(.1)
	check(s.cancelled==12 and g.can_call and not g.calling and not g.dialing and not g.hud.phone,'12 F/Tab cycles')
	key(KEY_F);print('AUDIO rapid redial slots=',voice());issue('hangup' in voice() and 'dial' in voice(),'old hangup and next dial slots overlap at redial')
	check(await until(func():return g.sound.seen.has('c1.father'),16.),'father cue after 12 cancels')
	key(KEY_TAB);print('AUDIO cancelled slots=',voice())
	check(not g.sound.seen.has('c1.father') and not g.sound.aliases.father in voice(),'father slot and seen cleared')
	key(KEY_F)
	check(await until(func():return g.hud.call=='通话结束',40.),'end banner after re-dial')
	await wait(.4);snap('before_tail_tab');key(KEY_TAB);await wait(2.);snap('after_tail_tab')
	issue(s.mode!='caught' and s.cancelled==14 and not g.answered and g.can_call and not g.trace.has('phone_seen'),'Tab 0.4s after end banner revoked completion')
	if not g.answered:
		key(KEY_F);await until(func():return g.answered,40.)
	check(g.answered and g.sound.seen.has('c1.father') and g.sound.seen.has('c1.father2'),'both father cues on uninterrupted recovery')
	await go(0,9.2,4.);await go(0,5.2,6.);await finish()
func gaze():
	await setup('gaze',START,g_face())
	var initial=s.elapsed;var clear=0;var focused=0;var count=0
	while s.elapsed-initial<600.:
		var face:Vector3=s.feet+Vector3.UP*1.38
		aim(face);await process_frame
		count+=1
		if g.faces(face,.97):focused+=1
		if g.physics.stalk_clear(g.cam.global_position,face):clear+=1
		if count%(fps*120)==0:snap('gaze')
		if s.mode=='caught' or count>fps*605:break
	print('OBS gaze seconds=',s.elapsed-initial,' frames=',count,' face_dot_gt_097=',focused,' clear=',clear,' max_step=',max_step)
	check(s.elapsed-initial>=600. and focused==count and clear==count and s.mode!='caught','600 seconds looking at grandma')
	aim(g.GATE);await go(-.7,3.25,3.);await go(0,6.1,4.);await go(0,9.2,4.);await go(3.4,9.2,4.)
	key(KEY_F);check(await until(func():return g.answered,35.),'call after prolonged gaze')
	await go(0,9.2,4.);await go(0,5.2,6.);await finish()
func g_face():return Vector3(-3.08,1.49,2.12)
func door(late=false):
	await setup('late' if late else 'door',Vector3(-.71,.01,3.24),g_face())
	key(KEY_F);check(await until(func():return s.mode=='chase',9.),'exposure at kitchen exit')
	key(KEY_TAB);check(not g.hud.phone,'SMS denied in chase')
	await go(0,9.15 if late else 8.68,3.4,true,.25 if late else .10);aim(g.GATE);await wait(.10 if late else .015);snap('before_gate');key(KEY_R)
	await wait(.65);snap('shut')
	if late:
		issue(g.gate_open and not g.opening and g.hud.hint.contains('掩门') and g.hud.sub_left<=0,'swing aborted with unchanged prompt and no reason')
		await wait(2.);snap('late_still');check(s.mode=='caught','standing after aborted close leads to capture');return
	check(not g.gate_open and not g.opening,'shut gate on foot')
	key(KEY_C);drive(0,-1);await wait(1.85);stop();await wait(.12);snap('push_against_gate')
	check(g.body.position.z>8.39 and s.feet.z<7.85 and not s.visible_player() and s.alert,'closed gate blocks both bodies and sight during search')
	await go(0,9.15,1.5);await until(func():return s.feet.z>6.75,4.);key(KEY_R);await wait(.65);snap('blocked_r')
	issue(not g.gate_open and g.body.position.z>8.55 and s.feet.z>6.67 and s.feet.z<8.55 and g.hud.sub.contains('往后退'),'wrong blocker hint when NPC alone is obstructing')
	check(not g.gate_open and not g.opening,'R blocked by actor at closed gate')
	var began=s.elapsed
	for i in 60:
		if g.gate_open:break
		key(KEY_R);await wait(.7)
	snap('reopened');print('OBS door recovery_delay=',s.elapsed-began,' max_step=',max_step)
	check(g.gate_open and s.escapes==1 and max_step<2.08/fps,'reopened after actor withdrew with continuous NPC motion')
	if not g.gate_open:return
	await go(3.4,9.2,6.);await until(func():return s.mode=='home',22.);key(KEY_F);check(await until(func():return g.answered,35.),'redial after gate escape')
	check(g.trace.get('phone_seen')==true and g.trace.get('phone_escapes')==1,'exposure and escape flags preserved')
	key(KEY_C);await go(0,9.2,4.);await go(0,5.2,6.);await finish()
func trap():
	await setup('trap',Vector3(0,.01,4.6),Vector3(0,1.52,12.))
	await until(func():return s.mode=='search',32.);snap('throw_start')
	key(KEY_C);key(KEY_Q);await wait(.5);print('OBS trap lure=',s.lure_pos,' source=',s.last_source)
	await go(1.25,4.55,2.5);await go(1.25,6.23,3.)
	check(await until(func():return s.feet.z>9.6,11.),'stone draws actor through gate')
	aim(g.GATE);await wait(.1);key(KEY_R);await wait(.65);snap('shut_behind_npc')
	check(not g.gate_open and s.feet.z>8.38,'closed gate from inside with actor outside')
	await go(0,6.2,2.5);aim(g.GATE);await wait(12.);snap('waited')
	var origin:Vector3=s.feet
	await wait(30.)
	snap('forced_return');issue(not g.gate_open and s.mode=='return' and origin.distance_to(s.feet)<.04,'actor stranded in return outside closed gate for 30s')
	key(KEY_TAB);snap('sms_after_lure')
	if g.hud.phone:key(KEY_TAB)
	key(KEY_F);check(await until(func():return g.answered,35.),'can finish from yard even with actor outside')
	key(KEY_R);await wait(.7);snap('after_call_r');check(g.gate_open,'gate can reopen with actor to side');await finish()
func sms():
	await setup('sms',Vector3(0,.01,3.25),g_face())
	key(KEY_Q);await wait(.10);key(KEY_TAB);var before=[s.elapsed,s.lure_time,s.signal_cooldown,s.feet,g.body.position]
	drive(0,1,true);key(KEY_F);await wait(8.);stop();snap('sms_after_q')
	check(g.hud.phone and not g.calling and before==[s.elapsed,s.lure_time,s.signal_cooldown,s.feet,g.body.position],'SMS freezes movement, stone delay and AI in home')
	issue(g.hud.sub_left<=0 and s.elapsed<1.,'unlock subtitle expires behind SMS while secret clock is frozen')
	key(KEY_TAB);await wait(.5);snap('sms_resumed');check(s.lure_time<=0. and s.last_source=='stone','stone resumes after SMS')
	key(KEY_TAB);check(not g.hud.phone,'SMS denied in listen');key(KEY_F);await wait(.32);key(KEY_ESCAPE)
	var frozen=[s.elapsed,s.dial_time,s.age,s.feet,g.body.position];await wait(4.)
	check(paused and frozen==[s.elapsed,s.dial_time,s.age,s.feet,g.body.position],'Esc freezes dial and pursuit')
	key(KEY_ESCAPE);check(await until(func():return s.mode=='caught',12.),'caught after resuming exposed call')
	key(KEY_R);check(s.mode=='caught','early retry refused');await wait(.7);key(KEY_R);await wait(.1);snap('retry')
	print('OBS sms after_retry slots=',voice(),' last_source=',s.last_source,' dial_time=',s.dial_time,' step_dist=',g.step_dist,' attempts=',g.attempt,' trace=',g.trace)
	check(s.mode=='home' and s.retries==1 and g.gate_open and g.can_call and not g.hud.phone and not g.calling and not g.answered and not g.dialing and not s.ringing and not s.exposure and not s.discovered and not s.alert and not s.crouch and s.signal_cooldown<=0 and s.lure_time<=0 and g.body.position.distance_to(Vector3(-.71,0,3.24))<.02 and not g.trace.has('phone_seen') and not FileAccess.file_exists(Book.test_path),'retry restores controls, position, gate, call, lure and leaves disk clean')
	await wait(11.5);snap('retry_hint')
	issue(g.hud.hint.contains('重新拨号') and s.dial_time>0,'prior cancel count and dial_time retained after retry')
	await go(0,6.1,4.);await go(0,9.2,4.);await go(3.4,9.2,4.);key(KEY_F)
	check(await until(func():return g.answered,35.),'new call after retry');check(g.trace.get('phone_retries')==1 and g.trace.get('phone_seen')==false,'retry count retained without failed exposure')
	await go(0,9.2,4.);await go(0,5.2,6.);await finish()
func early_call(delay:bool):
	await setup('delay' if delay else 'early',START,EYE,true)
	if delay:await wait(10.)
	key(KEY_F);var start_time=s.elapsed
	await until(func():return s.mode=='caught' or g.chapter_id==2,34.)
	print('OBS ',label,' no additional inputs seconds_to_ch1_exit_or_capture=',s.elapsed-start_time,' actor=',s.mode,' position=',s.feet,' attempts=',g.attempt,' chapter=',g.chapter_id,' cancelled=',s.cancelled,' visited=',g.visited)
	if delay:
		check(s.mode=='caught' and s.cancelled==1,'delayed F at same point leads to exposure and capture');return
	var disk=Book.new();disk.open(true);print('SAVE early ',disk.entry)
	check(g.chapter_id==2 and disk.entry.get('chapter')==2 and not g.save_error,'early arrival and skipping hall, incense, memories can advance')
	issue(g.chapter_id==2 and g.attempt==1 and s.cancelled==0 and not s.discovered,'F alone after pre-positioning ends chapter')
func walls():
	await setup('wall',Vector3(2.45,.01,9.35),Vector3(2.45,1.5,6.))
	drive(0,-1,true);await wait(2.);stop();await wait(.18);snap('outside_wall')
	check(g.body.position.z>8.475 and g.body.position.z<8.52 and not g.physics.stalk_clear(g.cam.global_position,Vector3(2.45,1.4,6.)),'sprint collides with yard wall and sight blocked')
	await go(2.45,9.1,1.);await go(0,9.1,3.);aim(g.GATE);await wait(.2);key(KEY_R);await wait(.7)
	check(not g.gate_open,'close for collision test')
	var start=Vector3(0,0,6.3);var end=Vector3(0,0,9.2)
	var route=g.physics.stalk_route(start,end)
	print('OBS wall closed route=',route)
	check(not route.is_empty() and route[-1].z<7.85 and not g.physics.stalk_clear(start+Vector3.UP,end+Vector3.UP),'closed gate returns partial route with no sight')
	key(KEY_R);await wait(.7);route=g.physics.stalk_route(start,end);print('OBS wall open route=',route)
	check(not route.is_empty() and route[-1].distance_to(end)<.02 and g.physics.stalk_clear(start+Vector3.UP,end+Vector3.UP),'open gate restores full route and sight')
	await go(0,6.,3.5);await go(0,1.,4.5);await go(0,-1.25,3.);await go(1.9,-1.3,3.)
	drive(0,1,true);await wait(1.8);stop();await wait(.2);snap('hall_wall')
	check(g.body.position.z<-.22 and g.body.position.z>-.27 and not g.physics.stalk_clear(g.cam.global_position,Vector3(1.9,1.5,1.5)),'sprint collides with hall wall and sight blocked')
	await go(1.9,-1.2,1.7);await go(0,-1.2,2.5);await go(0,3.3,5.);await go(.95,3.25,2.)
	check(g.in_yard,'walk back out through hall door')
	await until(func():return s.mode=='home',40.)
	key(KEY_F);check(await until(func():return g.answered,35.),'call in yard after detour');await finish()
func single_tail():
	await setup('single',Vector3(3.4,.01,9.2))
	key(KEY_F);check(await until(func():return g.hud.call=='通话结束',30.),'first call end banner')
	await wait(.4);snap('end_banner');var valid=g.hud.call=='通话结束' and g.calling and not s.ringing
	key(KEY_TAB);await wait(2.);snap('tail_tab')
	issue(valid and s.cancelled==1 and s.mode!='caught' and not g.answered and g.can_call and not g.trace.has('phone_seen'),'Tab revoked first call during end banner')
	if not g.answered:key(KEY_F)
	check(await until(func():return g.answered,35.),'recovered after tail Tab')
	await go(0,9.2,4.);await go(0,5.2,6.);await finish()
func kitchen(late:bool):
	await setup('jam' if late else 'exit',Vector3(-2.55,.09,4.16),Vector3(-2.48,1.36,3.24))
	key(KEY_F)
	if late:await until(func():return s.mode=='chase',6.)
	else:await wait(.42)
	snap('escape_input');drive(0,-1);await until(func():return g.body.position.z<3.37 or s.mode=='caught',1.4)
	drive(1,0,true);await until(func():return g.body.position.x>-.1 or s.mode=='caught',2.4);stop();snap('exit_attempt')
	if late:
		check(s.mode=='caught' and g.body.position.x< -1.9,'late exit blocked at kitchen door, captured instead of permanent lock')
		await wait(.7);key(KEY_R);await wait(.9);snap('recovered')
		check(s.mode=='home' and g.can_call and g.body.position.x> -1.,'R returns outside kitchen pinch point')
	else:check(g.body.position.x>-.2 and s.mode!='caught','left kitchen past doorway on first warning')
func director_state():
	if g.has_node('HorrorDirector'):
		var core=g.get_node('HorrorDirector').core
		if core:print('DIRECTOR ',label,' counts=',core.counts,' story=',core.story_seen,' catalog=',core.catalog.keys())
func run():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!='headless' or args.size()!=5 or args[0]!='--night-test' or not args[4].is_valid_filename():print('ABORT headless + isolated test only');quit(2);return
	fps=int(args[3]);dir=get_script().resource_path.get_base_dir().path_join(args[4])
	dir=ProjectSettings.globalize_path(dir).simplify_path()
	print('RUN ',args,' dir=',dir,' version=',ProjectSettings.get_setting('application/config/version'),' physics=',Engine.physics_ticks_per_second)
	timeline=FileAccess.open(dir.path_join('timeline.csv'),FileAccess.WRITE)
	timeline.store_line('case,frame,secret_s,state,player,grandma,lead,visible,input,sprint,call,dial,ring,answered,sms,open,opening,menu,alert,cancels,retries,escapes,dial_s,banner,hint')
	match args[2]:
		'phone':await phone()
		'single':await single_tail()
		'jam':await kitchen(true)
		'exit':await kitchen(false)
		'early':await early_call(false)
		'delay':await early_call(true)
		'walls':await walls()
		'door':await door()
		'late':await door(true)
		'trap':await trap()
		'sms':await sms()
		'gaze':await gaze()
		_:print('ABORT unknown suite');quit(2);return
	timeline.close();s=null;g.queue_free();await process_frame;await process_frame
	print('END checks_failed=',errors,' issues_reproduced=',bugs,' frames=',t)
	quit(1 if errors else 0)
