extends "res://horror_director/tests/route.gd"
## Controlled integration fixture. Only this test runner injects trigger timing.
var checks := 0
var triggered := []
func verify(ok, label):
	checks += 1
	check(ok,label)
	if ok: print("OK ",label)
func force(id):
	var ok:bool = b.core.force_event(id)
	verify(ok,"start "+id+" / "+b.core.reason(id,true)+" "+str(b.frame.focus)+" "+str(b.frame.facts))
	if ok: triggered.append(id)
func roundtrip():
	var path := folder+"checkpoint_fixture.json"
	var payload := JSON.stringify(b.snapshot(),"",true,true)
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		check(false,"cannot write director fixture")
		return {}
	file.store_string(payload)
	file.close()
	var saved := FileAccess.get_file_as_string(path)
	verify(saved == payload,"checkpoint bytes reloaded")
	return JSON.parse_string(saved)
func load_covered(data):
	key(KEY_ESCAPE)
	var ok = b.restore(data)
	key(KEY_ESCAPE)
	return ok
func release(id):
	b.core.cancel("test_preemption")
	verify(b.modulation.is_empty() and b.core.active.is_empty() and b.grandma.effect=="",id+" no residue")
func menu(k):
	var e := InputEventKey.new()
	e.keycode=k
	e.pressed=true
	b._input(e)
