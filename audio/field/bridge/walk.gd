extends SceneTree
## Keep chapter logic and collisions intact. Only the isolated audio façade differs.
var g
var checks := {}
var failed := []
var report := {"routes":{}, "checks":checks, "failed":failed}
var label := ""
var initial_count := 0
var captured := 0
var nonzero := 0
var peak := 0.0
var tap := AudioEffectCapture.new()
var capture_on := false
var selected_route:=""

func _initialize():
	run.call_deferred()

func _process(_dt:float) -> bool:
	if capture_on:
		var frames:=tap.get_frames_available()
		if frames>0:
			var data:=tap.get_buffer(frames)
			captured+=data.size()
			for frame in data:
				var a:=maxf(absf(frame.x),absf(frame.y))
				if a>.0001: nonzero+=1
				peak=maxf(peak,a)
	return false

func check(name:String,ok:bool,evidence:Variant):
	var id:=label+"/"+name
	checks[id]={"ok":ok,"observed":evidence}
	if not ok:
		failed.append(id)
		printerr("FAIL ",id,": ",evidence)

func run():
	if "--interactive" in OS.get_cmdline_user_args():
		change_scene_to_file("res://main.tscn")
		return
	initial_count=AudioServer.bus_count
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="): selected_route=arg.trim_prefix("--route=")
	for hall in [false,true]:
		label="hall_first" if hall else "kitchen_first"
		if selected_route!="" and selected_route!=label: continue
		print("Start ",label)
		g=load("res://main.tscn").instantiate()
		root.add_child(g)
		await process_frame
		await process_frame
		if not g.sound.live:
			printerr("Bridge did not initialize")
			quit(2)
			return
		var s=g.sound
		g.testing=true
		s.mix.rng.seed=12345
		check("knife",g.cast.knife!=null and g.cast.knife.name=="F_菜刀",str(g.cast.knife.name))
		check("board",g.cast.BOARD.distance_to(s.mix.anchor("board"))<.005,[g.cast.BOARD,s.mix.anchor("board")])
		check("gate",absf(g.leaf_r.position.z-s.mix.point(s.mix.house.portals.gate.p).z)<.01,[g.leaf_r.position,s.mix.point(s.mix.house.portals.gate.p)])
		check("actor",s.performer==g.cast and s.mix.actors.grandma==g.cast.actor,str(g.cast.actor.name))
		check("gate_closed",s.mix.doors.gate==0,s.mix.doors.gate)
		captured=0
		nonzero=0
		peak=0
		tap=AudioEffectCapture.new()
		tap.buffer_length=1.5
		AudioServer.add_bus_effect(AudioServer.get_bus_index(s.mix.buses.master),tap)
		capture_on=true
		g.begin()
		g.close_phone()
		await walk(0,9.18)
		check("gate_prompt",g.action=="gate",g.action)
		g.use()
		g.use()
		await create_timer(.71).timeout
		check("gate_moving",s.mix.doors.gate>.1 and s.mix.doors.gate<.9,s.mix.doors.gate)
		await create_timer(.82).timeout
		check("gate_open",g.gate_open and s.mix.doors.gate>.98,s.mix.doors.gate)
		await walk(0,4.8)
		if hall:
			await walk(0,-2.58)
			await create_timer(.86).timeout
			check("photo",g.seen and g.action=="altar",[g.seen,g.action])
			g.use()
			await create_timer(3.14).timeout
			await walk(0,3.25)
		else:
			await walk(0,3.25)
		check("no_early_dial",not g.can_call and not g.greeted and g.action!="dial",[g.action,g.greeted,g.can_call])
		g.body.rotation.y=1.02
		await walk(-2.56,3.25)
		await create_timer(.88).timeout
		check("trigger",g.greeted and g.seen==hall,[g.greeted,g.seen,g.cast.turn])
		var t=g.cast.turn
		var audio_time=s.mix.elapsed
		g.set_mode("pause")
		await create_timer(.25,true).timeout
		check("pause",is_equal_approx(t,g.cast.turn) and is_equal_approx(audio_time,s.mix.elapsed),[t,g.cast.turn,audio_time,s.mix.elapsed])
		g.set_mode("play")
		g.body.rotation.y=-1.62
		# The phase of the last beat changes when turning starts. Observe at
		# the same point within the performance, not a fixed time after entry.
		for i in 60:
			if g.cast.turn>=3.16: break
			await create_timer(.07).timeout
		check("turned_away",g.cast.spoken and not g.can_call and g.cast.speaking,[g.cast.turn,g.cast.spoken,g.can_call,g.cast.speaking])
		await walk(0,3.25)
		await walk(-2.56,3.25)
		await walk(0,3.25)
		for i in 90:
			if g.can_call and g.action=="dial": break
			await create_timer(.1).timeout
		check("dial_prompt",g.can_call and g.action=="dial",g.action)
		g.use()
		g.use()
		g.body.rotation.y=1.05
		for i in 325:
			if g.mode=="end": break
			await create_timer(.1).timeout
		check("end",g.mode=="end",g.mode)
		check("samples",captured>100000 and nonzero>captured*.05 and peak<1,[captured,nonzero,peak,tap.get_discarded_frames()])
		check("no_missing",s.misses.is_empty(),s.misses)
		capture_on=false
		validate_trace(s.trace)
		report.routes[label]=s.trace
		paused=false
		g.queue_free()
		await process_frame
		await process_frame
		check("bus_count",AudioServer.bus_count==initial_count,[initial_count,AudioServer.bus_count])
		save_report()
		print(label," finished, ",failed.size()," failures")
	quit(0)

func walk(x:float,z:float):
	var goal:=Vector3(x,0,z)
	for i in 750:
		await physics_frame
		var delta:Vector3=goal-g.body.position
		delta.y=0
		if delta.length()<.09: break
		var axis:Vector3=g.body.basis.inverse()*delta.normalized()
		g.test_motion=Vector2(axis.x,axis.z)
	g.test_motion=Vector2.ZERO
	await create_timer(.26).timeout
	if Vector2(g.body.position.x-x,g.body.position.z-z).length()>.17:
		check("walk_"+str(goal),false,g.body.position)

func validate_trace(rows:Array):
	var keys=[]
	var step_turns=[]
	var times={}
	var last_chop:=-1.0
	var variants=[]
	var adjacent:=0
	for r in rows:
		keys.append(r.key)
		times[r.key]=r.s
		if r.key=="cotton_step": step_turns.append(r.detail.turn)
		if r.key=="chop":
			last_chop=r.s
			if not variants.is_empty() and variants[-1]==r.detail.variant: adjacent+=1
			variants.append(r.detail.variant)
	for key in ["gate","grandma","dial","connect","father","father2","hangup","chop2"]:
		check("once_"+key,keys.count(key)==1,keys.count(key))
	check("variants",adjacent==0 and variants.size()>5,variants)
	check("floors",keys.has("step_path") and keys.has("step_cement"),[keys.count("step_path"),keys.count("step_cement")])
	check("blade_rests",last_chop>=0 and last_chop<=times.get("turning",-1),[last_chop,times.get("turning")])
	if times.has("father") and times.has("connect"):
		var gap:float=times.father-times.connect
		check("call_branch",absf(gap-(1.65 if g.seen else 5.43))<.1,gap)
	var delta:=0.0
	for i in mini(4,step_turns.size()): delta=maxf(delta,absf(step_turns[i]-g.sound.CONTACTS[i][0]))
	check("foot_triggers",step_turns.size()==4 and delta<.05,[delta,step_turns])

func save_report():
	var f:=FileAccess.open("res://result"+selected_route+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify(report,"  "))
	f.close()

