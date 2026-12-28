extends SceneTree
var g
var c
var b
var r
var args:=OS.get_cmdline_user_args()
var name_case:=args[1]
var failed:=false
var checks:=0
var chops:=0
var speeches:=0
var hits:=[]
var rows:=[]
var old:=Vector3.INF
var old_bowl:=Vector3.INF
var old_head:=Quaternion.IDENTITY
var max_delta:=0.
var bowl_step:=0.
var head_step:=0.
var max_shift:=0.
var hand_error:=0.
var blade_pos:=Vector3.INF
var frame_count:=0
var movie:=false
var audio:={}
var aim_error:={}
var checks_at:=[]
func contacts()->Array:
	return r.events.filter(func(e):return e.what=="contact").map(func(e):return e.detail)
func observe_kitchen():
	# Separate render only. Player camera remains current for the director and audio.
	var screen:=SubViewport.new()
	screen.size=Vector2i(1152,648)
	screen.world_3d=g.get_world_3d()
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	var view:=Camera3D.new()
	screen.add_child(view)
	view.fov=62
	view.global_position=Vector3(-2.38,1.52,3.13)
	view.look_at(Vector3(-3.125,1.14,1.97))
	view.current=true
	var layer:=CanvasLayer.new()
	layer.layer=120
	root.add_child(layer)
	var tex:=TextureRect.new()
	layer.add_child(tex)
	tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.texture=screen.get_texture()
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	if failed:return
	checks+=1
	if ok:return
	failed=true
	print('FAIL ',msg,' state=',r.state,' ready=',r._ready,' impacts=',r.impacts,' off=',r.unseen,' allow=',r._allowed,' clear=',r._clear,' busy=',b.frame.get('busy'),' screen=',b.frame.get('blocked',{}).get('grandma'),' beat=',c.beat,' period=',c.period,' events=',r.events.slice(-4))
	quit(1)
func look(at:Vector3):
	var v:Vector3=g.cam.global_position.direction_to(at)
	g.body.rotation.y=atan2(-v.x,-v.z);g.pitch=asin(v.y)
func frame():
	await process_frame
	if failed:return
	frame_count+=1
	for slot in g.sound.slots:
		var key:String=slot.spec.get('id','')
		if key in ['blade_rest','bowl','grandma']:audio[slot.order]=key
	if not r.owns():return
	var root_at:Vector3=c.actor.global_position
	var dish:Vector3=c.bowl.global_position
	var sk:Skeleton3D=c.sk
	var head:Quaternion=sk.get_bone_global_pose(c.joints.head).basis.get_rotation_quaternion()
	if old.is_finite():
		max_delta=maxf(max_delta,root_at.distance_to(old))
		bowl_step=maxf(bowl_step,dish.distance_to(old_bowl))
		head_step=maxf(head_step,head.angle_to(old_head))
	old=root_at;old_bowl=dish;old_head=head
	max_shift=maxf(max_shift,root_at.distance_to(c.BASE))
	if r.motion>1.25:
		for side in [-1,1]:
			var k:='hand.L' if side==1 else 'hand.R'
			var wrist:=sk.to_global(sk.get_bone_global_pose(c.joints[k]).origin)
			var target:Vector3=dish+c.actor.global_basis*Vector3(side*.119,.047,-.057)
			hand_error=maxf(hand_error,target.distance_to(wrist))
	if r.motion>.55:
		if not blade_pos.is_finite():blade_pos=c.knife.global_position
		check(c.knife.global_position.distance_to(blade_pos)<.0001,'blade drift')
	var eye:Vector3=sk.to_global(sk.get_bone_global_pose(c.joints.head).origin)
	var forward:Vector3=sk.global_basis*sk.get_bone_global_pose(c.joints.head).basis*c.rest.head.basis.inverse()*Vector3.BACK
	rows.append([r.clock,r.state,r.motion,str(root_at),str(dish),str(r._aim),rad_to_deg(forward.angle_to(eye.direction_to(r._aim))),str(eye),str(forward),c.beat,c.period])
	if r.state in ['first','second'] and r.age>.95:
		var target:='door' if r._aim==r.targets.door else 'window'
		aim_error[target]=maxf(aim_error.get(target,0.),rows[-1][6])
	check(c.turn<0 and not g.greeted or r.state=='handoff' or c.requested,'no story motion')
func wait_frames(t:float):
	for i in ceili(t*float(name_case.get_slice('-',1))):await frame()
func until(phase:String,limit:=20.):
	for i in ceili(limit*float(name_case.get_slice('-',1))):
		if failed or r.state==phase:return
		await frame()
	check(false,'timeout '+phase)
func watch():look(c.BASE+Vector3.UP*1.29)
func away():look(Vector3(4.2,1.3,5.4))
func block():
	g.place(Vector3(-3.12,.08,2.56),Vector3(-3.12,1.40,4.9))
func doorway():
	g.place(Vector3(-1.18,.012,3.27),Vector3(4.2,1.3,5.4))
func greet():
	g.place(Vector3(-2.39,.08,3.22),g.FACE)
	await until('released',2.)
	check(g.greeted and c.requested and g.blade_down and g.lifted,'host receives current contact')
	await wait_frames(12.)
	check(speeches==1 and c.spoken and g.can_call and g.secret!=null,'one line then original chapter')
	check(b.core.story_seen.has('C104') and b.core.story_seen.has('C105'),'story bridge')
	check(audio.values().count('blade_rest')==1 and audio.values().count('bowl')==1 and audio.values().count('grandma')==1,'no duplicate audio')
	finish()
