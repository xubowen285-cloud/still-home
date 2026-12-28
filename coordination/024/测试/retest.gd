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
var east_cross=false
var east_back=false
var south=false
var warned=false
var max_x=-10.
var route_len=0.
var xpass=0.
var shut=false
var crossed_wall=false
var shade_changes=0
var previous_clear=false
var stale_frames=0
var first_stale=-1.
var saw_hiding=false
var at_cover=false
var seam_pos=Vector3.ZERO
var revisiting=false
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
	if not is_instance_valid(g):return false
	if s==null or g.chapter_id!=1:
		if g.is_node_ready() and g.village.repair.light and t-seen_tick>=fps/4:
			seen_tick=t
			var r=g.village.repair
			print('TRACK ',t,' pos=',g.body.position,' act=',g.action,' cursor=',r.cursor,' open=',r.open,' claimed=',r.claimed,' light=',r.light.visible,' ch=',g.chapter_id,' hint=',g.hud.hint)
		return false
	if g.changing and seam_pos==Vector3.ZERO:
		seam_pos=g.body.position;print('HALL ',label,' transition pos=',seam_pos,' secret_s=',s.elapsed,' frame=',t)
	if not g.gate_open and not g.opening and g.hud.hint.contains('掩门') and s.mode=='chase':
		if stale_frames==0:first_stale=s.elapsed
		stale_frames+=1
	if at_cover and s.visible_player():saw_hiding=true
	if shut and not g.gate_open:
		var p:Vector3=s.feet
		var distance:float=p.distance_to(last_feet)
		route_len+=distance;max_x=maxf(max_x,p.x)
		if not warned and g.hud.hint.contains('往东绕'):
			warned=true;snap('east_warning')
		if p.x>=5. and last_feet.x<5. and p.z<8.26:
			xpass=p.z;east_cross=true;snap('cross_east_out')
			if p.z<.6 or p.z>1.90:crossed_wall=true
		if p.x<5. and last_feet.x>=5. and p.z<8.26:east_back=true;snap('cross_east_back')
		if p.z>=8.26 and last_feet.z<8.26:
			south=true;snap('reached_street')
			if absf(p.x)<5.:crossed_wall=true
		if s.visible_player()!=previous_clear:
			previous_clear=s.visible_player();shade_changes+=1;snap('visible='+str(previous_clear))
	var signature=str([s.mode,g.calling,g.dialing,g.answered,g.hud.phone,g.opening,g.gate_open,g.mode,s.ringing,g.supper_called,g.hud.hint])
	max_step=maxf(max_step,last_feet.distance_to(s.feet));last_feet=s.feet
	if signature!=prior or t-seen_tick>=fps/4:
		seen_tick=t;prior=signature
		timeline.store_csv_line(PackedStringArray([label,str(t),str(snappedf(s.elapsed,.001)),s.mode,str(g.body.position),str(s.feet),str(s.lead),str(s.visible_player()),str(g.test_motion),str(g.test_sprint),str(g.calling),str(g.dialing),str(s.ringing),str(g.answered),str(g.hud.phone),str(g.gate_open),str(g.opening),g.mode,str(s.alert),str(s.cancelled),str(s.retries),str(s.escapes),str(snappedf(s.dial_time,.001)),g.hud.call,g.hud.hint,str(g.supper_called),str(g.hud.sub_left),g.hud.sub,str(s.crouch),str(s.gate_time),str(s.last_source)]))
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
		if d.length()<=tol or (s and s.mode=='caught') or (g.chapter_id!=1 and not revisiting) or g.changing:break
		drive(d.normalized().x,d.normalized().y,run_fast)
		await process_frame
	stop()
	print('WALK ',label,' target=',target,' actual=',g.body.position,' run=',run_fast,' t=',snappedf(s.elapsed,.001) if s else snappedf(g.elapsed,.001))
	return target.distance_to(Vector2(g.body.position.x,g.body.position.z))<=tol
func start_scene(which:String):
	label=which;Book.test_path=dir.path_join(which+'.cfg.log')
	if FileAccess.file_exists(Book.test_path):print('ABORT stale slot');quit(2);return
	set_meta('again',true);g=Main.instantiate();root.add_child(g);current_scene=g
	check(g.testing and g.book.path==Book.test_path and g.book.entry.is_empty() and g.hud.phone,'isolated slot '+g.book.path)
	check(is_equal_approx(g.body.position.z,55.),'begin at village z=55')
	key(KEY_E)
