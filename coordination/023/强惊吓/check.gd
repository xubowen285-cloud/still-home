extends SceneTree
var g
var stage
var failed := 0
var ticks := 0
var failures := {}
var starts := []
var max_turn := 0.
var max_reach := 0.
var max_angle := 0.
var clips := []
var dt := 1./60.
func _initialize(): run.call_deferred()
func verify(ok:bool,label:String):
	if not ok and not failures.has(label):
		failures[label]=true
		failed+=1
		print('FAIL ',label)
func check():
	var camera:Transform3D=g.cam.global_transform
	var body:Transform3D=g.body.global_transform
	var actor:Transform3D=g.cast.actor.global_transform
	var feet:Vector3=g.secret.feet if g.secret else Vector3.ZERO
	var face:Quaternion=g.cast.sk.get_bone_pose_rotation(g.cast.joints.head)
	var hand:Vector3=g.cast.sk.get_bone_global_pose(g.cast.joints['hand.R']).origin
	var story:Dictionary=g.trace.duplicate(true)
	var last=stage._event
	var ticket:int=g.sound.ticket
	stage.tick(dt)
	if ticket!=g.sound.ticket:
		for slot in g.sound.slots:
			if slot.get('order',0)>ticket and slot.spec.has("id"):
				clips.append(slot.spec.id)
				verify(not slot.spec.local and slot.spec.group=='fx','spatial fx')
				if slot.spec.id=='window': verify(slot.spec.index==0,'early impact sample')
	if last!=stage._event and stage._event!='': starts.append(stage._event)
	verify(camera==g.cam.global_transform and body==g.body.global_transform,'camera and player')
	verify(story==g.trace,'story')
	verify(actor==g.cast.actor.global_transform and (not g.secret or feet==g.secret.feet),'actor root and feet')
	if g.secret:
		max_turn=maxf(max_turn,face.angle_to(g.cast.sk.get_bone_pose_rotation(g.cast.joints.head)))
		max_reach=maxf(max_reach,hand.distance_to(g.cast.sk.get_bone_global_pose(g.cast.joints['hand.R']).origin))
		max_angle=maxf(max_angle,stage._swing)
	ticks+=1
func phone():
	g.set_mode('play')
	g.greeted=true
	g.can_call=true
	g.cast.turn=9.
	g.cast.spoken=true
	g.cast._update(0.)
	g.place(Vector3(-3.09,.081,3.59),Vector3(-3.1,1.4,2.03))
	g.secret=load('res://secret_call.gd').new()
	var s=g.secret
	s.begin(g)
	s.start_call()
	var before:Transform3D=stage._pane.transform
	for i in int(1.53/dt):
		s.tick(dt)
		check()
	verify(stage.busy and stage._swing>.05 and not s.exposure,'buildup')
	var held:Transform3D=stage._pane.transform
	g.mode='pause'
	for i in 6: check()
	verify(held==stage._pane.transform,'pause')
	g.mode='play'
	s.hangup('player')
	for i in int(.46/dt):
		s.tick(dt)
		check()
	verify(before==stage._pane.transform and not stage.busy and starts.is_empty() and clips.is_empty(),'abort before recognition')
	s.start_call()
	for i in int(4.2/dt):
		s.tick(dt)
		check()
	verify(s.exposure and not g.calling and s.mode=='caught','exposure and catch')
	verify(max_turn>.11 and max_reach>.24 and max_angle>.32,'performance')
	verify(not stage.busy and before==stage._pane.transform,'shutter reset')
	verify(clips==['sleeve_fold','window','wood_tick'],'impact sounds')
	print('PHONE starts=',starts,' max_head_rad=',max_turn,' max_hand_m=',max_reach,' max_window_rad=',max_angle,' mode=',s.mode)
	s.retry()
	check()
	verify(not s.exposure and g.can_call and s.mode=='home','retry')
	g.place(Vector3(-3.09,.081,3.59),Vector3(0,1,8))
	s.start_call()
	for i in int(4.2/dt):
		s.tick(dt)
		check()
	verify(starts.size()==1 and s.exposure,'retry cooldown')
	s.retry()
	check()
	g.place(Vector3(0,.18,-3.),Vector3(0,1,-4))
	s.start_call()
	for i in int(40/dt):
		s.tick(dt)
		check()
		if g.answered or s.mode=='caught': break
	verify(g.answered and not s.exposure and starts.size()==1,'safe call')
