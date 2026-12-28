extends Node
var g
var fast=false
var changed=false
var failed=false
var args=OS.get_cmdline_user_args()
var stage=''
var since=0.
func _process(dt):
	since+=dt
	if since>80.:bad('timeout '+stage)
func bad(msg):
	if failed:return
	failed=true
	print('FAIL NIGHT ',msg,' stage=',stage,' chapter=',g.chapter_id,' hint=',g.hud.hint,' pos=',g.body.position,' sub=',g.hud.sub)
	get_tree().quit(3)
func mark(s):
	stage=s;since=0.;print('NIGHT ',stage)
func key(code,down=true):
	var ev=InputEventKey.new();ev.keycode=code;ev.pressed=down;g._input(ev)
func tap(code=KEY_E):key(code);key(code,false)
func button(code,pressed=true):
	var e=InputEventMouseButton.new();e.button_index=code;e.pressed=pressed;g._input(e)
func wait(dt):await get_tree().create_timer(dt,true).timeout
func shot(id):
	if fast:return
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var base='user://walk/' if not OS.has_feature('editor') else 'res://../qa/'
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	img.save_jpg(ProjectSettings.globalize_path(base+'night_'+id+'.jpg'),.94)
	img.resize(832,468,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path(base+'n_'+id+'.jpg'),.92)
func approach(spot:Vector3,target:Vector3):
	var dest=Vector2(spot.x,spot.z)
	var started=since
	while not failed:
		var delta=dest-Vector2(g.body.position.x,g.body.position.z)
		if delta.length()<.089:break
		if since-started>8.:bad('walk '+str(spot));return
		var dir=delta.normalized()
		g.body.rotation.y=lerp_angle(g.body.rotation.y,atan2(-dir.x,-dir.y),.17)
		var local=g.body.basis.inverse()*Vector3(dir.x,0,dir.y)
		g.test_motion=Vector2(local.x,local.z)
		await get_tree().physics_frame
	g.test_motion=Vector2.ZERO
	await wait(.22)
	var v=g.cam.global_position.direction_to(target)
	g.body.rotation.y=atan2(-v.x,-v.z);g.pitch=asin(v.y)
	await wait(.15)
