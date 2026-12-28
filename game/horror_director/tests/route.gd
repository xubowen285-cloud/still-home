extends SceneTree
## Physics input harness for the real Home scene. No direct story/position writes.
var g
var b
var route := "shortcut"
var folder := ProjectSettings.globalize_path("res://horror_director/verification/")
var errors := []
var observed := []
var frames := 0
var slices := []
var amps := {}
var chops := 0
var voices := 0
var begun := 0.0
var seed_value: String
var output: String
var duration := 0.0

func _initialize():
	if "--smoke" in OS.get_cmdline_user_args():
		folder += "smoke/"
		DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()
func check(condition, msg):
	if not condition:
		errors.append(msg)
		print("FAIL ",msg)
func wait(seconds): await create_timer(seconds,true).timeout
func key(k):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	g._input(e)
func aim(at: Vector3, t:=0.8):
	var start: float = g.body.rotation.y
	var tilt: float = g.pitch
	var elapsed := 0.0
	while elapsed<t:
		await physics_frame
		elapsed += 1.0/Engine.physics_ticks_per_second
		var v: Vector3 = g.cam.global_position.direction_to(at)
		var mix := smoothstep(0,t,elapsed)
		g.body.rotation.y=lerp_angle(start,atan2(-v.x,-v.z),mix)
		g.pitch=lerpf(tilt,asin(v.y),mix)
	await wait(0.13)
func walk(x:float,z:float,back:=false):
	var goal := Vector2(x,z)
	var dir := Vector2.ZERO
	var elapsed := 0.0
	while true:
		var v: Vector2 = goal-Vector2(g.body.position.x,g.body.position.z)
		if v.length()<0.12: break
		if elapsed>14:
			check(false,"blocked %s -> %s"%[g.body.position,goal]); break
		dir = v.normalized()
		if not back:
			g.body.rotation.y=lerp_angle(g.body.rotation.y,atan2(-dir.x,-dir.y),0.088)
			g.pitch=lerpf(g.pitch,-0.075,0.07)
		var local: Vector3=g.body.basis.inverse()*Vector3(dir.x,0,dir.y)
		g.test_motion=Vector2(local.x,local.z)
		await physics_frame
		elapsed+=1.0/Engine.physics_ticks_per_second
	g.test_motion=Vector2.ZERO
	await wait(0.28)
func timeline(phase,id,c):
	var row = [snappedf(b.core.now,0.01),phase,id,c.detail.note]
	if phase=="start": row.append(c.plan)
	print(row)
	observed.append(row)
func mark(label):
	print("MARK ",label," ",snappedf(b.core.now,0.01)," ",g.body.position," ",b.frame.get("focus","")," ",b.frame.get("seen",{})," ",b.core.world)
func _process(dt):
	if not is_instance_valid(b) or not b.core or g.mode!="play":return false
	frames+=1
	duration+=dt
	if duration>=begun:
		slices.append([snappedf(b.core.now,0.01),b.frame.get("room",""),b.frame.get("focus",""),snappedf(b.core.tension,0.01),b.core.active.get("id",""),b.grandma.state])
		begun+=0.5
	if not b.modulation.is_empty():
		for m in b.modulation:
			var keyname: String = b.core.active.get("id","")+"/"+m[1]
			amps[keyname] = maxf(amps.get(keyname,0.0),absf(m[3]-m[2]))
	return false
