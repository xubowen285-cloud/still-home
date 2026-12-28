extends SceneTree
const Mix=preload("res://sound.gd")
const FACE=Vector3(-3.08,1.49,2.12)
var cam:=Camera3D.new()
var a=Mix.new()
var caps:={}
var report:={"cases":{}}
func _initialize():
	run.call_deferred()

func run():
	root.add_child(cam)
	cam.current=true
	cam.position=Vector3(-2.56,1.69,3.25)
	root.add_child(a)
	await create_timer(.34).timeout
	if not a.loaded:
		quit(2)
		return
	a.rng.seed=248129
	a.portal("gate",1)
	AudioServer.set_bus_volume_db(0,linear_to_db(.8))
	report.sample_rate=AudioServer.get_mix_rate()
	report.levels=a.levels
	report.aliases=a.aliases
	for key in ["voice","space","amb","fx","Master"]:
		var n=0 if key=="Master" else AudioServer.get_bus_index(a.buses[key])
		var cap:=AudioEffectCapture.new()
		cap.buffer_length=9.0
		AudioServer.add_bus_effect(n,cap)
		caps[key]=cap
	await take("V01_kitchen","grandma",Vector3(-2.55,1.69,3.36),Vector3(-2.55,1.69,2.67),.52)
	await take("V01_yard","grandma",Vector3(-1.36,1.61,3.25),Vector3(1.05,1.61,3.25),-1.57)
	await take("V02_phone","father",Vector3(.36,1.61,4.36),Vector3(.36,1.61,6.34),PI)
	await take("V18_phone","father2",Vector3(.36,1.61,6.34),Vector3(.36,1.61,2.04),0)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	a.stop_all()
	await create_timer(.26).timeout
	a.queue_free()
	await create_timer(.18).timeout
	await process_frame
	var f=FileAccess.open("res://measured.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(report))
	f.close()
	quit()

func take(id:String,key:String,p:Vector3,q:Vector3,yaw:float):
	cam.position=p
	cam.rotation.y=yaw
	a.seen.erase("c1."+key)
	a.space(p,false,.02)
	a.next_events.insect_l=0
	a.space(p,false,.02)
	await create_timer(.31).timeout
	var layers=[]
	for s in a.slots:
		if s.player.playing: layers.append(s.spec.id)
	a.space(p,true,.02)
	await create_timer(.14).timeout
	for c in caps.values(): c.clear_buffer()
	var len_sec=a.length(key)
	var gain={"grandma":0.0,"father":-2.0,"father2":-1.0}[key]
	var v=a.play(key,gain,FACE if key=="grandma" else Vector3.ZERO)
	if not v:
		push_error("No line "+id)
		quit(4)
		return
	var one={"line":key,"gain_db":gain,"length":len_sec,"start":str(p),"end":str(q),"yaw":yaw,"layers_before_quiet":layers,"frames":{},"discard":{},"steps":[],"route":a.route(p,FACE).ids if key=="grandma" else ["local"]}
	var elapsed:=0.0
	var distance:=.46
	var speed:=.8308 if key!="grandma" else (1.04 if p.x< -1.92 else 1.34)
	while elapsed<len_sec+.24:
		await process_frame
		var dt:float=a.get_process_delta_time()
		elapsed+=dt
		var last:=cam.position
		cam.position=p.move_toward(q,elapsed*speed)
		a.space(cam.position,true,dt)
		distance+=last.distance_to(cam.position)
		if distance>.61:
			distance-=.61
			a.step(false)
			one.steps.append(elapsed)
	var living=[]
	for slot in a.slots:
		if slot.player.playing: living.append(slot.spec.id)
	one.layers_after=living
	var available:={}
	for k in caps: available[k]=caps[k].get_frames_available()
	for k in caps:
		var c=caps[k]
		var x=c.get_buffer(available[k])
		var f=FileAccess.open("res://"+id+"_"+k+".f32",FileAccess.WRITE)
		f.store_buffer(x.to_byte_array())
		f.close()
		one.frames[k]=x.size()
		one.discard[k]=c.get_discarded_frames()
	report.cases[id]=one


