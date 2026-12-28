extends SceneTree
const Director = preload("res://home_audio.gd")
const Chapter = preload("res://chapter_one.gd")
var a := Director.new()
var cam := Camera3D.new()
var capture := AudioEffectCapture.new()
var checks := {}
var failed := []

class ActorProbe extends Node3D:
	signal chop
	signal speak
	var actor := Node3D.new()

func _initialize() -> void:
	run.call_deferred()

func check(label:String, status:bool, evidence:Variant) -> void:
	checks[label]={"ok":status,"observed":evidence}
	if not status:
		failed.append(label)
		printerr("FAIL ",label," ",evidence)

func channel_rms() -> Array:
	capture.clear_buffer()
	await create_timer(.32).timeout
	var frames:=capture.get_frames_available()
	var audio:=capture.get_buffer(frames)
	var energy:=Vector2.ZERO
	for frame in audio: energy+=frame*frame
	return [sqrt(energy.x/maxi(1,frames)),sqrt(energy.y/maxi(1,frames)),frames]

func knife_take(amount:float) -> Dictionary:
	a.portal("kitchenDoor",amount)
	capture.clear_buffer()
	var slot:=a.play_at("chop",a.anchor("board"),{"index":1,"db":-2})
	await create_timer(.58).timeout
	var frames:=capture.get_frames_available()
	var data:=capture.get_buffer(frames)
	var energy:=0.0
	var diff:=0.0
	var prior:=Vector2.ZERO
	for sample in data:
		energy+=sample.length_squared()
		diff+=(sample-prior).length_squared()
		prior=sample
	return {"slot":slot,"frames":frames,"energy":energy,"difference_ratio":diff/maxf(energy,.00000001)}