func run(host):
	g=host
	fast=DisplayServer.get_name()=='headless' or '--bench' in args
	changed='--short' in args
	await wait(1.3)
	if '--book' in args:
		await verify_book()
		return
	if g.mode=='title':
		await shot('menu')
		var ch=6 if '--drive' in args else (5 if '--sleep' in args else (4 if '--tape' in args else 2))
		var entry={'suspicion':0,'replaced':changed} if ch==6 else {'suspicion':0}
		if ch==2 and '--meal-seen' in args:entry.merge({'phone_seen':true,'phone_escapes':1,'phone_retries':1})
		g.start_from(ch,entry)
		await wait(1.15)
	if g.chapter_id<4:
		var meal=preload('res://supper_walk.gd').new()
		for ch in [2,3]:
			if g.chapter_id!=ch:bad('arrival');return
			var p=g.part
			for i in 8:
				mark(str(ch)+'/'+str(i))
				if p.step!=i:bad('step');return
				if not g.locked:
					if ch==3 and i==0:await approach(Vector3(.04,.19,-1.23),p.target())
					await approach(p.spot(),p.target())
				await wait(.19)
				if not p.available():bad('missing prompt');return
				if ch==2 and i==4:
					if not await meal.supper(self,p):return
				elif ch==3 and i==5:
					tap()
					if not await meal.walk(self,p):return
					continue
				elif p.hold_step():
					key(KEY_E);await wait(.35);key(KEY_E,false);await wait(.52)
					if p.step!=i or p.busy>0:bad('premature');return
					key(KEY_E);await wait(1.72);key(KEY_E,false)
				else:tap()
				if p.busy<=0:bad('no action');return
				await wait(.8)
				if i in [0,2,4,5,6,7]:await shot('c%d_%d'%[ch,i])
				while g.chapter_id==ch and p.step==i and not g.changing:await wait(.08)
			if ch==3 and '--meal-only' in args:
				print('PASS chapters 2+3 ',g.trace)
				get_tree().quit()
				return
			while g.chapter_id==ch:await wait(.2)
			await wait(1.05)
	if g.chapter_id==4:
		mark('cabinet')
		var p=g.part
		await shot('room')
		for id in ['glass','photo','bracelet','tape','bed','door','tv']:
			var spot={'bed':Vector3(23.98,.01,.18),'door':Vector3(24,.01,.79),'tv':Vector3(-1.88,.19,-2.2)}.get(id,Vector3(24.3,.01,-.66))
			await approach(spot,p.POINTS[id]);await wait(.3)
			if p.aim!=id:bad('aim '+id+' got '+p.aim);return
			tap();await wait(1.08)
			if id=='bracelet':await shot('locket')
		mark('tape')
		await wait(3.);tap(KEY_SPACE);var start=p.seconds;var frozen=p.tvglow.light_energy;await wait(.5)
		if not p.paused or absf(start-p.seconds)>.01:bad('pause tape');return
		if not is_equal_approx(frozen,p.tvglow.light_energy):bad('tv light drifts while paused');return
		await shot('freeze')
		tap(KEY_SPACE);key(KEY_R);await wait(.55);key(KEY_R,false)
		if p.seconds>=start:bad('rewind tape');return
		if not is_equal_approx(p.tvglow.light_energy,.006+.062*p.film.crt.get_shader_parameter('luminance')):bad('tape spill');return
		while p.seconds<12.:await wait(.1)
		await shot('vhs')
		if not await preload('res://tape_walk.gd').new().solve(self,p):return
		if not is_equal_approx(p.tvglow.light_energy,.006):bad('tape blackout');return
		print('PASS TV hold, rewind, black')
		tap();await wait(2.)
	if g.chapter_id==5:
		mark('sleep')
		var p=g.part
		await shot('phone');tap();await wait(.56)
		button(MOUSE_BUTTON_RIGHT)
		for j in 8:button(MOUSE_BUTTON_WHEEL_UP)
		while p.phase!='cover':await wait(.15)
		await shot('pillow');button(MOUSE_BUTTON_RIGHT,false)
		if p.opening>0.:bad('eyes');return
		key(KEY_Q);await wait(1.1);key(KEY_Q,false)
		if changed:
			button(MOUSE_BUTTON_RIGHT)
			for j in 7:button(MOUSE_BUTTON_WHEEL_UP)
		await wait(4.6);await shot('watch');button(MOUSE_BUTTON_RIGHT,false)
		while p.phase!='choice':await wait(.15)
		key(KEY_Q if changed else KEY_E);await wait(.55);key(KEY_Q if changed else KEY_E,false);await wait(.45)
		if p.phase!='choice' or g.trace.has('replaced'):bad('could not change choice');return
		tap(KEY_ESCAPE);await wait(.45);tap(KEY_ESCAPE)
		key(KEY_E if changed else KEY_Q);await wait(1.7);key(KEY_E if changed else KEY_Q,false)
		while g.chapter_id==5:await wait(.16)
		if g.trace.get('replaced')!=changed:bad('outcome');return
		await wait(1.4)
	if g.chapter_id!=6:bad('dawn');return
	mark('dawn');await shot('gate')
	await approach(Vector3(.25,.02,8.67),g.part.DOOR);await wait(.45);await shot('door');tap();await wait(2.1)
	var d=g.part
	if not d.riding:bad('car');return
	if d.dad.face==null or d.dad.face.name!='father_face_neck' or d.child.actor.scene_file_path!='res://assets/hero.glb':bad('driver identity');return
	if d.wheel.mesh==null or d.bead.mesh==null or d.bun.mesh==null:bad('sedan props');return
	if not fast and d.trim.rear==null:bad('rear viewport');return
	await shot('road')
	d.yaw=1.39;d.tilt=-.22;await wait(.48);await shot('drive')
	if '--long' in args:
		mark('road 1');await wait(66.);mark('road 2')
		while d.t<107.35:await wait(.10)
		if '--full' in args:
			var solved:bool='--ticket' in args
			if g.trace.get('bus_stamp_compared',false)!=solved or not g.hud.sub.contains('早到五分钟' if solved else '路边那排树'):
				bad('ticket echo');return
			print('PASS DAWN ticket=',solved,' line=',g.hud.sub)
		await wait(21.)
	else:
		tap(KEY_F)
		if absf(d.t-132.)>.0001 or absf(d.miles-d.trim.distance_at(132.))>.001:bad('skip distance');return
	while d.t<132.:await wait(.05)
	print('NIGHT route distance at 132 s ',d.trim.distance_at(132.),' m')
	mark('breakfast');d.yaw=.87;d.tilt=-.48
	while d.t<143.82:await wait(.04)
	if not d.bun.visible or d.bun.position.distance_to(d.dad.grip().lerp(d.child.grip(),smoothstep(143.7,144.1,d.t)))>.001:bad('handoff');return
	await shot('handoff')
	while d.t<145.7:await wait(.08)
	if d.bun.position.distance_to(d.child.grip())>.001:bad('passenger grip');return
	await shot('cuff')
	d.yaw=1.33;d.tilt=-.19
	while d.t<171.8:await wait(.13)
	await shot('father')
	while g.mode!='end':await wait(.2)
	await wait(2.25);await shot('end')
	if g.save_error:bad('save');return
	if '--full' in args:
		var disk=load('res://night_book.gd').new();disk.open(true)
		if disk.history.size()!=1 or not disk.entry.is_empty() or disk.history[0].state.has('replaced') or disk.history[0].get('replaced')!=changed:bad('history');return
		if disk.history[0].state.get('bus_stamp_compared',false)!=('--ticket' in args):bad('ticket history');return
		disk.replay=true;disk.finish();disk.open(true)
		if disk.history.size()!=1:bad('replay mutated history');return
	print('PASS NIGHT outcome=',changed,' history=',g.book.history.size(),' version=',ProjectSettings.get_setting('application/config/version'))
	get_tree().quit()

