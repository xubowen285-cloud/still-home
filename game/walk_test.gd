extends Node
var g
var shortcut:=false
var ticks:=0
var fail:=false
var frames:Array[float]=[]
var last:int
var record:=false
var output:=''
var phase:='load'
var bench:=false
var fast:=false
var transcript:Array[String]=[]
var previous_line:=''
var play_seconds:=0.0

func _process(dt):
	var now=Time.get_ticks_usec()
	if record and last>0 and not get_tree().paused:
		frames.append((now-last)*.001)
		play_seconds+=dt
	if g and not g.hud.sub.is_empty() and g.hud.sub!=previous_line:
		previous_line=g.hud.sub
		transcript.append(previous_line)
	last=now
	ticks+=1
	if ticks>60000: bad('timeout '+phase)

func bad(msg):
	if fail:return
	fail=true
	print('FAIL ',msg,' position ',g.body.position,' action ',g.action)
	get_tree().quit(2)

func wait(t:float):
	await get_tree().create_timer(t,true).timeout

func shot(name:String):
	if bench or fast:return
	print('SHOT ',name,' engine_frame=',Engine.get_process_frames(),' play_s=',snappedf(play_seconds,.01))
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	img.save_jpg(output+'/'+name+'.jpg',.95)
	img.resize(900,506,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(output+'/s_'+name+'.jpg',.91)

func aim(at:Vector3):
	var v=g.cam.global_position.direction_to(at)
	g.body.rotation.y=atan2(-v.x,-v.z)
	g.pitch=asin(v.y)
	await get_tree().process_frame
	await get_tree().process_frame

func walk(x:float,z:float):
	var d=Vector2(x,z)
	var t=0.0
	while not fail:
		var delta=d-Vector2(g.body.position.x,g.body.position.z)
		if delta.length()<(.32 if g.test_sprint else .106):break
		if g.chapter_id!=1 or g.changing:bad('chapter changed while walking');return
		if t>38:bad('blocked '+str(d));return
		var dir=delta.normalized()
		g.body.rotation.y=lerp_angle(g.body.rotation.y,atan2(-dir.x,-dir.y),.13)
		g.pitch=lerpf(g.pitch,-.073,.12)
		var v=g.body.basis.inverse()*Vector3(dir.x,0,dir.y)
		g.test_motion=Vector2(v.x,v.z)
		await get_tree().physics_frame
		t+=get_physics_process_delta_time()
	g.test_motion=Vector2.ZERO
	await wait(.24)

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)

func compare_ticket():
	var v=g.village
	var ticket=v.bus_ticket
	if not ticket.ready_to_play:bad('missing route or timetable');return
	await walk(-1.04,52.70)
	await aim(v.NOTICE);await wait(.12);key(KEY_E)
	if not ticket.seen_sign:bad('read timetable');return
	for point in [Vector2(-1.34,53.83),Vector2(-2.94,53.83),Vector2(-2.94,53.24)]:
		await walk(point.x,point.y)
		if fail:return
	await aim(v.NOTICE);await wait(.12)
	if v.cursor=='bus':bad('read timetable through back of sign');return
	await aim(ticket.MAP);await wait(.12);key(KEY_E)
	if not ticket.unfolded:bad('ticket not opened');return
	await wait(.2);await shot('ticket_front')
	key(KEY_T);key(KEY_ENTER)
	if ticket.errors!=1 or g.trace.has(ticket.KEY):bad('blind solve');return
	await wait(.65)
	for i in 4:key(KEY_LEFT)
	key(KEY_T)
	for i in 4:key(KEY_RIGHT)
	key(KEY_ENTER)
	if not g.trace.get(ticket.KEY,false):bad('ticket comparison');return
	await wait(.2);await shot('ticket_solved')
	key(KEY_E)
	for point in [Vector2(-2.94,53.86),Vector2(-1.29,53.86),Vector2(0,53.86)]:
		await walk(point.x,point.y)
		if fail:return
	print('PASS TICKET front-only, wrong punch, corrected, closed')

