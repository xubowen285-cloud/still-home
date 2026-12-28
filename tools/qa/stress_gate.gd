extends SceneTree
## Invoke via tools/qa/stress_suite.ps1 -Cases gate
## -- --director-debug --director-seed=27
## No production close action exists. The only direct gate writes are the
## fixture reset after crossing. Never erase story, sound or sensor records.
const CYCLES := 50
var home
var bridge
var closed_left: Transform3D
var closed_right: Transform3D
var failures := []
var checks := 0
var passes := 0
var freezes := 0
var resets := 0
var starts := 0
var story_calls := 0
var preemptions := 0
var iteration := 0


func _initialize() -> void:
	if not preload('res://../tools/qa/stress_guard.gd').isolate():
		quit(17)
		return
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append([iteration,label])
		print("FAIL ",iteration," ",label)


func key(code: int) -> void:
	var event := InputEventKey.new()
	event.pressed=true
	event.keycode=code
	home._input(event)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func walk_to(z: float) -> bool:
	var decreasing: bool = home.body.position.z>z
	home.body.rotation.y=0.0 if decreasing else PI
	home.pitch=-0.2
	home.test_motion=Vector2(0,-1)
	for n in 220:
		await physics_frame
		var remaining: float = (home.body.position.z-z)*(1.0 if decreasing else -1.0)
		if remaining<0.12:
			break
	home.test_motion=Vector2.ZERO
	await frames(16)
	return absf(home.body.position.z-z)<0.22


func ray(from: Vector3, to: Vector3) -> String:
	var query := PhysicsRayQueryParameters3D.create(from,to,1,[home.body.get_rid()])
	var result: Dictionary = home.get_world_3d().direct_space_state.intersect_ray(query)
	return "" if result.is_empty() else str(result.collider.name)


func geometry(open: bool, phase: String) -> void:
	var center := ray(Vector3(0.25,1.25,9.3),Vector3(0.25,1.25,6.9))
	var expected := "" if open else "GateClosed"
	check(center==expected,"%s central ray hit '%s', expected '%s'"%[phase,center,expected])
	for side in [-1,1]:
		var lateral := ray(Vector3(0.62*side,1.3,7.56),Vector3(1.36*side,1.3,7.56))
		check(lateral==("GateOpen" if open else ""),"%s side %d ray hit '%s'"%[phase,side,lateral])
	var start := Transform3D(Basis.IDENTITY,Vector3(0,0.05,9.32))
	var collides: bool = home.body.test_move(start,Vector3(0,0,-2.64))
	check(collides!=open,phase+" player capsule sweep")


func fixture_reset() -> void:
	check(absf(home.body.position.z-home.GATE.z)>1.23,"reset only clear of the leaf sweep")
	home.leaf_l.transform=closed_left
	home.leaf_r.transform=closed_right
	home.physics.set_gate_open(false)
	home.gate_open=false
	resets+=1


func observe(phase: String, id: String, details: Dictionary) -> void:
	if phase=="story" and id=="H101":
		story_calls+=1
	if phase=="interrupt" and id=="HD01":
		print("HD01 interrupted by ",details.detail.note," at gate opening, busy=",bridge.frame.busy)
		if "H101" in bridge.frame.busy:
			preemptions+=1