func setup(which:String,fixture:Vector3,walk_all=false):
	start_scene(which)
	if walk_all:
		var start=g.elapsed;drive(0,-1);await until(func():return g.body.position.z<9.5,38.);stop();await wait(.24)
		print('ROAD straight_W seconds=',g.elapsed-start,' pos=',g.body.position,' hint=',g.hud.hint)
		check(g.action=='gate' and g.body.position.z<9.55,'walked to gate with W from spawn')
	else:g.place(EXIT,g.GATE);await wait(.18)
	key(KEY_E);await wait(1.8);check(g.gate_open,'E opened gate')
	if walk_all:
		await go(0,3.24,6.);await wait(.25);await go(-2.48,3.24,3.);await wait(.2);aim(g.FACE)
	else:g.place(START,g.FACE)
	if walk_all:
		check(await until(func():return g.greeted,1.),'greeted after walking into kitchen')
		await go(.94,3.24,4.8);await wait(.3);aim(EYE);await wait(.25)
		check(g.in_yard and not g.can_call and g.faces(EYE,.956),'walked back during greeting')
	var ready=await until(func():return g.secret!=null,22.)
	check(ready and g.gate_open and g.greeted and g.can_call,'unlocked secret call')
	if not ready:print('ABORT failed setup');quit(2);return
	s=g.secret;last_feet=s.feet
	if not walk_all:g.place(fixture,g.FACE)
	await wait(.2);snap('fixture')
func slots():
	var ids=[]
	for slot in g.sound.slots:
		var id=slot.spec.get('id','')
		if id in ['dial','connect','hangup','vo_v17_023','vo_v27_023','vo_v27_seen_023',g.sound.aliases.father,g.sound.aliases.father2]:ids.append(id)
	return ids
func hall():
	if not g.answered or g.chapter_id!=1:check(false,'required answered before hall');return
	stop();aim(EYE)
	var ok=await until(func():return g.supper_called,5.)
	snap('bowl');print('BOWL ',label,' called=',g.supper_called,' frame=',t,' chapter=',g.chapter_id,' after_call=',g.after_call,' window=',g.window_time,' disk=',FileAccess.file_exists(Book.test_path))
	check(ok and g.chapter_id==1 and g.hud.sub.contains('碗筷') and not FileAccess.file_exists(Book.test_path),'bowl cue without premature checkpoint')
	if not ok:return
	await wait(4.);check(g.chapter_id==1 and not g.changing,'idle after bowl did not change chapter')
	if s.crouch:key(KEY_C)
	aim(g.PHOTO);await go(0,1.76,4.);await wait(.22);await go(0,-.30,3.);await wait(.24)
	snap('hall_threshold');check(g.chapter_id==1 and g.body.position.z>-.68 and g.body.position.z<0 and not FileAccess.file_exists(Book.test_path),'hall threshold before -0.68 stays in chapter 1')
	await go(0,-1.0,2.);await wait(4.)
	var disk=Book.new();disk.open(true)
	if g.chapter_id==2:
		print('SUPPER ',label,' step=',g.part.step,' roll=',g.part.granny.glance_roll,' dip=',g.part.granny.trial_dip,' lamp=',g.village.repair.light.is_visible_in_tree(),' claimed=',g.village.repair.claimed)
		check(is_finite(g.part.granny.glance_roll) and is_finite(g.part.granny.trial_dip),'supper actor accepts both parameters after 4s')
		if label=='road':
			check(not disk.entry.state.has('borrowed_lamp') and not disk.entry.state.has('repair_slip'),'bypass needs neither shop')
			aim(g.part.target());await wait(.2);key(KEY_E);await wait(.85)
			print('ACTOR step=',g.part.step,' busy=',g.part.busy,' roll=',g.part.granny.glance_roll,' dip=',g.part.granny.trial_dip)
			check(g.part.busy>0 and absf(g.part.granny.glance_roll)>.001,'first supper action animated')
			await wait(7.);check(g.part.step>=1 and not g.locked,'supper step advanced and controls returned')
	print('SAVE ',label,' chapter=',g.chapter_id,' disk=',disk.entry,' position=',g.body.position,' gate=',g.gate_open,' path=',disk.path)
	check(g.chapter_id==2 and disk.entry.get('chapter')==2 and not g.save_error and disk.path==Book.test_path and absf(seam_pos.x)<.55 and seam_pos.z<-.68,'walking into hall saved and reloaded chapter 2')
