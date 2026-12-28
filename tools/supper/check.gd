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
var test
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
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path('res://../tools/supper/'+filename+'.png'))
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
					if i in [9,23,31]:await snap('hold-%d-%d'%[ch,i])
			event.pressed=false
			test.handle(event)
			for i in 210:
				test.tick(1./30.)
				if (s in [2,4,5,6,7] and i in [23,59,94,143]):await snap('%d-%d-%d'%[ch,s,i])
				if test.step!=s:break
		if not done:quit(2);return
		test.cleanup()
		test.free()
	if not trace.has('window_angle') or trace.window_angle!=east_rest or not trace.get('prayed',false) or trace.suspicion!=2:quit(7);return
	print('Passed ',trace)
	quit(0)