func route_hall():
	await walk(0,-1.92)
	await aim(g.PHOTO)
	await wait(1.15)
	check(g.seen and g.action=="altar","portrait")
	if route=="memorial":
		key(KEY_E)
		await wait(4.4)
	else:
		await wait(6.9)
		await aim(Vector3(3.17,0.64,-2.26),1.15)
		await wait(1.45)
		mark("chair_before")
		await walk(2.22,-1.98)
		await aim(Vector3(1.8,1.68,0.1))
		await wait(1.0)
		await aim(Vector3(0,1.56,2))
		await wait(0.85)
		await aim(Vector3(1.8,1.68,0.1))
		await wait(3.7)
		mark("window")
		await walk(0,-1.98)
		await walk(0,1.65)
		await aim(g.PHOTO,1.7)
		await walk(0,-1.8)
		await walk(-1.65,-1.86)
		await aim(Vector3(-3.1,1.18,-2.2),1.0)
		await wait(12.2)
		print("CHAIR_CHECK ",b.core.reason("HD04")," ",b.frame.blocked.chair)
		await aim(Vector3(3.17,0.64,-2.26),2.0)
		await wait(1.2)
		mark("chair_after")
		await walk(0,-1.86)
	await aim(Vector3(0,1.55,3.2),1.6)
	await walk(0,3.24)
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="): route=arg.get_slice("=",1)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.testing=true
	g.book=load("res://night_book.gd").new()
	g.book.open(true)
	g.hud.sel=g.title_choices().find("推门回家")
	b=g.get_node("HorrorDirector")
	b.profile=true
	seed_value=str(b.core.rng.seed)
	output=folder+route
	if route=="stress" and "--isolated-stress" in OS.get_cmdline_user_args():
		output+="_repeat"
	b.performance.connect(timeline)
	g.cast.chop.connect(func():
		if g.gate_open: chops+=1)
	g.cast.speak.connect(func():voices+=1)
	print("RUN ",route," ",seed_value," ",DisplayServer.get_name()," ",root.size," chair=",is_instance_valid(b.chair_body)," wood=",g.sound.has_method("play_at"))
	await wait(1.45)
	key(KEY_ENTER)
	await wait(1.2)
	key(KEY_E)
	for z in [39.8,33.9,19.1]:await walk(0,z)
	await walk(0,9.46)
	await aim(g.GATE,0.45)
	check(g.action=="gate","gate")
	key(KEY_E);key(KEY_E)
	await wait(1.8)
	await walk(0,6.52)
	check(g.gate_open,"gate_open")
	if route=="stress":
		await stress()
	elif route in ["memorial","return"]:
		await route_hall()
	else: await walk(0,3.24)
	await walk(-1.74,3.24)
	await aim(g.FACE,0.48)
	await wait(0.61)
	mark("door")
	if route=="stress":
		var n:int=b.core.history.size()
		await wait(300.2)
		print("WATCH ", b.frame.dwell," events=",b.core.history.size()-n," chops=",chops)
		check(b.frame.dwell>=300 and not g.greeted and b.core.history.size()-n<5,"watch")
	if route not in ["memorial","quiet"]:
		await aim(Vector3(-2.28,0.06,2.7),0.43)
		await wait(0.36)
		await aim(g.FACE,0.42)
		await wait(2.0)
	await walk(-2.42,3.24)
	await aim(g.FACE,0.35)
	if route=="memorial":
		await walk(-1.26,3.24,true)
		check(g.greeted and b.save_barrier()=="greeting","early exit")
		await aim(g.FACE,0.54)
	var until:float=b.core.now+16
	while not g.can_call and b.core.now<until: await wait(0.1)
	mark("can_call")
	check(g.greeted and g.can_call and voices==1,"greeting")
	check(g.seen == (route in ["memorial","return","stress"]),"route clue")
	check(g.secret!=null and not g.answered,"secret call unlocked")
	check(not b.snapshot().is_empty(),"before dial save")
	await walk(0,3.24,true)
	await walk(0,6.32)
	await walk(0,9.38)
	await walk(1.98,9.38)
	check(not g.in_yard and not g.calling and g.can_call,"outside gate before dial")
	mark("behind_gate_wall")
	if route=="return":
		for attempt in 3:
			key(KEY_F);key(KEY_F)
			if attempt>0 or "--smoke" not in OS.get_cmdline_user_args(): await wait(0.5)
			check(g.dialing and g.calling,"dial ticket")
			key(KEY_TAB)
			await wait(0.24)
			check(not g.dialing and not g.calling and g.can_call and not g.light.phone,"cancel")
			check(b.frame.interactions.get("dial_cancel",0)==attempt+1 and not b.core.story_seen.has("C107"),"cancellation observed before connection")
		print("DIAL cancelled=3  elapsed=",b.core.now)
	key(KEY_F);key(KEY_F)
	check(g.calling and g.dialing and g.light.phone,"F starts one call")
	await wait(2.0)
	check(b.snapshot().is_empty() and b.save_barrier()=="call","call save lock")
	key(KEY_ESCAPE)
	var freeze:float=b.core.now
	await wait(0.45)
	check(paused and b.core.now==freeze,"pause")
	key(KEY_ESCAPE)
	for i in 180:
		if g.answered or not g.calling:break
		await wait(0.25)
	check(g.answered and not g.calling and not g.dialing and not g.light.phone,"phone closes after dialogue")
	check(not g.secret.exposure and g.secret.retries==0,"unexposed route without retry")
	await wait(2.6)
	check(not g.changing and g.chapter_id==1 and g.answered,"no automatic chapter transition outside")
	check(b.save_barrier()=="call" and b.snapshot().is_empty(),"return objective save lock")
	# Keep looking away until the explicit final turn. Cutting vegetables is allowed.
	await walk(0,9.38,true)
	await walk(0,5.25,true)
	check(g.in_yard and g.answered and not g.changing and not g.supper_called,"return to yard still requires looking")
	await aim(Vector3(-2.04,1.6,2.0),0.31)
	for i in 20:
		if g.supper_called:break
		await wait(0.05)
	check(g.supper_called and not g.calling and not g.changing and g.chapter_id==1,"kitchen gaze requests supper")
	await walk(0,1.04)
	check(g.chapter_id==1 and not g.changing,"chapter one still active on porch")
	check(g.sound.seen.has("c1.father") and g.sound.seen.has("c1.father2") and not g.sound.seen.has("c1.last_knock"),"dialogue and silence")
	print("SOUND ",g.sound.seen," attempt=",g.attempt)
	var logbook: Dictionary = b.frame.interactions
	var retries := 3 if route=="return" else 0
	check(logbook.get("dial",0)==retries+1 and logbook.get("dial_cancel",0)==retries and logbook.get("connect",0)==1,"call history")
	print("CALL_HISTORY ",logbook)
	for id in ["C104","C105","C106","C107","C108"]: check(b.core.story_seen.has(id),id)
	check(b.core.active.is_empty() and b.modulation.is_empty(),"cleanup")
	if route=="quiet": check(b.core.counts.is_empty() and b.core.world.is_empty(),"all optional events skipped")
	var perf=b.samples
	var spikes := []
	for idx in perf.size():
		if perf[idx]>16667: spikes.append([idx,perf[idx]])
	print("PHYSICS frames over 16.667 ms ",spikes.size()," first ",spikes.slice(0,8))
	perf.sort()
	var report: Dictionary={"route":route,"seed":seed_value,"version":Engine.get_version_info().string,"driver":DisplayServer.get_name(),"gpu":RenderingServer.get_video_adapter_name(),"resolution":str(root.size),"frames":frames,"end":g.mode,"errors":errors,"speak":voices,"chop":chops,"seen":g.seen,"prayed":g.prayed,"counts":b.core.counts,"world":b.core.world,"peaks":amps,"events":observed,"samples":slices,"physics_n":perf.size(),"p50_us":perf[perf.size()/2],"p95_us":perf[int(perf.size()*0.95)],"p99_us":perf[int(perf.size()*0.99)],"max_us":perf[-1]}
	await walk(0,-.82)
	await wait(1.35)
	check(g.chapter_id==2 and g.body.position.z<-.65 and not is_instance_valid(b) and not g.save_error,"walk to chapter 2 and cleanup")
	report.end=g.chapter_id
	var file=FileAccess.open(output+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("PASS" if errors.is_empty() else "FAIL", " ",route," chapter=",g.chapter_id," p95_us=",report.p95_us," ",report.counts," ",amps)
	paused=false
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)

func stress():
	await wait(600.3)
	check(b.core.counts.size()<2 and g.mode=="play","idle600")
	print("IDLE ",b.frame.room_time," ",b.core.counts)
	for n in 30:
		g.body.rotate_y(PI)
		await wait(0.07)
		check(not b.frame.safe.get("chair",false),"turn_guard")
	print("TURNS 30")
	await walk(0,0.72)
	for n in 20:
		await walk(0,-0.66)
		await walk(0,0.72,true)
	print("ROOM ",b.frame.visits," ",b.core.counts)
	check(b.frame.visits.get("hall",0)==20,"hall20")
	await walk(0,3.24)