func run():
	if '--slow' in OS.get_cmdline_user_args(): dt=1./24.
	g=load('res://main.gd').new()
	root.add_child(g)
	g.testing=true
	g.book.readonly=true
	g.calm=false
	g.sound._boot()
	stage=g.get('shock')
	if not stage:
		stage=load('res://shock_stage.gd').new()
		g.world.add_child(stage)
		stage.setup(g)
	if '--main' in OS.get_cmdline_user_args():
		integrated()
		print('RESULT ticks=',ticks,' main failed=',failed)
		g.queue_free()
		await process_frame
		quit(1 if failed else 0)
		return
	phone()
	supper()
	vigil()
	cabinet()
	bedside(true)
	bedside(false)
	verify(starts==['saw_phone','no_swallow','wrist','lid','glass','noticed'],'six single events')
	verify(clips==['sleeve_fold','window','wood_tick','chopsticks','palm','wood_tick','gate_meet','wood_tick','brass_ring','cupboard','bracelet'],'spatial sample sequence')
	print('METRIC clips=',clips)
	print('RESULT ticks=',ticks,' fps=',roundi(1./dt),' failed=',failed,' starts=',starts)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)

func integrated():
	g.set_mode('play')
	g.active=true
	g.greeted=true
	g.can_call=true
	g.cast.turn=9.
	g.cast.spoken=true
	g.cast._update(0.)
	g.place(Vector3(-3.09,.081,3.59),Vector3(-3.09,1.4,8.))
	g.secret=load('res://secret_call.gd').new()
	g.secret.begin(g)
	g.secret.input(KEY_F)
	var shared:=0
	var camera:Basis=g.cam.global_basis
	var window:Transform3D=stage._pane.transform
	var moving:=false
	var count:=0
	var playing:=false
	for i in 260:
		g._process(dt)
		ticks+=1
		if stage._event=='saw_phone' and not playing: count+=1
		playing=stage._event=='saw_phone'
		if stage.busy and g.secret.mode!='caught':
			shared+=1
			verify(g.dread._cooldown>2.49 and not g.dread._air.playing and not g.dread._heart.playing,'dread yielded')
		moving=moving or not window.is_equal_approx(stage._pane.transform)
		verify(camera.is_equal_approx(g.cam.global_basis),'no forced turn')
	verify(count==1 and moving and shared>40 and window.is_equal_approx(stage._pane.transform),'integrated shutter')
	verify(g.secret.mode=='caught' and not stage.busy and g.secret.exposure,'integrated missed scare')
	g.secret.input(KEY_R)
	g._process(dt)
	verify(g.secret.mode=='home' and g.can_call,'integrated retry')
	print('METRIC main away=true yielded_frames=',shared,' impacts=',count,' retry=',g.secret.mode)
	g.start_from(5,{'suspicion':0})
	var p=g.part
	p._enter('watch')
	p.seat=1.
	p.distance=1.
	p.door_open=1.
	p.peeking=true
	var noticed:=0
	for i in 720:
		g._process(dt)
		ticks+=1
		if stage._event=='noticed': noticed+=1
	verify(noticed>60 and p.phase=='choice' and not stage.busy,'locked update')
	print('METRIC main locked=',g.locked,' noticed_frames=',noticed,' phase=',p.phase)

func chapter(n:int):
	g.sound.stop_all()
	g.start_from(n,{'suspicion':0})
	check()
	return g.part
func supper():
	var p=chapter(2)
	p.step=2
	g.place(p.spot(),p.target())
	p.start_action()
	var aim:=0.
	for i in int(4.5/dt):
		p.tick(dt)
		var rot:Quaternion=p.granny.sk.get_bone_pose_rotation(p.granny.joints.head)
		check()
		aim=maxf(aim,rot.angle_to(p.granny.sk.get_bone_pose_rotation(p.granny.joints.head)))
	verify(aim>.25 and not stage.busy,'supper look')
	p.step=4
	p.busy=0.
	p.anim=0.
	g.place(p.spot(),p.DROP)
	for i in int(3.3/dt):
		p.tick(dt)
		check()
	p.trial.update(0.,true)
	verify(p.trial.state.phase=='blocked','wrist trial')
	var hand:=0.
	var joint:int=p.granny.joints['finger4-2.R']
	for i in int(1.1/dt):
		p.tick(dt)
		var rot:Quaternion=p.granny.sk.get_bone_pose_rotation(joint)
		var anchor:Transform3D=p.granny.sk.get_bone_global_pose(p.granny.joints['finger5-3.R'])
		check()
		verify(anchor.is_equal_approx(p.granny.sk.get_bone_global_pose(p.granny.joints['finger5-3.R'])),'pinky anchor')
		hand=maxf(hand,rot.angle_to(p.granny.sk.get_bone_pose_rotation(joint)))
	verify(hand>.5 and not stage.busy,'wrist squeeze')
	g.place(p.spot(),p.trial.place())
	p.trial.update(0.,true)
	verify(p.trial.state.phase=='ready','wrist release')
	print('METRIC supper_full=true head_rad=',aim,' grip_rad=',hand,' release=',p.trial.state.phase)