func tail(repeat=false):
	if repeat:
		for i in 12:
			key(KEY_F);await wait(.10);key(KEY_TAB);await wait(.10)
		check(s.cancelled==12 and g.can_call and not g.calling and not g.hud.phone,'12 quick redials')
		key(KEY_F);print('SLOTS ',slots());check('dial' in slots() and 'hangup' not in slots(),'old hangup dropped at redial')
		check(await until(func():return g.sound.seen.has('c1.father'),16.),'father cue after redial');key(KEY_TAB)
		check(not g.sound.seen.has('c1.father') and g.sound.aliases.father not in slots(),'father cue cancelled and seen cleared')
	key(KEY_F);var before=s.cancelled
	var reached=await until(func():return g.hud.call=='通话结束' or s.mode=='caught',32.)
	check(reached and g.hud.call=='通话结束','reached end banner')
	if s.mode=='caught':return
	snap('banner');var mark=s.elapsed
	for delay in [0.,.4,1.20]:
		await until(func():return s.elapsed-mark>=delay-.00001,1.3)
		var pending=g.calling and not s.ringing
		key(KEY_TAB);check(pending and g.calling and not g.hud.phone and s.cancelled==before,'Tab consumed in end banner +'+str(delay))
	await wait(.4);snap('tail_committed')
	check(g.answered and not g.can_call and not g.calling and not g.hud.phone and s.cancelled==before and g.trace.has('phone_seen'),'completion survives repeated Tab')
func sms():
	await setup('sms',Vector3(0,.01,3.25))
	key(KEY_Q);await wait(.1);key(KEY_TAB)
	var original=[g.hud.sub,g.hud.sub_left,s.elapsed,s.lure_time,s.signal_cooldown,g.body.position,s.feet]
	drive(0,1,true);key(KEY_F);await wait(8.);stop();snap('sms_held')
	print('SMS before=',original,' remaining=',g.hud.sub_left,' phone=',g.hud.phone)
	check(g.hud.phone and original[1]>0 and not g.calling and original==[g.hud.sub,g.hud.sub_left,s.elapsed,s.lure_time,s.signal_cooldown,g.body.position,s.feet],'8s SMS freezes hidden subtitle, stone, movement and AI')
	key(KEY_TAB);await wait(.5);snap('sms_closed')
	check(not g.hud.phone and g.hud.sub==original[0] and g.hud.sub_left>0 and g.hud.sub_left<original[1] and s.last_source=='stone','subtitle resumes and stone lands')
	key(KEY_TAB);check(not g.hud.phone,'SMS denied while listening');key(KEY_F);await wait(.32);key(KEY_ESCAPE)
	var frozen=[s.elapsed,s.dial_time,s.age,s.feet,g.body.position];await wait(4.);check(paused and frozen==[s.elapsed,s.dial_time,s.age,s.feet,g.body.position],'Esc pause')
	key(KEY_ESCAPE);check(await until(func():return s.mode=='caught',12.),'standing through chase causes capture')
	key(KEY_R);check(s.mode=='caught','early retry refused');await wait(.7);key(KEY_R);await wait(.2);snap('retry')
	print('RETRY tried=',s.tried,' dial_time=',s.dial_time,' last_source=',s.last_source,' lure_pos=',s.lure_pos,' slots=',slots())
	check(s.mode=='home' and not s.tried and s.dial_time==0 and s.last_source=='' and s.lure_pos==Vector3.ZERO and not s.exposure and g.can_call and not g.answered and not g.trace.has('phone_seen') and not FileAccess.file_exists(Book.test_path),'retry state clean')
	await wait(11.5);snap('retry_hint');check(not g.hud.hint.contains('重新拨号'),'fresh prompt after retry')
	await go(0,6.1,4.);await go(0,9.2,4.);await go(3.4,9.2,4.);key(KEY_F)
	check(await until(func():return g.answered,35.),'call after retry')
	await go(0,9.2,4.);await go(0,5.2,6.);await hall()