func cycle() -> void:
	var initial_errors := failures.size()
	var outside := iteration%2==1
	var expected := (iteration-1)*2
	home.body.rotation.y=0.0 if outside else PI
	home.pitch=-0.2
	await frames(36)
	check(home.action=="gate" and not home.gate_open and not home.opening,"host offers gate action")
	check(bridge.frame.door_counts.get("gate",0)==expected,"closed edge count")
	geometry(false,"closed")
	if iteration==2:
		var reason: String=bridge.core.reason("HD01",true)
		check(bridge.core.force_event("HD01"),"start yard event: "+reason)
		await frames(12)
		check(bridge.core.active.get("id")=="HD01" and not bridge.modulation.is_empty(),"ambient mix active before E")
	var t: float=bridge.core.now
	for i in 5:
		key(KEY_E)
	if home.opening and not home.gate_open:
		starts+=1
	check(home.opening and not home.gate_open,"host starts opening after repeated E")
	await frames(27)
	check(home.opening and not home.gate_open and "H101" in bridge.frame.busy,"partial opening blocks random work")
	check(bridge.save_barrier()=="interaction" and bridge.snapshot().is_empty(),"no save while moving")
	check(bridge.core.active.is_empty() and bridge.modulation.is_empty(),"no competing mix")
	check(0.0<home.leaf_l.rotation.y and home.leaf_l.rotation.y<PI*0.495 and home.leaf_r.rotation.y<0,
		"both visible leaves moving")
	check(bridge.frame.door_counts.get("gate",0)==expected,"no opening edge before final pose")
	geometry(false,"partial")
	key(KEY_ESCAPE)
	var pose: Transform3D=home.leaf_l.transform
	var right: Transform3D=home.leaf_r.transform
	var hold: float=bridge.core.now
	await frames(15)
	var frozen: bool=paused and home.mode=="pause" and home.opening and not home.gate_open and bridge.core.now==hold and home.leaf_l.transform==pose and home.leaf_r.transform==right
	check(frozen,"pause freezes both leaves and director time")
	if frozen:
		freezes+=1
	key(KEY_ESCAPE)
	for i in 4:
		key(KEY_E)
	for i in 90:
		await physics_frame
		if home.gate_open:
			break
	var elapsed: float=bridge.core.now-t
	check(not paused and not home.opening and home.gate_open and absf(elapsed-1.39)<0.075,
		"host opening duration excluding pause %.3f s"%elapsed)
	await frames(5)
	check(absf(home.leaf_l.rotation.y-PI*0.495)<0.001 and absf(home.leaf_r.rotation.y+PI*0.495)<0.001,"both final poses")
	geometry(true,"open")
	check(bridge.frame.door_counts.gate==expected+1 and bridge.frame.doors.gate,"one open edge")
	check(home.sound.doors.get("gate",-1.0)>0.99,"audio portal open")
	check(home.action!="gate" and not home.has_method("close_gate"),"no close action in original host")
	if await walk_to(6.42 if outside else 9.49):
		passes+=1
	else:
		check(false,"actual player traversal")
		return
	fixture_reset()
	await frames(5)
	geometry(false,"fixture reset")
	check(bridge.frame.door_counts.gate==expected+2 and not bridge.frame.doors.gate,"one fixture close edge")
	check(home.sound.doors.get("gate",-1.0)<0.001,"audio portal reset")
	check(bridge.frame.interactions["gate.open"]==iteration and bridge.frame.interactions["gate.close"]==iteration,
		"cumulative sensor history")
	print("round=%02d side=%s opening=%.3fs pause=%s edges=%d crossings=%d test_resets=%d errors=%d" % [
		iteration,"road" if outside else "yard",elapsed,frozen,bridge.frame.door_counts.gate,passes,resets,failures.size()-initial_errors])


func _run() -> void:
	print("072 ",Engine.get_version_info().string," ",DisplayServer.get_name()," physics=",Engine.physics_ticks_per_second)
	print("真实首章 Home._input(E)、门扇 Tween、碰撞层、玩家胶囊、听觉门与导演。没有正式关门动作。")
	print("每轮走到门扇范围外后，测试直接恢复初始变换、关闭碰撞及 gate_open=false。未模拟关门动画或关门声。")
	print("自然抽签关闭。第二轮仅用开发命令开始 HD01，以实测开门抢占。测试未清除任何剧情、声音或交互历史。")
	home=load("res://main.tscn").instantiate()
	root.add_child(home)
	current_scene=home
	home.testing=true
	# A player's existing continuation would make Enter leave chapter one.
	home.book=load("res://night_book.gd").new()
	home.book.readonly=true
	home.hud.sel=home.title_choices().find("推门回家")
	bridge=home.get_node("HorrorDirector")
	bridge.core.tuning.chance.fill(0.0)
	bridge.performance.connect(observe)
	closed_left=home.leaf_l.transform
	closed_right=home.leaf_r.transform
	await frames(8)
	key(KEY_ENTER)
	await frames(3)
	key(KEY_E)
	check(await walk_to(9.49),"initial road approach")
	for n in CYCLES:
		iteration=n+1
		await cycle()
		if not failures.is_empty():
			break
	check(story_calls==1 and home.sound.seen.has("c1.gate"),"H101 notification once and first gate sound registered")
	check(preemptions==1,"E preempts HD01")
	check(starts==50 and passes==50 and resets==50 and freezes==50,"50 complete fixture cycles")
	check(bridge.core.active.is_empty() and bridge.modulation.is_empty() and not paused,"clean end")
	var history: Array=bridge.frame.history.filter(func(row): return row.id in ["gate.open","gate.close"])
	check(history.size()==100,"100 retained door changes")
	for i in history.size():
		check(history[i].id==("gate.open" if i%2==0 else "gate.close"),"alternating open/close record")
	print("host_opens=",starts," fixture_resets=",resets," crossings=",passes," pauses=",freezes,
		" edge_history=",history.size()," H101=",story_calls," preemption=",preemptions," checks=",checks," failures=",failures.size())
	quit(1 if failures.size()>0 else 0)