func vigil():
	var p=chapter(3)
	p.step=4
	g.place(p.spot(),p.target())
	p.held=true
	for i in int(.7/dt):
		p.tick(dt)
		check()
	p.held=false
	for i in int(.6/dt):
		p.tick(dt)
		check()
	verify(not stage.busy and not starts.has('lid') and p.hold==0.,'released lid')
	p.held=true
	var swing:=0.
	var position:Vector3=p.corpse.mark.global_position
	for i in int(3./dt):
		p.tick(dt)
		var angle:float=p.lid.rotation.x
		check()
		verify(position.is_equal_approx(p.corpse.mark.global_position),'corpse still')
		swing=maxf(swing,absf(p.lid.rotation.x-angle))
	verify(swing>.48 and p.step==5 and not stage.busy and is_equal_approx(p.lid.rotation.x,p.lid_rest.basis.get_euler().x-1.25),'lid opens')
	g.place(p.spot(),p.target())
	verify(p.available(),'scar reachable')
	print('METRIC lid_rad=',swing,' marker=',p.available(),' step=',p.step)
func cabinet():
	var p=chapter(4)
	var start:=Vector3(24.3,.01,-.66)
	g.place(start,p.POINTS.glass)
	p.use()
	for i in int(1./dt):
		p.tick(dt)
		check()
	g.place(start,p.POINTS.tape)
	p.use()
	var low:=1.
	for i in int(2./dt):
		p.tick(dt)
		check()
		low=minf(low,p.glass.position.y)
	verify(low<.08 and is_equal_approx(p.glass.position.y,.72) and not stage.busy,'cabinet return')
	for id in ['photo','bracelet']:
		g.place(start,p.POINTS[id])
		p.use()
		check()
		verify(p.found.has(id),'cabinet '+id)
	print('METRIC glass_min=',low,' height=',p.glass.position.y,' clues=',p.found.keys())
	g.place(Vector3(24,.01,.79),p.POINTS.door)
	p.use()
	check()
	verify(p.state=='hall' and starts.count('glass')==1,'cabinet hall')
func bedside(look:bool):
	var p=chapter(5)
	p._enter('watch')
	p.seat=1.
	p.distance=1.
	p.door_open=1.
	p.peeking=look
	var head:=0.
	var nearest:=INF
	var correction:=0.
	var id:int=p.visitor.joints.head
	for i in int(12./dt):
		p.tick(dt)
		var before:Quaternion=p.visitor.sk.get_bone_pose_rotation(id)
		var eye:Vector3=p.visitor.eye
		check()
		head=maxf(head,before.angle_to(p.visitor.sk.get_bone_pose_rotation(id)))
		verify(eye==p.visitor.eye,'sleep gaze proxy')
		var now:Transform3D=p.visitor.sk.get_bone_global_pose(id)*p.visitor.rest.head.affine_inverse()
		var actual:Vector3=p.visitor.sk.to_global(now*Vector3(0.,1.428,.2))
		nearest=minf(nearest,actual.distance_to(g.cam.global_position))
		correction=maxf(correction,actual.distance_to(eye))
	verify(p.phase=='choice' and p.detected==look and p.closed_test!=look,'bedside branches')
	verify((head>.24)==look and not stage.busy,'bedside gaze')
	verify(nearest>.17 and correction<.11,'bedside clearance')
	print('METRIC looking=',look,' head_rad=',head,' detected=',p.detected,' phase=',p.phase,' eye_to_cam_m=',nearest,' eye_delta_m=',correction)
