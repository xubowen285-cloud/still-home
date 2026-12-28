extends SceneTree
var g
var idx:=0
func _initialize():call_deferred('play')
func shoot():
	for i in range(3):await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.resize(960,540)
	image.save_jpg(ProjectSettings.globalize_path('res://../tools/tape/test%d.jpg'%idx),.93)
	idx+=1
func play():
	g=load('res://main.gd').new()
	root.add_child(g)
	g.testing=true
	g.start_from(4,{})
	g.set_process(false)
	g.set_physics_process(false)
	var part=g.part
	for i in 9:await process_frame
	g.hud.chapter=0.
	g.hud.fade=0.
	g.hud.sub_left=0.
	g.hud.queue_redraw()
	await shoot()
	for id in ['glass','photo','bracelet','tape','bed','door','tv']:
		var at:Vector3=part.POINTS[id]
		var p:Vector3={'bed':Vector3(23.98,.01,.18),'door':Vector3(24,.01,.79),'tv':Vector3(-1.88,.19,-2.2)}.get(id,Vector3(24.3,.01,-.66))
		g.place(p,at)
		print('id ',id,' actual ',part._target())
		assert(part._target()==id)
		part.use()
		part.tick(.8)
		g.hud.queue_redraw()
		await shoot()
	var before:float=part.seconds
	var key:=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	g._input(key)
	part.tick(.125)
	assert(part.paused and part.seconds==before)
	key.pressed=false
	g._input(key)
	key.pressed=true
	g._input(key)
	key.keycode=KEY_R
	g._input(key)
	part.tick(.1)
	assert(not part.paused and part.seconds<before)
	key.pressed=false
	g._input(key)
	assert(not part.rewind)
	print('pause/rewind OK')
	for t in [1.83,4.37,9.6,13.32,15.43,17.0,19.56,20.85,22.4]:
		part.seconds=t
		part.tick(.01)
		g.hud.sub_left=0.
		g.hud.queue_redraw()
		await shoot()
	print('state:',part.state)
	assert(part.state=='after' and not g.locked)
	part.cleanup()
	quit()

