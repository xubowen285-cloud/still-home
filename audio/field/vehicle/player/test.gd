extends SceneTree
const Drive=preload("res://drive.gd")
var d := Drive.new()
var cap := AudioEffectCapture.new()
var checks := {}
var failed := []
var stops := 0
var roads := 0
var ends := 0
func _initialize(): run.call_deferred()
func check(id:String,ok:bool,fact:Variant) -> void:
	checks[id]={"ok":ok,"value":fact}
	if not ok:
		printerr(id," ",fact)
		failed.append(id)
func run():
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	root.add_child(d)
	d.reached_stop.connect(func(): stops+=1)
	d.returned_to_road.connect(func(): roads+=1)
	d.drive_finished.connect(func(): ends+=1)
	cap.buffer_length=.6
	AudioServer.add_bus_effect(0,cap)
	var started:=Time.get_ticks_usec()
	if not d.prepare("res://clips"):
		quit(2)
		return
	check("warm_ms",d.clips.size()==14,(Time.get_ticks_usec()-started)/1000.)
	check("no_missing_memory",not d.begin("hold",0),d.state)
	for route in ["self","hold"]:
		check(route+"_start",d.begin(route,4) and not d.begin(route,3),d.state)
		check(route+"_early",not d.roll_sleeve() and not d.depart(),d.state)
		d.ride.seek(141.5)
		await create_timer(.14).timeout
		check(route+"_arrived",d.parked,stops)
		check(route+"_single",d.roll_sleeve() and not d.roll_sleeve(),d.used)
		check(route+"_sample",d.hand.stream==d.clips["cloth_04" if route=="self" else "car_cuff_04"],d.hand.global_position.x)
		d.ride.seek(150.2)
		await create_timer(.33).timeout
		d.pause_audio(true)
		var s:Dictionary=JSON.parse_string(JSON.stringify(d.save_audio()))
		await create_timer(.13).timeout
		check(route+"_freeze",is_equal_approx(s.cross,d.cross) and not d.depart(),s)
		check(route+"_restore",d.restore_audio(s) and d.frozen and d.used and d.save_audio().pos==s.pos and not d.hand.playing,d.state)
		d.pause_audio(false)
		await create_timer(.85).timeout
		check(route+"_idle",d.state=="waiting" and d.idle.playing and not d.ride.playing and not d.roll_sleeve(),d.state)
		d.idle.seek(d.idle.stream.get_length()-.15)
		await create_timer(.8).timeout
		cap.clear_buffer()
		await create_timer(.26).timeout
		var frames:=cap.get_buffer(cap.get_frames_available())
		var energy:=Vector2.ZERO
		for f in frames: energy+=f*f
		check(route+"_loop",d.idle.playing and d.idle.get_playback_position()<2 and energy.x>.01 and energy.y>.01,[frames.size(),energy])
		check(route+"_exit",d.depart() and not d.depart(),d.state)
		await create_timer(1.05).timeout
		d.ride.seek(166.0)
		await create_timer(.16).timeout
		check(route+"_on_road",d.returned and not d.idle.playing,d.state)
		d.ride.seek(182.73)
		await create_timer(.55).timeout
		check(route+"_finish",d.state=="off",ends)
	check("signals",stops==2 and roads==2 and ends==2,[stops,roads,ends])
	AudioServer.remove_bus_effect(0,0)
	var file:=FileAccess.open("res://report.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failed":failed,"godot":Engine.get_version_info().string,"driver":AudioServer.get_driver_name(),"rate":AudioServer.get_mix_rate()},"\t"))
	file.close()
	print(checks.size()," checks, failed ",failed)
	quit(0 if failed.is_empty() else 1)
