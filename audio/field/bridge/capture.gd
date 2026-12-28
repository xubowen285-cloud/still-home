extends SceneTree
var g
var origin: int
func _initialize():
	run.call_deferred()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.testing=true
	g.begin()
	g.close_phone()
	origin=Engine.get_process_frames()
	await walk(0,9.23)
	if g.action!="gate":
		quit(2)
		return
	g.use()
	await create_timer(1.52).timeout
	await walk(0,3.25)
	var turn_frame:=Engine.get_process_frames()
	for i in 34:
		var t:=smoothstep(0,33,i)
		g.body.rotation.y=t*1.18
		g.pitch=lerpf(-.045,-.18,t)
		await process_frame
	await walk(-2.46,3.25)
	for i in 16:
		var t:=smoothstep(0,15,i)
		g.body.rotation.y=lerpf(1.18,.55,t)
		g.pitch=lerpf(-.18,-.24,t)
		await process_frame
	for i in 173:
		g.pitch=lerpf(-.24,-.145,smoothstep(25,66,i))
		await process_frame
	var data={"start_frame":origin,"turn_frame":turn_frame,"end_frame":Engine.get_process_frames(),"events":g.sound.trace,"misses":g.sound.misses,"spoken":g.cast.spoken}
	var f:=FileAccess.open("res://movie_trace.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(data,"  "))
	f.close()
	var valid:bool=g.cast.spoken and g.sound.misses.is_empty()
	# Let on_speak finish its pending SceneTreeTimer before shutdown.
	for i in 245:
		if g.can_call: break
		await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if valid else 1)

func walk(x:float,z:float):
	for i in 460:
		await physics_frame
		var delta:Vector3=Vector3(x,0,z)-g.body.position
		delta.y=0
		if delta.length()<.09: break
		var axis:Vector3=g.body.basis.inverse()*delta.normalized()
		g.test_motion=Vector2(axis.x,axis.z)
	g.test_motion=Vector2.ZERO
	await create_timer(.26).timeout
