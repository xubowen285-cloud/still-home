extends SceneTree
var house
var cam:=Camera3D.new()
var body:=Node3D.new()
var locked=false
var trace={'suspicion':0}
var east_rest=0.
var hud
var sound
var hint=''
var done=false
var calm:=false
var test
var counts:={}
var peaks:={}
var defects:={}
func measure(label:String,value:float,limit:float):
	counts[label]=counts.get(label,0)+1
	peaks[label]=maxf(peaks.get(label,0.),value)
	if not is_finite(value) or value>limit:defects[label]=counts[label]

func contact(ch:int):
	var a=test.granny
	var t:float=test.anim
	var s:int=test.step
	if a.sticks.visible:
		var tip:Vector3=a.sticks.to_global(Vector3.UP*.119)
		measure('tip_below_table_m',test.T.y-tip.y,.0001)
		var palm_pose:Transform3D=a.sk.get_bone_global_pose(a.joints['hand.R'])*a.rest['hand.R'].affine_inverse()
		var grip:Vector3=a.actor.to_global(palm_pose*(a._point('hand.R')+a.GRIP))
		if a.release_sticks==0.:
			measure('grandma_grip_anchor_error_m',grip.distance_to(a.sticks.to_global(Vector3.UP*(.119-a.STICK_REACH))),.004)
		elif a.release_sticks==1.:
			measure('resting_sticks_drift_m',a.sticks.global_position.distance_to(test.table.global_position+(a.sticks_rest-test.T)),.0005)
	if ch==2:
		if s in [0,6] and t>=.21 and t<=1.22:
			measure('carrying_wrist_drift_m',(test.rice.global_position+Vector3(.088,.034,.073)).distance_to(test.hand.global_position),.0005)
			if not test.hand.visible:defects['missing_hand']=s
		if s==1 and t>=.56 and t<=1.095:
			measure('player_tip_to_food_m',test.loose.to_global(Vector3.UP*.119).distance_to(test.picked.global_position),.0001)
		if s==2 and t>=.55 and t<1.73:
			measure('grandma_tip_to_food_m',a.sticks.to_global(Vector3.UP*.119).distance_to(test.picked.global_position),.0001)
		if s in [3,4]:
			for side in [-1.,1.]:
				for end in [-1.,1.]:
					var point:Vector3=test.loose.to_global(Vector3(side*.012,.119*end,0))-test.T
					if absf(point.z)<.392:measure('stick_below_table_m',.003-point.y,.0001)
					measure('stick_below_floor_m',.19+.003-point.y-test.T.y,.0001)
		if s==5 and test.hold>.5 and t<=.54:
			measure('pinky_alignment_m',a.pinky.distance_to(test.hand.to_global(Vector3(-.036,.035,-.109))),.003)
	if ch==3 and s==7 and t>.45 and t<1.02:
		measure('key_anchor_drift_m',test.keyring.global_position.distance_to(test.hand.to_global(Vector3(-.006,.029,-.118))),.0005)
func _init():call_deferred('run')
func say(text,_duration=3.):print(text)
func play(id,_db,_pos):print(id)
func place(feet,at):
	locked=false
	body.position=feet
	cam.position=feet+Vector3.UP*1.61
	cam.look_at(at)
func next_chapter():done=true
func snap(filename):
	if DisplayServer.get_name()=='headless':return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path('res://../qa/饭桌专项/'+filename+'.png'))
func run():
	root.mode=Window.MODE_WINDOWED
	root.position=Vector2i(-4000,-4000)
	root.size=Vector2i(960,540)
	root.content_scale_size=root.size
	root.add_child(cam)
	cam.near=.031
	cam.fov=66
	root.add_child(body)
	root.add_child(load('res://lighting.gd').new())
	house=load('res://assets/homestead.glb').instantiate()
	root.add_child(house)
	hud=self
	sound=self
	for ch in [2,3]:
		done=false
		test=load('res://supper.gd').new()
		root.add_child(test)
		test.setup(self,ch)
		await snap('%dstart'%ch)
		for s in 8:
			if ch==2 and s==4:
				place(Vector3(-2.47,.19,-1.384),test.SCREEN)
				test.tick(.032)
				test.use()
				if not trace.has('tv_shadow'):quit(4);return
			if ch==3 and s==0:
				place(Vector3(-1.918,.19,-3.47),test.BASIN)
				test.tick(.032)
				test.use()
				if not trace.has('rouge'):quit(5);return
			if not (ch==2 and s==5):place(test.spot(),test.target())
			for i in 6:test.tick(1./30.)
			print('STEP ',ch,'-',s,' ',test.step,' hint: ',hint)
			if test.step!=s or hint=='':quit(1);return
			var event=InputEventKey.new()
			event.keycode=KEY_E
			event.pressed=true
			if not test.handle(event):test.use()
			if test.hold_step():
				for i in 13:test.tick(1./30.)
				test.suspend()
				test.tick(.06)
				if test.hold>0 or test.step!=s:quit(6);return
				if not test.handle(event):test.use()
				for i in 50:
					test.tick(1./30.)
					contact(ch)
					if ch==2 and i==37:await snap('hold-%d-%d'%[ch,i])
			event.pressed=false
			test.handle(event)
			for i in 210:
				test.tick(1./30.)
				contact(ch)
				if (ch==2 and ((s in [0,1,2,3,4,6] and i==23) or (s==4 and i==129) or (s==2 and i==48))) or (ch==3 and s==7 and i==16):await snap('%d-%d-%d'%[ch,s,i])
				if test.step!=s:break
		if not done:quit(2);return
		test.cleanup()
		test.free()
	if not trace.has('window_angle') or trace.window_angle!=east_rest or not trace.get('prayed',false) or trace.suspicion!=2:quit(7);return
	print('Samples ',counts)
	print('Peak ',peaks)
	if not defects.is_empty() or counts.size()!=10:
		print('Failed ',defects)
		quit(8)
		return
	print('Passed ',trace)
	quit(0)