func run():
	folder=ProjectSettings.globalize_path("res://../qa/导演专项/")
	DirAccess.make_dir_recursive_absolute(folder)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.testing=true
	g.book=load("res://night_book.gd").new()
	g.book.readonly=true
	g.hud.sel=g.title_choices().find("推门回家")
	b=g.get_node("HorrorDirector")
	b.performance.connect(timeline)
	b.core.tuning.chance.fill(0.0)
	await wait(1.5)
	key(KEY_ENTER)
	await wait(0.8)
	verify(b.frame.seen.is_empty(),"phone masks recognition")
	key(KEY_E)
	await walk(0,9.5)
	await aim(g.GATE,0.3)
	for i in 20: key(KEY_E)
	await wait(0.4)
	verify(g.opening and b.snapshot().is_empty(),"20 gate presses one opening and save barrier")
	await wait(1.3)
	await walk(0,5.4)
	verify(g.gate_open and b.frame.door_counts.get("gate",0)==1,"gate confirmed once")
	menu(KEY_F3)
	verify(b._panel.visible and b._panel.text.contains("HD01"),"F3 debug")
	menu(KEY_F4)
	verify(b._panel.text.contains("HD02"),"F4 debug")
	menu(KEY_F3)
	var before = roundtrip()
	force("HD01")
	await wait(1.6)
	verify(not b.modulation.is_empty() and b.modulation[0][3]<b.modulation[0][2],"yard attenuation")
	var mid = roundtrip()
	verify(not b.restore(before),"reject uncovered load")
	key(KEY_ESCAPE)
	var clock:float=b.core.now
	await wait(0.6)
	verify(b.core.now==clock,"pause freezes active")
	verify(b.restore(before) and b.core.counts.is_empty(),"restore before")
	verify(b.restore(mid) and absf(b.core.active.elapsed-mid.director.active.elapsed)<0.0001,"restore envelope mid")
	var bad = mid.duplicate(true)
	bad.director.world = {"chair":999.0}
	verify(not b.restore(bad) and b.core.now==clock,"reject corrupt prop atomically")
	bad=mid.duplicate(true)
	bad.anchor[0]=false
	verify(not b.restore(bad),"reject mismatched main checkpoint")
	key(KEY_ESCAPE)
	await wait(3.8)
	verify(b.core.active.is_empty() and b.core.counts.get("HD01")==1 and b.modulation.is_empty(),"finish restored cue once")
	await aim(Vector3(3.14,0.87,2.55))
	await wait(0.7)
	force("HD02")
	await wait(1.7)
	verify(b.modulation.size()==2 and b.modulation[0][3]<b.modulation[0][2] and b.modulation[1][3]>b.modulation[1][2],"west fire and wind oppose")
	release("HD02")
	await walk(0,-1.9)
	await aim(g.PHOTO)
	await wait(4.6)
	force("HD03")
	await wait(1.85)
	verify(b.modulation.size()==2 and b.modulation[0][3]<b.modulation[0][2] and b.modulation[1][3]>b.modulation[1][2],"candle levels diverge")
	key(KEY_E)
	await wait(0.4)
	verify(g.prayed and g.incense._offered and b.core.active.is_empty() and b.modulation.is_empty(),"altar preempts candles")
	await wait(4.1)
	await aim(Vector3(3.14,0.63,-2.23))
	await wait(0.65)
	verify(b.frame.seen.has("chair") and not b.core.force_event("HD04"),"visible chair even debug denied")
	await aim(Vector3(1.8,1.65,0.1))
	await wait(0.7)
	force("HD09")
	await wait(1.4)
	var midwin=roundtrip()
	var angle:float=b.core.world.get("window",0.0)
	verify(angle>0 and angle<deg_to_rad(4),"window hinge in motion")
	await wait(2.3)
	verify(load_covered(midwin) and is_equal_approx(angle,b.core.world.get("window",-1)),"restore moving window")
	await wait(2.6)
	verify(is_equal_approx(b.core.world.get("window",-1),deg_to_rad(4)),"window reached 4 deg")
	await aim(Vector3(2.1,0.96,-3.61))
	await wait(0.8)
	g.sound.next_events.wood_tick = g.sound.elapsed+98
	b._next_wood = g.sound.next_events.wood_tick
	b.next_beam = -1
	force("HD10")
	if b.beam_slot>=0:
		var spec=g.sound.slots[b.beam_slot].spec
		verify(spec.id=="wood_tick" and spec.y>2.6 and spec.event=="director.HD10","beam actual pool at "+str(Vector3(spec.x,spec.y,spec.z)))
		var slot=g.sound.slots[b.beam_slot]
		verify(b.snapshot().is_empty(),"one-shot save barrier")
		release("HD10")
		verify(not slot.player.playing,"beam source stopped")
	await walk(0,1.18)
	await walk(0,-1.82)
	await walk(-1.72,-1.82)
	await aim(Vector3(-3.12,1.21,-2.23))
	await wait(1.0)
	force("HD05")
	await wait(1.65)
	verify(b.modulation.size()==1 and b.modulation[0][0]==b.tv_light and b.tv_light.light_energy<0.28,"television reflection")
	release("HD05")
	var lamp=b.tv_light
	b.tv_light=null
	verify(b.core.reset_test("HD05") and b.core.reason("HD05",true)=="missing:reflection","missing light blocked")
	b.tv_light=lamp
	for channel in ["mirror","glass","tv","wall_shadow","floor_shadow"]:
		b.set_channels({"indirect":{"chair":[channel]}})
		await wait(0.1)
		verify(not b.core.force_event("HD04"),"denied "+channel)
	b.set_channels({"flashlight":true,"flash_dir":Vector3.RIGHT,"flash_angle":35.0})
	await wait(0.6)
	verify(not b.core.force_event("HD04"),"torch guard")
	b.set_channels({"flashlight":false})
	await wait(0.7)
	var still=roundtrip()
	var old_transform=b.chair.transform
	var old_box=b.chair_body.transform
	force("HD04")
	await wait(1.5)
	var changed=roundtrip()
	var shifted=b.chair.transform
	verify(not old_transform.is_equal_approx(shifted) and not old_box.is_equal_approx(b.chair_body.transform),"chair mesh and collider")
	verify(load_covered(still) and b.chair.transform.is_equal_approx(old_transform),"restore chair before")
	verify(load_covered(changed) and load_covered(changed) and shifted.is_equal_approx(b.chair.transform),"restore chair twice no accumulation")
	var incomplete=changed.duplicate(true)
	incomplete.director.world.erase("chair")
	verify(not load_covered(incomplete) and shifted.is_equal_approx(b.chair.transform),"missing committed chair rejected")
	incomplete.director.world.chair=deg_to_rad(14.)
	verify(not load_covered(incomplete) and shifted.is_equal_approx(b.chair.transform),"invalid chair variant rejected")
	verify(b.core.counts.get("HD04")==1 and not b.core.force_event("HD04"),"persistent limit")
	await walk(0,-1.82)
	await walk(0,3.24)
	await walk(-1.71,3.24)
	await aim(g.FACE,0.38)
	await wait(0.6)
	force("HD07")
	await wait(0.85)
	verify(b.grandma.effect=="grandma_listen" and b.save_barrier()=="contact","listening and contact lock")
	release("HD07")
	force("HD06")
	await wait(2.12)
	verify(b.modulation.size()==2 and b.modulation[0][3]<b.modulation[0][2] and b.modulation[1][3]<b.modulation[1][2],"flame and fire lower together")
	release("HD06")
	await walk(-0.72,3.24,true)
	await walk(-1.70,3.24)
	await aim(g.FACE,0.36)
	force("HD08")
	await wait(0.25)
	await walk(-2.39,3.24)
	await aim(g.FACE,0.22)
	verify(g.greeted and b.grandma.effect=="" and b.core.active.is_empty(),"greeting owns actor")
	verify(triggered.size()==10,"all ten adapters")
	var old_id=g.get_instance_id()
	key(KEY_ESCAPE)
	g.choose(2,1)
	for i in 200:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_instance_id()!=old_id: break
	g=current_scene
	g.testing=true
	b=g.get_node("HorrorDirector")
	await wait(1.0)
	verify(g.get_instance_id()!=old_id and g.mode=="play" and g.hud.phone and not g.greeted and not g.gate_open and b.core.counts.is_empty() and b.core.world.is_empty(),"pause restart clean")
	print("RESULT ",checks," errors=",errors," triggered=",triggered," peaks=",amps)
	var f=FileAccess.open(folder+"effects.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"errors":errors,"triggered":triggered,"peaks":amps,"events":observed},"\t"))
	f.close()
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)