func verify_book():
	var b=g.book
	var saved={'suspicion':2,'prayed':true,'window_angle':.27,'visited':{'tv':true}}
	if not b.checkpoint(5,saved):bad('checkpoint');return
	b.standalone=true
	if not b.checkpoint(4,{'suspicion':0}):bad('preview save');return
	var check=load('res://night_book.gd').new();check.open(true)
	if check.entry.chapter!=5 or check.extra.chapter!=4:bad('slot overlap');return
	g.book=check
	for option in ['推门回家','从晚饭开始']:
		g.hud.sel=g.title_choices().find(option);tap(KEY_ENTER);await wait(.2)
		if g.mode not in ['confirm','restart_meal'] or g.hud.point(g.hud.row(0).get_center())!=0:bad('menu shape');return
		tap(KEY_ESCAPE)
	g.hud.sel=0;tap(KEY_ENTER);await wait(1.2)
	if g.chapter_id!=5 or g.part.phase!='phone' or g.trace!=saved:bad('resume');return
	tap(KEY_ESCAPE);g.hud.sel=1;tap(KEY_ENTER)
	if g.mode!='settings':bad('bedroom settings');return
	g.hud.sel=1;tap(KEY_LEFT);tap(KEY_ESCAPE);tap(KEY_ESCAPE);await wait(.2)
	if g.mode!='play' or not is_equal_approx(g.cam.environment.tonemap_exposure,.9):bad('bedroom brightness');return
	print('PASS bedroom resumed at exposure 0.9')
	g.trace.replaced=true
	if not check.checkpoint(6,g.trace) or not check.finish(true):bad('finish');return
	for n in 6:
		check.checkpoint(5,{'suspicion':n});check.finish()
	check.open(true)
	if check.history.size()!=7 or check.history[-1].state!=saved or check.extra.chapter!=4 or check.history[-1].get('replaced')!=true or check.history[0].has('replaced'):bad('original state');return
	g.set_mode('title');g.hud.sel=g.title_choices().find('重玩装睡');tap(KEY_ENTER)
	await wait(.3);await shot('history')
	if g.mode!='history' or g.hud.sel!=0:bad('history menu');return
	g.hud.sel=5;tap(KEY_ENTER);g.hud.sel=1;tap(KEY_ENTER);await wait(1.2)
	if not check.replay or g.trace!=saved or g.part.phase!='phone':bad('old replay');return
	check.finish();check.open(true)
	if check.history.size()!=7 or check.history[0].state.suspicion!=5:bad('replay overwrote');return
	print('PASS BOOK checkpoint, separate slot, restart, 7 records, replay from page 2')
	get_tree().quit()