func chase(which:String):
	await setup(which,Vector3(-.71,.01,3.24));key(KEY_F)
	check(await until(func():return s.mode=='chase',9.),'spotted while calling');key(KEY_TAB);check(not g.hud.phone,'SMS denied in chase')
	var late=which=='late'
	await go(0,9.15 if late else 8.68,3.4,true,.25 if late else .10);aim(g.GATE);await wait(.64 if late else .015);snap('before_R');key(KEY_R)
	await wait(.65);snap('after_R')
	if late:
		check(g.gate_open and not g.opening and g.hud.hint.contains('抵住') and g.hud.hint.contains('沿墙') and s.gate_time>0 and g.physics._gate_open.collision_layer==1 and g.physics._gate_closed.collision_layer==0,'late close restores open gate and shows blocker warning')
		await wait(2.);snap('late_still');check(s.mode=='caught','standing after aborted close leads to capture');return
	check(not g.gate_open and not g.opening and g.physics._gate_closed.collision_layer==1,'timely close switches collision')
	if g.gate_open:return
	shut=true;previous_clear=s.visible_player()
	issue(g.hud.hint.contains('掩门') and not g.gate_open,'closed gate still prompts R close')
	if which=='double':
		key(KEY_R);await wait(.65);snap('double_R')
		check(g.gate_open and not g.opening,'second R reopens as chase continues');await wait(4.)
		snap('double_result');check(s.mode=='caught','holding position after double R leads to capture');return
	key(KEY_C)
	if which=='east':await go(3.4,9.2,6.)
	else:
		await go(0,11.62,3.9);await go(-3.35,11.62,5.4);aim(g.GATE)
		if which=='stand':key(KEY_C)
	await wait(.22);snap('hiding')
	var here:Vector3=g.body.position;at_cover=true
	await until(func():return s.mode=='caught' or s.escapes>0,40.)
	snap('hide_end');print('ROUTE ',which,' east=',east_cross,' x5_z=',xpass,' street=',south,' maxX=',max_x,' path_m=',route_len,' max_step=',max_step,' crossed_wall=',crossed_wall,' warning=',warned,' alert=',s.alert,' escapes=',s.escapes,' player_shift=',here.distance_to(g.body.position))
	check(east_cross and south and not crossed_wall and max_step<2.641/fps,'NPC walked through east opening without jumping or crossing closed gate')
	check(warned,'east detour HUD warning')
	at_cover=false
	print('COVER ',which,' at=',here,' crouched=',s.crouch,' visible_during_hide=',saw_hiding,' current=',s.mode)
	if which=='west':check(not saw_hiding and s.escapes==1 and s.mode=='return','west crouch breaks sight through search')
	else:check(saw_hiding and s.mode=='caught','exposed location or posture caught')
	if s.mode=='caught':
		shut=false;await wait(.7);key(KEY_R);await wait(.9);snap('retry_behind_gate')
		check(g.gate_open and s.mode=='home' and g.can_call and not g.hud.phone and not s.alert and not s.tried and not g.opening and s.gate_time<=0 and g.physics._gate_open.collision_layer==1,'retry reopens gate and clears warning');return
	if s.escapes==0:return
	await until(func():return s.mode=='home' or s.mode=='caught',35.);snap('returned')
	check(east_back and s.mode=='home' and not crossed_wall and max_step<2.641/fps,'NPC returns through east passage')
	key(KEY_F);check(await until(func():return g.answered,34.),'redial after escape')
	if not g.answered:return
	if s.crouch:key(KEY_C)
	await go(0,11.62,4.);await go(0,9.2,3.);aim(g.GATE);await wait(.24);key(KEY_R);await wait(.8);snap('reopened')
	check(g.gate_open and not g.opening,'reopened after hiding');await go(0,5.2,5.);await hall()
