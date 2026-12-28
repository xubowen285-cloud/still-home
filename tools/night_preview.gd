extends SceneTree
# Excerpts are captured in the actual chapter scenes with selected playhead offsets.
var g
func _initialize():call_deferred('shoot')
func frames(n):
	for i in n:await process_frame
func fade_out():
	g.world.create_tween().tween_property(g.hud,'fade',1.,.34)
	await frames(11)
func shoot():
	g=load('res://main.tscn').instantiate()
	root.add_child(g)
	g.testing=true
	g.book.standalone=true
	g.book.readonly=true
	g.light.brightness=1.
	await frames(4)
	g.start_from(2,{'suspicion':0,'seen':true,'prayed':true})
	var p=g.part
	g.place(p.spot(),p.target());await frames(35)
	p.use();await frames(53)
	p.use();await frames(53)
	p.use();await frames(106)
	await fade_out()
	g._enter(3);p=g.part
	g.place(p.spot(),p.target());await frames(36)
	p.use();await frames(54)
	p.use();await frames(51)
	p.step=4;g.place(p.spot(),p.target());await frames(18)
	p.use();await frames(61)
	await fade_out()
	g._enter(4);p=g.part
	await frames(33);g.place(Vector3(24.3,.01,-.66),p.POINTS.glass);await frames(8);p.use();await frames(41)
	g.place(Vector3(24.3,.01,-.66),p.POINTS.photo);await frames(6);p.use();await frames(47)
	await fade_out()
	p.found={'tape':true,'bed':true,'photo':true,'bracelet':true};g.place(Vector3(24,.01,.79),p.POINTS.door);await frames(3);p.use()
	g.place(Vector3(-1.88,.19,-2.2),p.POINTS.tv);await frames(4);p.use();p.seconds=6.
	g.world.create_tween().tween_property(g.hud,'fade',0.,.47)
	await frames(125);await fade_out()
	g._enter(5);p=g.part;await frames(77);p.use();p.age=6.2;p.peeking=true;p.slit=.65
	await frames(160);p.peeking=false;await frames(12)
	g._enter(6);p=g.part;await frames(66)
	await fade_out();p._ride();p.t=9.;p.motor.seek(9.)
	g.world.create_tween().tween_property(g.hud,'fade',0.,.7)
	for i in 115:
		p.yaw=.11+.82*smoothstep(38.,147.,i)
		await process_frame
	await fade_out()
	p.motor.stop()
	g.sound.stop_all()
	g.queue_free()
	await frames(5)
	quit()