func run() -> void:
	var before:=AudioServer.bus_count
	root.add_child(cam)
	cam.current=true
	root.add_child(a)
	cam.position=Vector3(0,1.54,4.0)
	if not a.setup(cam):
		printerr("Needs generated/manifest.json")
		quit(2)
		return
	a.enter("c1")
	var files:=0
	var bad:=[]
	var begin:=Time.get_ticks_usec()
	for key in a.bank:
		for i in a.bank[key].size():
			var wav:=a.load_clip(key,i)
			if not wav or wav.mix_rate!=48000 or wav.stereo or wav.format!=AudioStreamWAV.FORMAT_16_BITS or wav.get_length()<=0:
				bad.append([key,i])
			files+=1
	var load_ms:=(Time.get_ticks_usec()-begin)/1000.0
	check("decode",bad.is_empty() and files>0,{"groups":a.bank.size(),"files":files,"bad":bad,"warm_all_ms":load_ms})
	var controls:={}
	for key in a.GROUPS:
		var x:=.29+.1*controls.size()
		a.level(key,x)
		controls[key]=db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(a.buses[key])))
	var ok:=true
	for k in controls:
		ok=ok and is_equal_approx(controls[k],a.levels[k])
		a.level(k,.72 if k=="master" else 1)
	check("five_controls",ok,controls)
	var board:=a.anchor("board")
	var open:=a.route(cam.position,board)
	a.portal("kitchenDoor",0)
	var shut:=a.route(cam.position,board)
	a.portal("small",1)
	var window:=a.route(cam.position,board)
	a.portal("small",0)
	a.portal("kitchenDoor",1)
	check("door_lowpass",open.db>shut.db and open.hz>shut.hz,[open,shut])
	check("window_path",window.ids==["small"] and window.db>shut.db and window.hz>shut.hz,window)
	var close:=a.route(cam.position,cam.position+Vector3.RIGHT)
	var far:=a.route(cam.position,cam.position+Vector3.RIGHT*4)
	check("distance",close.db>far.db,[close.db,far.db])
	var fixed:=cam.position+Vector3.RIGHT*1.4+Vector3.FORWARD*.6
	var sid:=a.play_at("sheet",fixed,{"loop":true,"db":-4,"index":1})
	capture.buffer_length=1
	AudioServer.add_bus_effect(AudioServer.get_bus_index(a.buses.master),capture)
	await create_timer(.21).timeout
	var right:Array=await channel_rms()
	cam.rotation.y=PI
	await create_timer(.16).timeout
	var left:Array=await channel_rms()
	check("stereo_yaw",right[1]>right[0]*1.1 and left[0]>left[1]*1.1 and a.slots[sid].player.global_position.is_equal_approx(fixed),
		{"before_L_R_frames":right,"after_L_R_frames":left,"fixed":fixed})
	a.level("fx",0)
	await create_timer(.95).timeout
	var muted:Array=await channel_rms()
	check("mute_signal",muted[2]>0 and muted[0]+muted[1]<.00005,muted)
	a.level("fx",1)
	a.set_paused(true)
	var t:=a.elapsed
	var cursor:float=a.slots[sid].player.get_playback_position()
	await create_timer(.13).timeout
	var now:float=a.slots[sid].player.get_playback_position()
	check("pause",is_equal_approx(a.elapsed,t) and absf(cursor-now)<.04 and a.slots[sid].player.stream_paused,[t,a.elapsed,cursor,now])
	a.set_paused(false)
	await create_timer(.11).timeout
	check("resume",a.elapsed>t and not a.slots[sid].player.stream_paused,[t,a.elapsed])
	a.stop_all()
	if a.bank.has("chop"):
		cam.rotation.y=0
		await create_timer(1.05).timeout
		var closed:=await knife_take(0)
		await create_timer(.61).timeout
		var opened:=await knife_take(1)
		check("board_signal",closed.energy>0 and opened.energy>closed.energy*2 and opened.difference_ratio>closed.difference_ratio,
			{"open":opened,"closed":closed})
	var actor:=ActorProbe.new()
	root.add_child(actor)
	actor.add_child(actor.actor)
	actor.actor.position=Vector3(-3.12,.081,2.035)
	a.sync_grandma(actor,{"chop":"wood_tick","grandma":"sheet","father":"cloth"})
	cam.position=Vector3(-3.1,1.5,2.55)
	cam.rotation.y=0
	await create_timer(.3).timeout
	var wet1:=a.verb.wet
	actor.chop.emit()
	actor.speak.emit()
	var orig:Vector3=a.slots[1].player.global_position
	actor.actor.position.x-=.47
	await create_timer(.27).timeout
	var after:Vector3=a.slots[1].player.global_position
	check("animation_signals_test_clips",a.seen.has("c1.greet") and after.x<orig.x-.4 and a.duck>.9,[orig,after,a.duck])
	a.stop_all()
	var history:=[]
	for i in 48:
		var k:=a.play_at("step_cement",cam.position,{"local":true})
		if k<0: break
		history.append(a.slots[k].spec.index)
		a.stop_all()
	ok=history.size()==48
	for i in range(1,history.size()): ok=ok and history[i]!=history[i-1]
	check("variant_no_adjacent",ok,history)
	var offers:=[{"id":"bed_load","event":"test.weak","priority":50,"chapter":"c1","scare":true,"pos":board},
		{"id":"bracelet","event":"test.strong","priority":75,"chapter":"c1","scare":true,"pos":board}]
	var first:=a.consider(.56,offers)
	cam.rotation.y=PI
	var turn:=a.consider(.5,offers)
	cam.rotation.y=0
	var reset:=a.consider(.41,offers)
	var pick:=a.consider(.45,offers)
	check("turn_dwell_priority",first==-1 and turn==-1 and reset==-1 and pick>=0 and a.seen.has("test.strong") and not a.seen.has("test.weak"),[first,turn,reset,pick,a.seen.duplicate()])
	var retrigger:=a.play_at("coffin",board,{"scare":true,"event":"test.immediate"})
	a.stop_all()
	var cooldown:=a.play_at("coffin",board,{"scare":true,"event":"test.early"})
	a._process(17)
	var saved_sid:=a.play_at("coffin",board,{"scare":true,"event":"test.next"})
	var count:=0
	for i in 600:
		if a.consider(1.0,offers)>=0: count+=1
	check("mutex_cooldown_dwell",retrigger==-1 and cooldown==-1 and saved_sid>=0 and count==0,
		{"during":retrigger,"early":cooldown,"after_simulated_17s":saved_sid,"extra_in_600_probes":count})
	a.portal("small",.67)
	a.phase=3
	a.play_at("sheet",board,{"loop":true,"group":"amb"})
	await create_timer(.14).timeout
	a.set_paused(true)
	var snapshot:Dictionary=JSON.parse_string(JSON.stringify(a.snapshot()))
	a.enter("c2")
	check("chapter_stop",a.snapshot().voices.is_empty(),a.chapter)
	var restored:=a.restore(snapshot)
	await create_timer(.12).timeout
	var state:=a.snapshot()
	var error:=0.0
	if state.voices.size()==2 and snapshot.voices.size()==2:
		for i in 2:
			error=maxf(error,absf(state.voices[i].offset-snapshot.voices[i].offset))
	check("restore",restored and a.chapter=="c1" and a.phase==3 and a.paused and state.voices.size()==2 and is_equal_approx(a.doors.small,.67) and state.rng==snapshot.rng and error<.01,
		{"active":state.voices.size(),"paused":a.paused,"phase":a.phase,"small":a.doors.small,"cursor_error_s":error})
	a.set_paused(false)
	await create_timer(.1).timeout
	check("resume_restored",a.snapshot().voices.size()==2 and a.snapshot().voices[0].offset>snapshot.voices[0].offset,a.snapshot().voices.size())
	a.enter("c2")
	a.enter("c1")
	a._process(20)
	check("once_reentry",a.play_at("bracelet",board,{"event":"test.strong"})<0,a.seen)
	cam.position=Vector3(0,1.55,-2)
	await create_timer(.4).timeout
	check("room_wet",a.room=="hall" and a.verb.wet>wet1+.035,{"kitchen":wet1,"hall":a.verb.wet})
	var amb:=a.play_at("sheet",cam.position,{"group":"amb","loop":true,"local":true})
	var states:=[]
	for i in 6:
		a.phase=i
		a._process(1)
		states.append(snappedf(a.slots[amb].player.volume_db,.01))
	check("phase_envelopes",states[0]>states[1] and states[1]>states[2] and states[2]>states[3] and states[3]>states[4] and states[5]>states[4],states)
	a.stop_all()
	var admitted:=0
	for i in 56:
		if a.play_at("cloth",cam.position,{"loop":true,"priority":10,"db":-30})>=0: admitted+=1
	var phone:=a.phone()
	await create_timer(.1).timeout
	check("pool_voice_priority",admitted==a.CAP and phone>=0 and a.get_child_count()==a.CAP,{"asked":56,"admitted":admitted,"voice_slot":phone})
	a.queue_free()
	actor.queue_free()
	await create_timer(.35).timeout
	var c:=Chapter.new()
	root.add_child(c)
	await process_frame
	cam.position=Vector3(0,1.62,9.42)
	c.space(cam.position,false,.01)
	c.step(false)
	var p:=c.play("gate",-4,Vector3(0,1.32,8.11))
	c.space(cam.position,false,.69)
	var half:float=c.doors.gate
	c.space(cam.position,true,.69)
	var final:=c.play("chop2",-2,c.BOARD,.79)
	check("host_calls",c.loaded and c.previous.has("step_path") and p!=null and c.length("gate")>1 and is_equal_approx(half,.5) and c.doors.gate==1 and c.phase==2 and final==null,
		{"gate": [half,c.doors.gate],"length":c.length("gate"),"step":c.previous.has("step_path"),"unauthorized_knock":final!=null})
	var host:Dictionary=c.aliases.duplicate()
	var can_audition:=c.bank.has("vo_grandma") and c.bank.has("vo_father")
	c.queue_free()
	await create_timer(.35).timeout
	if can_audition:
		var alt:=Chapter.new()
		alt.audition_takes=true
		root.add_child(alt)
		await process_frame
		var gm:=alt.play("grandma",0,Vector3(-3.08,1.49,2.12))
		var dad:=alt.play("father")
		var last_id:="vo_v18" if alt.bank.has("vo_v18") else "_host_father2"
		check("voice_opt_in",gm!=null and dad!=null and host.grandma=="_host_grandma" and host.father=="_host_father" and host.father2=="_host_father2" and alt.aliases.father2==last_id and alt.previous.has("vo_father") and alt.previous.has("vo_grandma"),
			{"default":host,"opt_in":alt.aliases})
		alt.queue_free()
		await create_timer(.35).timeout
	check("release",before==AudioServer.bus_count,[before,AudioServer.bus_count])
	var f:=FileAccess.open("res://report.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":Engine.get_version_info().string,"utc":Time.get_datetime_string_from_system(true),
		"driver":AudioServer.get_driver_name(),"mix_rate":AudioServer.get_mix_rate(),"checks":checks,"failed":failed},"\t")+"\n")
	f.close()
	print("Godot checks ",checks.size()," failed ",failed)
	quit(0 if failed.is_empty() else 1)