func flank():
	await setup('flank',EXIT);aim(g.GATE);await wait(.1)
	await go(0,8.46,1.4,false,.02);await wait(.25);key(KEY_R);await wait(.1);snap('player_block')
	check(g.gate_open and not g.opening and g.hud.hint.contains('退开'),'player in swing gets retreat message')
	await go(0,9.22,1.5);await wait(.25);key(KEY_R);await wait(.8);snap('shut')
	check(not g.gate_open and not g.hud.hint.contains('退开'),'valid close clears old retreat prompt')
	await go(5.89,9.25,5.5);await wait(.2);await go(5.9,1.24,7.);await wait(.2)
	await go(4.44,1.24,2.2);await wait(.18);snap('entered_east')
	check(not g.gate_open and g.body.position.x<4.8 and g.body.position.z<1.9 and g.body.position.z>.6,'entered through east opening on foot while front gate closed')
	await go(4.37,1.36,1.);await go(2.1,1.36,3.);await go(0,1.43,2.8);await wait(.2);snap('porch')
	if g.body.position.x>1.:
		await go(4.18,2.86,2.);await wait(.18);await go(4.04,3.84,1.8,false,.07);await wait(.22);await go(0,3.86,4.5);snap('alternate')
	check(absf(g.body.position.x)<.35 and not g.gate_open,'walked from side passage to central yard')
	await go(.94,3.24,3.);await wait(.2);await until(func():return s.elapsed>24 and s.mode=='home',42.);snap('dial_after_detour')
	key(KEY_F);check(await until(func():return g.answered,32.),'call after alternate reentry');await hall()
func report_shop(note:String):
	var r=g.village.repair
	print('SHOP ',label,' ',note,' time=',snappedf(g.elapsed,.001),' pos=',g.body.position,' action=',g.action,' cursor=',r.cursor,' open=',r.open,' slip=',g.trace.get('repair_slip',false),' claimed=',r.claimed,' tools=',[r.tools[0].visible,r.tools[1].visible,r.tools[2].visible],' lamp=',r.light.visible,' hud=',g.hud.hint,' sub=',g.hud.sub)
func approach(x:float,z:float,timeout=15.,tol=.10):
	var ok=await go(x,z,timeout,false,tol);await wait(.19)
	if not ok:print('MISSED ',label,' goal=',Vector2(x,z),' pos=',g.body.position)
	return ok
func ticket():
	var r=g.village.repair
	await approach(0,39.9);await approach(7.5,39.9);await approach(7.5,36.68,3.);aim(r.TICKET);await wait(.2);report_shop('counter')
	check(r.cursor=='ticket' and g.action=='lane' and not g.trace.has('repair_slip'),'ticket prompt in shop')
	key(KEY_E);await wait(.1);report_shop('read')
	check(g.trace.get('repair_slip',false) and g.hud.sub.contains('红线') and g.hud.sub.contains('月牙'),'two marks read at counter')
	await approach(7.5,39.9,3.);check(g.body.position.z>39. and r.cursor=='','shop door exit resets cursor');await approach(0,39.9)
func enter_shop():
	await approach(0,20.66,20.);await approach(-9.,20.66);await approach(-9.,17.54,3.);aim(g.village.repair.ROW);await wait(.2)
	report_shop('row');check(g.village.repair.cursor=='row' and g.action=='lane' and g.body.position.z<18.,'workshop door and prompt')
func exit_shop():
	await approach(-9.,20.66,3.);check(g.body.position.z>20. and not g.village.repair.open and g.village.repair.cursor=='','workshop door exit resets selection');await approach(0,20.66)
func check_tools(full:bool)->bool:
	var r=g.village.repair
	return r.tools[0].visible and r.tools[1].visible==full and r.tools[2].visible and r.claimed!=full and g.trace.get('borrowed_lamp',false)!=full