func visit_west():
	phase='west'
	await walk(0.,48.5)
	g.test_sprint=true
	await walk(-38.6,48.5)
	g.test_sprint=false
	await walk(-39.63,44.33)
	if fail:return
	var cloth=g.village.linen
	await aim(cloth.AT);await wait(.25)
	if g.village.cursor!='linen' or g.action!='lane':bad('no bedding interaction');return
	await shot('quilt_before')
	var n:=1 if '--once' in OS.get_cmdline_user_args() else 3
	for i in n:
		key(KEY_E);key(KEY_E)
		if i+1<n:await wait(.38)
	if cloth.taps!=n:bad('repeated bedding input');return
	await wait(.50)
	key(KEY_ESCAPE);await wait(.35);key(KEY_ESCAPE)
	if cloth.returned!=0:bad('pause advanced quilt');return
	await wait(1.33);await shot('quilt_pressure')
	await wait(2.0);await shot('quilt_after')
	key(KEY_E)
	if not cloth.done or cloth.returned!=n or g.trace.get(cloth.MARK,0)!=n:bad('quilt feedback');return
	await walk(-38.6,48.5)
	await walk(0.,48.5)
	if fail:return
	print('PASS WEST round trip; taps=',n)
	phase='gate'

func run(game):
	g=game
	shortcut='--short' in OS.get_cmdline_user_args()
	bench='--bench' in OS.get_cmdline_user_args()
	fast=DisplayServer.get_name()=='headless'
	output=ProjectSettings.globalize_path('user://walk') if OS.has_feature('editor')==false else ProjectSettings.globalize_path('res://../qa')
	DirAccess.make_dir_recursive_absolute(output)
	await get_tree().process_frame
	print('TEST ',shortcut,' ',get_viewport().get_texture().get_size() if not fast else Vector2.ZERO,' bench=',bench,' audio=',g.sound.bank.size())
	if not g.sound.loaded:bad('mixer');return
	for id in ['wind','fire','dog','insect','step_path','step_cement','step_wood','step_soil','wood_tick','incense','coffin','radio_key','pump','tv','window','chop','gate','buzz','dial','connect','hangup',g.sound.aliases.grandma,g.sound.aliases.father,g.sound.aliases.father2]:
		if not g.sound.warm([id],id in ['wind','fire']):bad('missing sound '+id);return
	if not g.sound.yard or not g.sound.fire:bad('ambient loops');return
	if not g.get_node('HorrorDirector').core:bad('director');return
	await wait(1.65)
	await shot('title')
	key(KEY_DOWN);key(KEY_DOWN);key(KEY_ENTER)
	if g.mode!='settings':bad('settings');return
	key(KEY_LEFT);key(KEY_RIGHT)
	var preset=g.quality
	for slot in [1,5,6,7,8,9,10]:
		g.hud.sel=slot
		key(KEY_LEFT)
		if slot in [5,6,7,8] and not is_equal_approx(g.channels[slot-5],.9):bad('mixer level');return
		if slot==9 and not (g.light.calm and g.calm):bad('calm mode');return
		if slot==10 and g.quality!=posmod(preset-1,3):bad('quality');return
		if slot in [1,9,10]:
			await wait(.16)
			await shot('options_'+str(slot))
		key(KEY_RIGHT)
	if g.quality!=preset:bad('quality restore');return
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	await wait(.42)
	await shot('sms')
	key(KEY_E);key(KEY_TAB)
	if not g.hud.phone:bad('reopen SMS');return
	key(KEY_TAB);key(KEY_ESCAPE)
	if not get_tree().paused:bad('pause');return
	await wait(.3)
	key(KEY_ESCAPE)
	phase='gate'
	record=true
	await shot('bus')
	if '--ticket' in OS.get_cmdline_user_args():
		await compare_ticket()
		if fail:return
	if '--linen' in OS.get_cmdline_user_args():
		await visit_west()
		if fail:return
	if '--village' in OS.get_cmdline_user_args():
		await aim(Vector3(-3.6,1.4,53.05));await wait(.85);await shot('station')
		await aim(Vector3(0,1.51,45.))
	if '--mark' in OS.get_cmdline_user_args():
		g.test_sprint=true
		await walk(0,43.3);g.test_sprint=false
		print('MOV sprint stamina=',g.stride.stamina)
		await shot('run')
	await walk(0,39.8);await shot('store')
	if '--village' in OS.get_cmdline_user_args():
		await aim(Vector3(7.5,1.75,37.));await wait(.95);await shot('storefront')
		for pt in [Vector2(7.5,39.9),Vector2(7.5,36.68),Vector2(7.5,39.9),Vector2(0,39.9)]:
			await walk(pt.x,pt.y)
			if fail:return
			if pt.y<37.:
				await aim(Vector3(7.,1.46,34.));await shot('inside_shop')
				await aim(g.village.repair.TICKET);key(KEY_E);await shot('ticket')
				if not g.trace.get('repair_slip',false):bad('counter slip');return
		print('PASS MAP shop in/out')
		if '--revisit' in OS.get_cmdline_user_args():
			await walk(-2.,39.9)
			await walk(2.05,39.94)
			if fail:return
			await aim(Vector3(7.5,1.6,37.6))
			await wait(maxf(.01,1.35-g.shop_shock.age));await shot('shop_swing')
			await wait(1.32);await shot('shop_rack')
			await wait(3.)
			if g.shop_shock.phase!='spent' or g.shop_shock.strikes!=1:bad('shop return '+g.shop_shock.phase);return
			print('PASS SHOP visit, leave, return and strike')
			await walk(0.,39.9)
			if fail:return
			if '--outer-only' in OS.get_cmdline_user_args():
				print('PASS OUTER return to lane')
				get_tree().quit()
				return
	await walk(0,26.7);await shot('cross')
	if '--village' in OS.get_cmdline_user_args():
		for pt in [Vector2(0,20.66),Vector2(-9.,20.66),Vector2(-9.,17.54),Vector2(-9.,20.66),Vector2(0,20.66)]:
			await walk(pt.x,pt.y)
			if fail:return
			if absf(pt.x)<.1 and not g.trace.get('borrowed_lamp',false):
				await aim(Vector3(-9.,1.75,17.));await wait(.85);await shot('garagefront')
			if pt.y<18.:
				await aim(Vector3(-9.,1.53,15.));await shot('workshop')
				await aim(g.village.repair.ROW);key(KEY_E);await wait(.25);await shot('choose')
				key(KEY_1);await wait(.25)
				if g.village.repair.claimed:bad('false match');return
				key(KEY_2);await wait(.18)
				if not g.village.repair.light.visible:bad('no torch');return
				key(KEY_L)
				if g.village.repair.light.visible:bad('L toggle');return
				print('PASS slip, wrong match, correct match, light switch')
		print('PASS MAP workshop in/out')
	await walk(0,12.9);await shot('lane')
	await walk(0,9.46)
	await aim(g.GATE)
	if g.action!='gate':bad('gate');return
	await shot('gate')
	key(KEY_E);key(KEY_E)
	await wait(1.8)
	await walk(0,6.52)
	await shot('yard')
	if '--village' in OS.get_cmdline_user_args():
		for point in [Vector2(0,1.34),Vector2(1.63,1.42),Vector2(2.35,1.32),Vector2(4.72,1.32),Vector2(5.79,1.22),Vector2(5.98,4.51),Vector2(6.04,9.62),Vector2(1.88,9.63)]:
			await walk(point.x,point.y)
			if fail:return
			print('MAP OUT ',g.body.position,' floor=',g.body.is_on_floor())
			if is_equal_approx(point.x,5.79):await shot('east')
		await aim(g.village.BREAKER)
		if g.action!='lane':bad('missing breaker');return
		key(KEY_E);await wait(.32);await shot('breaker')
		if g.village.circuit:bad('circuit open');return
		key(KEY_E)
		if not g.village.circuit:bad('circuit restored');return
		await walk(0,9.59);await walk(0,5.77)
		print('PASS MAP first east loop, breaker off/on, floor=',g.body.is_on_floor())
	if '--mark' in OS.get_cmdline_user_args():
		await walk(.28,.93);await wait(1.);await aim(g.memory_chain.LOW)
		if g.action!='memory':bad('old marks');return
		key(KEY_E);await wait(3.3);await aim(g.memory_chain.HIGH)
		if g.action!='memory':bad('high mark');return
		key(KEY_E);await wait(2.7);await shot('height')
		if not g.trace.get('house_height_mark',false):bad('missing mark');return
		print('PASS MARK signed')
		await walk(0,.89)
	if not shortcut:
		phase='altar'
		await walk(0,-1.84)
		await aim(g.PHOTO)
		await wait(.86)
		await shot('altar')
		if not g.seen or g.action!='altar':bad('altar');return
		key(KEY_E)
		await wait(3.1)
		if not g.incense._offered or g.incense._sticks.size()!=3:bad('incense');return
		await shot('incense')
		await walk(0,3.24)
	else:await walk(0,3.24)
	phase='stove'
	await walk(-2.42,3.24)
	await aim(g.FACE)
	await wait(.29)
	await shot('cut')
	await wait(2.82)
	await shot('grandma')
	await wait(1.1)
	await shot('grandma2')
	if not bench and not fast:
		g.cam.fov=39.
		await aim(Vector3(-3.1,1.34,2.19))
		await shot('details')
		g.cam.fov=66.
	var waiting:=0.0
	while not g.can_call and waiting<12:
		await wait(.1)
		waiting+=.1
	if not g.greeted or not g.can_call or g.seen==shortcut:bad('kitchen');return
	phase='call'
	var args=OS.get_cmdline_user_args()
	var run_away='--escape' in args;var get_caught='--caught' in args
	var route='caught' if get_caught else 'escape' if run_away else 'quiet'
	var pursuit=g.secret
	if not pursuit:bad('missing threat');return
	await walk(0,3.24)
	await walk(0,5.25);await aim(g.FACE)
	if run_away or get_caught:
		await aim(Vector3(-2.04,1.36,3.08))
		key(KEY_F);await wait(.46);await shot('listen')
		var limit=0.
		while pursuit.mode!='chase' and limit<7.:
			await wait(.05);limit+=.05
		if not pursuit.exposure or g.calling or not g.can_call:bad('not spotted');return
		await wait(1.36 if get_caught else .46);await shot('chase')
		if get_caught:
			await aim(Vector3(-1.18,1.23,3.38));await wait(.64);await shot('approach')
			limit=0.
			while pursuit.mode!='caught' and limit<12.:
				await wait(.1);limit+=.1
			if pursuit.mode!='caught':bad('never caught');return
			await wait(.14);await shot('reach');await wait(.91);await shot('caught');key(KEY_R);await wait(1.)
			if pursuit.mode!='home' or pursuit.retries!=1 or pursuit.exposure or not g.can_call or g.answered or g.calling:bad('bad retry');return
			if not g.book.entry.is_empty() or g.light.phone:bad('checkpoint pollution');return
			await shot('retry');await walk(0,3.24);await walk(0,5.25)
		else:g.test_sprint=true
	await walk(0,9.17 if run_away else 9.38)
	g.test_sprint=false
	if run_away:
		await aim(g.GATE);key(KEY_R);await wait(.95)
		if g.gate_open:bad('close gate');return
		await shot('shut');key(KEY_C)
	if run_away:
		await walk(-.95,9.69);await walk(-1.02,11.53);await walk(-3.29,11.58)
	else:await walk(2.42,9.38)
	await aim(Vector3(.15,1.3,8.23))
	if run_away:
		await shot('cover')
		var limit=0.
		while pursuit.alert and limit<33.:
			await wait(.1);limit+=.1
		if pursuit.alert or pursuit.escapes!=1 or pursuit.retries!=0:bad('could not escape');return
		key(KEY_C)
	if not run_away and not get_caught:
		key(KEY_F);await wait(.48);key(KEY_TAB);await wait(.15)
		if g.calling or not g.can_call or g.dialing:bad('cancel dial');return
		key(KEY_F);await wait(g.sound.length('dial')+1.03);key(KEY_TAB);await wait(.29)
		if g.calling or g.light.phone or not g.can_call:bad('cancel connected');return
	key(KEY_F);key(KEY_F);await wait(2)
	var save_t=pursuit.dial_time
	key(KEY_ESCAPE);await wait(.45);key(KEY_ESCAPE)
	if absf(pursuit.dial_time-save_t)>.001:bad('pause call');return
	await wait(g.sound.length('dial')+4.22);await shot('father')
	var timeout=0.0
	while not g.answered and timeout<30.:
		await wait(.25);timeout+=.25
	if not g.answered or g.calling or pursuit.exposure!=run_away:bad('answer truth');return
	if run_away:await walk(-.85,11.58)
	await walk(0,9.38)
	if not g.gate_open:
		await aim(g.GATE);key(KEY_R);await wait(.98)
		if not g.gate_open:bad('open gate');return
	await walk(0,5.25);await aim(Vector3(-2.04,1.6,2.0))
	timeout=0.
	while not g.supper_called and timeout<5.:
		await wait(.15);timeout+=.15
	if not g.supper_called:bad('kitchen cue');return
	await walk(0,.54);await aim(Vector3(0,1.38,-2.))
	g.test_motion=Vector2(0,-1);timeout=0.
	while g.chapter_id==1 and timeout<5.:
		await wait(.25);timeout+=.25
	g.test_motion=Vector2.ZERO
	record=false
	if g.chapter_id!=2:bad('chapter transition');return
	if g.body.position.z>0.:bad('arrived outside supper');return
	if g.sound.quiet_now or g.sound.doors.gate<.99:bad('end ambience');return
	var disk=load('res://night_book.gd').new();disk.open(true)
	if disk.entry.get('chapter',0)!=2 or disk.entry.state.get('phone_seen')!=run_away or disk.entry.state.get('phone_retries')!=int(get_caught) or disk.entry.state.get('phone_escapes')!=int(run_away):bad('saved exposure');return
	if disk.entry.state.get('house_height_mark',false)!=('--mark' in OS.get_cmdline_user_args()):bad('cross chapter mark');return
	if disk.entry.state.get('bus_stamp_compared',false)!=('--ticket' in OS.get_cmdline_user_args()):bad('cross chapter ticket');return
	print('PASS SECRET route=',route,' seen=',pursuit.exposure,' cancels=',pursuit.cancelled,' escapes=',pursuit.escapes,' retries=',pursuit.retries,' disk=',disk.entry.chapter)
	var previous_idx:=-1
	for text in ['回来啦','爸明明说' if shortcut else '那张遗像','你不是说奶奶','她看见你','她刚才看见了' if run_away else '没有。','先别让她']:
		var found:=-1
		for i in transcript.size():
			if transcript[i].contains(text):
				if found>=0:bad('duplicate '+text);return
				found=i
		if found<=previous_idx:bad('dialogue '+text);return
		previous_idx=found
	for id in ['gate','grandma','father','father2']:
		if not g.sound.seen.has('c1.'+id):bad('missing playback '+id);return
	print('DIALOGUE ',transcript,' seconds=',snappedf(play_seconds,.01))
	await wait(2.32)
	await shot('supper_arrival')
	if bench and not fast and frames.size()>99 and '--wall-clock' in OS.get_cmdline_user_args():
		frames.sort()
		var n=maxi(1,ceili(frames.size()*.01))
		var worst=frames.slice(frames.size()-n)
		var fps=1000.0*frames.size()/frames.reduce(func(a,b):return a+b)
		var low=1000.0*worst.size()/worst.reduce(func(a,b):return a+b)
		print('CHAPTER 1 DIAGNOSTIC fps %.2f low %.2f count %d'%[fps,low,frames.size()])
	print('PASS route=',('shortcut' if shortcut else 'memorial'),' photo=',g.seen,' prayed=',g.prayed,' gate=',g.gate_open,' call=',g.calling,' end=',g.chapter_id)
	if '--full' in OS.get_cmdline_user_args():
		var run_all=load('res://night_test.gd').new()
		g.add_child(run_all)
		run_all.call_deferred('run',g)
		set_process(false)
		return
	get_tree().quit()