func interrupted():
	watch()
	await until('cook',2.)
	check(r.reason=='noticed' and contacts()==['blade_rest'],'notice before lift')
	check(not g.greeted and c.bowl.global_position.distance_to(c.BOWL)<.001,'bowl remains on table')
	away()
	await wait_frames(18.)
	check(r.rounds==1 and not r.owns(),'cooldown')
	await until('first',20.)
	check(r._first=='door','second round checks door first')
	block()
	await until('cook',5.)
	check(r.reason=='close' and not g.greeted and contacts()==['blade_rest','blade_rest','bowl'],'close suppresses contact')
	check(c.bowl.global_position.distance_to(c.BOWL)<.001 and c.actor.global_position.distance_to(c.BASE)<.001,'close restore')
	await wait_frames(1.9)
	check(r.impacts>0 and speeches==0,'resumed after close')
	finish()
func run():
	movie=name_case.begins_with('movie')
	g=load('res://main.tscn').instantiate();root.add_child(g);current_scene=g;g.testing=true;g.book.open(true)
	if movie:g.quality=0;g.apply_quality();root.scaling_3d_scale=.72
	c=g.cast;b=g.get_node('HorrorDirector');r=b.routine
	if movie:observe_kitchen()
	c.chop.connect(func():chops+=1;hits.append(r.clock))
	c.speak.connect(func():speeches+=1)
	g.begin();g.close_phone();g.gate_open=true;g.physics.set_gate_open(true)
	g.leaf_l.rotation.y=PI*.495;g.leaf_r.rotation.y=-PI*.495
	g.place(Vector3(-1.18,.012,3.27),c.BASE+Vector3.UP*1.29)
	await wait_frames(.45)
	check(r._ready,'binding')
	print('CAM ',g.cam.global_position,' gate=',g.gate_open,' proxy=',r._proxy,' targets=',r.targets,' bone=',c.sk.get_bone_count())
	print('feet free=',r._reachable(),' clear=',r._sight(r.targets.window),' ',r._sight(r.targets.door),' coverage=',b.frame.coverage.grandma)
	check(r._reachable() and r._sight(r.targets.window) and r._sight(r.targets.door),'ground or sight')
	await wait_frames(5.6)
	check(not r.owns() and r.rounds==0 and chops>=3 and b.frame.visible.grandma,'no start while watched')
	if name_case.begins_with('interrupt'):
		block()
		await wait_frames(5.)
		check(not r._reachable() and not r.owns() and not g.greeted,'occupied stance')
		doorway()
	away()
	await until('rest')
	var last:int=chops
	var beat:int=c.beat
	var period:float=c.period
	check(b.save_barrier()=='kitchen_contact' and b.snapshot().is_empty(),'save barrier')
	check(b._available(b.core.catalog.HD07)!='' and b._available(b.core.catalog.HD08)!='','mutual exclusion')
	await until('gather')
	await wait_frames(.86)
	if name_case.begins_with('interrupt'):
		await interrupted()
		return
	if name_case.begins_with('greet'):
		await wait_frames(.85)
		await greet()
		return
	if name_case.begins_with('late'):
		await until('first')
		await greet()
		return
	if name_case.begins_with('phone'):
		await until('first')
		g.hud.phone=true
		await until('cook',5.)
		check(r.reason=='interaction' and contacts()==['blade_rest','bowl'],'phone suppresses contacts')
		g.close_phone()
		await wait_frames(2.)
		check(chops>last and speeches==0,'resume after phone')
		finish()
		return
	var frozen:float=r.motion
	var t:float=r.clock
	if not movie:
		g.set_mode('pause');await wait_frames(.6)
		check(frozen==r.motion and t==r.clock,'menu must freeze')
		g.set_mode('play')
	await until('first')
	await until('second')
	if name_case.begins_with('notice'):watch()
	await until('return')
	if name_case.begins_with('notice'):check(r.reason=='noticed','notice mid-check')
	else:check(aim_error.size()==2 and aim_error.window<10. and aim_error.door<10.,'settled head aim '+str(aim_error))
	await until('cook')
	check(contacts()==['blade_rest','bowl','bowl'],'one sound per contact')
	check(hand_error<.03 and max_shift<.101,'wrist and root reach')
	check(c.bowl.global_position.distance_to(c.BOWL)<.001 and c.actor.global_position.distance_to(c.BASE)<.001,'restore')
	check(last==chops and c.beat==beat and c.period==period,'no extra chop or elapsed cooking time')
	await wait_frames(2.1)
	check(chops>last and speeches==0 and not g.greeted,'resume')
	finish()
func finish():
	if failed:return
	var summary={"checks":checks,"chops":chops,"speeches":speeches,"rounds":r.rounds,"max_root_delta":max_delta,"max_root_shift":max_shift,"bowl_step":bowl_step,"head_step_rad":head_step,"max_hand_error_m":hand_error,"head_deg":aim_error,"audio":audio}
	print('PASS ',name_case,' ',JSON.stringify(summary))
	var f=FileAccess.open(args[0]+'/'+name_case+'.json',FileAccess.WRITE)
	f.store_string(JSON.stringify({"summary":summary,"events":r.events,"hits":hits,"samples":rows},'\t'));f.close()
	g.ambient=false;g.sound.stop_all();g.set_mode('title')
	for i in 12:await process_frame
	quit(0)