func shop(which:String):
	start_scene(which);var r=g.village.repair
	if which=='backtrack':
		await enter_shop();key(KEY_E);await wait(.14);key(KEY_2);await wait(.14);report_shop('guess_before_slip')
		check(r.open and check_tools(true) and not r.light.visible and g.hud.sub.contains('先去便民商店'),'guessing 2 without slip rejected')
		await exit_shop();key(KEY_2);key(KEY_L);check(check_tools(true) and not r.light.visible,'outside cannot collect or light')
	await ticket();await enter_shop()
	key(KEY_2);await wait(.12);check(check_tools(true),'selection only after E')
	key(KEY_E);await wait(.1);key(KEY_1);await wait(.1);report_shop('wrong_1')
	check(r.open and check_tools(true) and not r.light.visible and g.hud.sub.contains('不对'),'wrong 1 leaves three available')
	key(KEY_3);await wait(.1);report_shop('wrong_3')
	check(r.open and check_tools(true) and not r.light.visible and g.hud.sub.contains('不对'),'wrong 3 leaves three available')
	key(KEY_E);await wait(.1);key(KEY_2);check(not r.open and check_tools(true),'put down and number key ignored')
	key(KEY_E);await wait(.1);aim(Vector3(-9,1.4,23));await wait(.14);key(KEY_2)
	check(not r.open and check_tools(true),'turn away closes choice')
	aim(r.ROW);await wait(.1);key(KEY_E);await wait(.12);key(KEY_2);await wait(.15);report_shop('claimed')
	check(check_tools(false) and not r.open and r.light.visible,'correct 2 removes only the center torch')
	key(KEY_2);key(KEY_E);key(KEY_L);await wait(.1);check(check_tools(false) and not r.light.visible and not r.open,'cannot reclaim, L turns off')
	key(KEY_L);await wait(.1);check(r.light.visible,'L turns back on')
	await exit_shop();await approach(0,9.36,8.);aim(g.GATE);await wait(.25);key(KEY_E);key(KEY_E);await wait(1.75)
	check(g.gate_open and not g.opening,'front gate double E opens once')
	await approach(0,3.24,4.);await approach(-2.48,3.24,3.);aim(g.FACE);await wait(.25)
	check(g.greeted,'greeting after optional route');await approach(-.71 if which=='backtrack' else .94,3.24,3.);aim(EYE)
	var ready=await until(func():return g.secret!=null,20.);check(ready,'phone unlocked')
	if not ready:return
	s=g.secret;last_feet=s.feet;await wait(.2);snap('after_shop')
	if which=='backtrack':
		key(KEY_F);key(KEY_L);check(r.light.visible,'L ignored during phone call')
		check(await until(func():return s.mode=='caught',12.),'caught with borrowed lamp')
		key(KEY_L);await wait(.7);key(KEY_R);await wait(.9);report_shop('retry')
		check(s.retries==1 and check_tools(false) and r.light.visible and g.trace.get('repair_slip',false) and g.can_call and not g.answered and not FileAccess.file_exists(Book.test_path),'retry preserves lamp, ticket and inventory without saving early')
		key(KEY_L);await wait(.1);check(not r.light.visible,'L still active after retry');key(KEY_L)
		await approach(.94,3.24,3.);aim(EYE);await wait(.2)
	await tail();await hall()
	if g.chapter_id!=2:return
	var state=g.book.entry.state
	check(state.get('repair_slip',false) and state.get('borrowed_lamp',false) and state.get('phone_retries')==int(which=='backtrack'),'chapter-2 save contains lamp and correct retry count')
	key(KEY_L);await wait(.2);check(not r.light.is_visible_in_tree(),'lamp disabled in chapter 2')
	if which=='shop':await revisit('continuous')
	var hash_before=FileAccess.get_sha256(Book.test_path)
	s=null;g.queue_free();await process_frame;await process_frame
	set_meta('again',true);g=Main.instantiate();root.add_child(g);current_scene=g
	check(g.book.path==Book.test_path and g.book.entry.get('chapter')==2,'fresh session isolated slot')
	g.set_mode('title');g.hud.sel=0;key(KEY_ENTER);await wait(3.);report_shop('continue')
	check(g.chapter_id==2 and g.trace.get('borrowed_lamp',false) and not g.village.repair.light.visible and FileAccess.get_sha256(Book.test_path)==hash_before,'Continue reads saved flags and keeps lamp off')
	issue(g.trace.get('borrowed_lamp',false) and not g.village.repair.claimed and g.village.repair.tools[1].is_visible_in_tree(),'Continue restores borrowed_lamp but center torch reappears')
	if which=='shop':await revisit('continued')
