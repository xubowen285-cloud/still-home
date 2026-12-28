extends SceneTree
# A continuous render from the game camera with two hard cuts, no overlays.
func _initialize():call_deferred('run')
func run():
	var g=load('res://main.tscn').instantiate()
	root.add_child(g)
	g.testing=true;g.book.readonly=true;g.set_process(false);g.set_physics_process(false)
	g.hud.hide();g.active=true;g.gate_open=true
	g.leaf_l.rotation.y=PI*.495;g.leaf_r.rotation.y=-PI*.495
	g.light.brightness=1.;g.calm=false;g.light.calm=false
	var cam=g.cam
	for i in 501:
		if i<131:
			var u=float(i)/131.
			cam.global_position=Vector3(.16-.19*u,1.626+.008*sin(u*24.),7.13-2.86*u)
			cam.look_at(Vector3(-.12-.21*u,1.31,.14));cam.fov=63.
		elif i<225:
			var u=smoothstep(0.,94.,i-131.)
			cam.global_position=Vector3(-.08+.11*u,1.61,-.97-.67*u)
			cam.look_at(Vector3(0.,1.51,-4.28));cam.fov=56.-4.*u
		else:
			var u=smoothstep(0.,238.,float(i-225))
			cam.global_position=Vector3(-2.21-.23*u,1.622,3.61-.38*u)
			cam.look_at(Vector3(-3.20+.16*u,1.21+.13*u,2.03+.15*u));cam.fov=61.-22.*u
		if i==268:g.cast.greet()
		if g.sound.loaded:
			g.sound.portal('gate',1.);g.sound.space(cam.global_position,i>268,1./30.)
		await process_frame
		if i%100==0:print('PREVIEW ',i)
	g.sound.stop_all();g.queue_free()
	for i in 5:await process_frame
	quit()
