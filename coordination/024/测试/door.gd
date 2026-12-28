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
func approach(x:float,z:float,timeout=15.,tol=.10):
	var ok=await go(x,z,timeout,false,tol);await wait(.19)
	if not ok:print('MISSED ',label,' goal=',Vector2(x,z),' pos=',g.body.position)
	return ok
func inside():
	start_scene('inside');await approach(0,9.48,25.);await approach(5.92,9.48,4.);await approach(5.93,1.30,5.);await approach(4.37,1.3,2.)
	await approach(4.18,2.86,2.);await approach(4.04,3.84,1.8,.07);await approach(0,3.86,4.5)
	check(absf(g.body.position.x)<.3 and not g.gate_open and not g.greeted,'side entry before gate or greeting')
	await approach(0,7.,2.8);await approach(.98,7.49,2.);aim(g.GATE);await wait(.25)
	var start:Vector3=g.body.position
	print('INSIDE pre=',start,' hint=',g.hud.hint,' action=',g.action)
	check(g.action=='gate' and start.x>.85 and start.z>7.25 and not g.gate_open,'E offered from inside swing area')
	key(KEY_E);await wait(1.34);print('INSIDE mid=',g.body.position,' gate=',g.gate_open,' opening=',g.opening)
	var max_move=0.;var prior_pos:Vector3=g.body.position
	for i in 35:
		await physics_frame
		var d=prior_pos.distance_to(g.body.position);max_move=maxf(max_move,d);prior_pos=g.body.position
	print('INSIDE post=',g.body.position,' gate=',g.gate_open,' max_physics_step=',max_move,' drift=',start.distance_to(g.body.position))
	issue(g.gate_open and start.distance_to(g.body.position)>.1,'opening E from inside displaces stationary player')
	check(g.gate_open,'gate opens from inside')
	await approach(0,6.76,2.);await approach(0,9.36,2.);check(g.body.position.z>9.,'exit through opened front gate after backing off')
func threshold():
	start_scene('threshold');await approach(0,9.4,26.);aim(g.GATE);await wait(.2);key(KEY_E);await wait(1.75)
	await approach(0,3.24,4.);await approach(-2.48,3.24,2.);aim(g.FACE);await wait(.25)
	await approach(0,3.24,2.);await approach(0,9.20,4.);aim(g.GATE)
	var ready=await until(func():return g.secret!=null,17.);check(ready,'walked out during greeting')
	if not ready:return
	s=g.secret;last_feet=s.feet;await wait(.2);key(KEY_R);await wait(.8);snap('shut')
	check(not g.gate_open,'closed from street')
	drive(0,-1);await wait(1.);stop();await wait(.2);aim(g.GATE);await wait(.2);key(KEY_R);await wait(.2);snap('pressed_against_gate')
	check(not g.gate_open and g.hud.hint.contains('退开') and not g.opening,'correct blocked R message against outside of door')
	await approach(0,9.13,1.3);aim(g.GATE);await wait(.2);key(KEY_R);await wait(.65);snap('reopened')
	check(g.gate_open and not g.hud.hint.contains('退开'),'backing off allows R and clears hint')
	await approach(0,6.25,2.5);check(g.body.position.z<6.5,'pass gate after R')
func run():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!='headless' or args.size()!=5 or args[0]!='--night-test' or not args[4].is_valid_filename():print('ABORT headless + isolated test only');quit(2);return
	fps=int(args[3]);dir=get_script().resource_path.get_base_dir().path_join(args[4]);dir=ProjectSettings.globalize_path(dir).simplify_path()
	print('RUN ',args,' dir=',dir,' version=',ProjectSettings.get_setting('application/config/version'),' physics=',Engine.physics_ticks_per_second)
	timeline=FileAccess.open(dir.path_join('timeline.csv'),FileAccess.WRITE)
	timeline.store_line('case,frame,secret_s,state,player,grandma,lead,visible,input,sprint,call,dial,ring,answered,sms,open,opening,menu,alert,cancels,retries,escapes,dial_s,banner,hint,supper,subtitle_left,subtitle,crouch,gate_time,source')
	match args[2]:
		'inside':await inside()
		'threshold':await threshold()
		_:print('ABORT unknown suite');quit(2);return
	print('PROMPT ',label,' stale_frames=',stale_frames,' first=',first_stale,' seconds=',float(stale_frames)/fps)
	check(stale_frames==0,'no close prompt while already shut')
	timeline.close();s=null;g.queue_free();await process_frame;await process_frame
	print('END checks_failed=',errors,' frames=',t)
	quit(1 if errors else 0)