func revisit(phase:String):
	revisiting=true
	var r=g.village.repair
	await approach(0,1.65,3.);await approach(0,9.4,5.);await approach(0,20.66,7.);await approach(-9.,20.66,6.);await approach(-9.,17.54,3.);aim(r.ROW);await wait(.28)
	var reached=g.cam.global_position.distance_to(r.ROW)<1.97 and g.faces(r.ROW,.89)
	report_shop(phase+'_at_row');check(reached and g.chapter_id==2,'walked back to workshop in chapter 2 '+phase)
	key(KEY_E);key(KEY_2);key(KEY_L);await wait(.2);check(not r.light.visible and not r.open and g.trace.get('borrowed_lamp',false),'no second pickup in chapter 2 '+phase)
	revisiting=false
func shop_doors():
	start_scene('doors')
	for shop_data in [[7.5,39.9,36.68],[-9.,20.66,17.54]]:
		var x:float=shop_data[0];var z:float=shop_data[1];var inside:float=shop_data[2]
		await approach(0,z,16.);await approach(x-1.08,z,7.)
		drive(0,-1,true);await wait(1.2);stop();await wait(.22)
		print('DOOR jamb=',x,' blocked=',g.body.position,' stamina=',g.stride.stamina)
		check(g.body.position.z>z-1.09 and g.body.position.z<z-.63,'offset sprint stopped at shop jamb '+str(x))
		await approach(x,z,2.);await approach(x,inside,3.)
		check(g.body.position.z<inside+.16,'align and enter '+str(x))
		var r=g.village.repair
		aim(r.TICKET if x>0 else r.ROW);await wait(.2);key(KEY_E);await wait(.18)
		if x<0:check(r.open,'row active before door exit')
		drive(0,1,true);await until(func():return g.body.position.z>z,2.5);stop();await wait(.3);report_shop('outside_'+str(x))
		check(g.body.position.z>z and not r.open and not r.claimed,'sprint out resets choice '+str(x))
		key(KEY_2);check(not r.claimed,'number at doorway cannot pick up '+str(x))
		await approach(x,z,1.3);await approach(0,z,7.)
	await approach(0,9.3,7.);aim(g.GATE);await wait(.25);key(KEY_E);drive(0,-1,true);await wait(.78);stop();await wait(.19)
	print('DOOR main opening=',g.opening,' player=',g.body.position,' gate=',g.gate_open)
	check(g.opening and not g.gate_open and g.body.position.z>8.39,'closed collision kept mid-swing')
	await wait(.75);await approach(0,6.2,2.3);check(g.gate_open and g.body.position.z<6.45,'walk through after full opening')
func run():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!='headless' or args.size()!=5 or args[0]!='--night-test' or not args[4].is_valid_filename():print('ABORT headless + isolated test only');quit(2);return
	fps=int(args[3]);dir=get_script().resource_path.get_base_dir().path_join(args[4]);dir=ProjectSettings.globalize_path(dir).simplify_path()
	print('RUN ',args,' dir=',dir,' version=',ProjectSettings.get_setting('application/config/version'),' physics=',Engine.physics_ticks_per_second)
	timeline=FileAccess.open(dir.path_join('timeline.csv'),FileAccess.WRITE)
	timeline.store_line('case,frame,secret_s,state,player,grandma,lead,visible,input,sprint,call,dial,ring,answered,sms,open,opening,menu,alert,cancels,retries,escapes,dial_s,banner,hint,supper,subtitle_left,subtitle,crouch,gate_time,source')
	match args[2]:
		'road':
			await setup('road',START,true);await tail();await hall()
		'redial':
			await setup('redial',Vector3(3.4,.01,9.2));await tail(true);await go(0,9.2,4.);await go(0,5.2,6.);await hall()
		'shop','backtrack':await shop(args[2])
		'doors':await shop_doors()
		'sms':await sms()
		'flank':await flank()
		'late','east','west','stand','double':await chase(args[2])
		_:print('ABORT unknown suite');quit(2);return
	print('PROMPT ',label,' stale_frames=',stale_frames,' first=',first_stale,' seconds=',float(stale_frames)/fps)
	check(stale_frames==0,'no close prompt while already shut')
	timeline.close();s=null;g.queue_free();await process_frame;await process_frame
	print('END checks_failed=',errors,' frames=',t)
	quit(1 if errors else 0)
