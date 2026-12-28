extends "res://horror_director/tests/route.gd"
## Real-time Dummy or --wasapi with process-local Master muted. Do not use
## --fixed-fps here: the animation and the audio thread must share wall time.

class FrameProbe extends Node:
	var bench
	func _process(_dt):
		bench.on_pose()

var sample_rate := 0
var taps := []
var watched := {}
var wood: MeshInstance3D
var voice := {}
var bowl := {}
var signal_counts := {"chop":0, "voice":0}
var prior := []
var records := []
var started := 0
var max_step := 0
var last_mix := 0
var active := false
var master: AudioEffectCapture
var boundaries := []
var mix_blocks := []
var current_wall := 0
var wasapi := false
var mute_checks := 0

func safe_output() -> bool:
	if not wasapi: return true
	if AudioServer.get_bus_name(0) != "Master" or not AudioServer.is_bus_mute(0):
		AudioServer.set_bus_mute(0,true)
		active = false
		print("STOP: process Master mute check failed")
		quit(2)
		return false
	mute_checks += 1
	return true

func tap(bus: String) -> AudioEffectCapture:
	var fx := AudioEffectCapture.new()
	fx.buffer_length = 1.2
	var index := AudioServer.get_bus_index(bus)
	AudioServer.add_bus_effect(index,fx)
	return fx

func gap_mm() -> float:
	var knife := g.cast.knife as MeshInstance3D
	if not wood or not knife: return INF
	var bottom := Vector3(0,INF,0)
	for vertex in knife.mesh.get_faces():
		var p := knife.global_transform * vertex
		if p.y < bottom.y: bottom = p
	var faces := wood.mesh.get_faces()
	var top := -INF
	for i in range(0,faces.size(),3):
		var hit = Geometry3D.ray_intersects_triangle(bottom+Vector3.UP,Vector3.DOWN,
			wood.global_transform*faces[i],wood.global_transform*faces[i+1],wood.global_transform*faces[i+2])
		if hit != null: top=maxf(top,hit.y)
	return (bottom.y-top)*1000.0

# 2 ms stereo RMS, relative threshold sustained across two adjacent bins.
# Retain the envelope for remeasurement; never write the soundtrack.
func analyze(r: Dictionary):
	var pcm: PackedVector2Array = r.pcm
	r.erase("pcm")
	var width := roundi(sample_rate*0.002)
	var env := PackedFloat32Array()
	var peak := 0.0
	for i in range(0,pcm.size()-width+1,width):
		var energy := 0.0
		for j in range(i,i+width):
			energy += pcm[j].length_squared()
		var rms := sqrt(energy/(2.0*width))
		peak = maxf(peak,rms)
		env.append(rms)
	r.peak_rms = peak
	r.bin_frames = width
	r.frames = pcm.size()
	r.envelope = env
	r.delays_ms = {}
	for db in [-40,-30,-20]:
		var level := maxf(0.0001,peak*db_to_linear(db))
		for i in range(env.size()-1):
			if env[i] >= level and env[i+1] >= level:
				var onset: int = r.start + i*width
				# get_pushed_frames() is the END of the completed block.
				# Date the first sample from the callback that produced it,
				# not from the preceding callback or its end cursor.
				var start_us := 0
				var within_block := 0
				for block in mix_blocks:
					if block[0] <= onset and onset < block[1]:
						start_us = block[2]
						within_block = onset - block[0]
						break
				if start_us <= 0: continue
				var onset_us := start_us + roundi(within_block * 1.0e6/sample_rate)
				r.delays_ms[str(db)] = snappedf((onset_us-r.pose_us)/1000.0,0.01)
				if db == -30:
					r.onset_sample = onset
					r.onset_us = onset_us
					r.callback_wait_ms = snappedf((start_us-r.pose_us)/1000.0,0.01)
					r.inside_block_ms = snappedf(within_block*1000.0/sample_rate,0.01)
					r.delay_ms = r.delays_ms[str(db)]
				break
	r.detected = r.has("delay_ms") and r.pose_us > 0
	check(r.detected, "missing PCM or pose for "+r.id)
	print("A/V ",r.id," ",r.clip," slot=",r.slot," delay_ms=",r.get("delay_ms","missing"),
		" callback_wait_ms=",r.get("callback_wait_ms","missing")," RMS=",snappedf(peak,0.00001)," frame=",r.pose_frame)
	records.append(r)

func on_pose():
	if not active or not safe_output(): return
	# Freeze the mixer just long enough to drain the rings and read its cursor.
	AudioServer.lock()
	var now: int = master.get_pushed_frames()
	var sub_ms := AudioServer.get_time_since_last_mix()*1000.0
	var next_ms := AudioServer.get_time_to_next_mix()*1000.0
	var wall := Time.get_ticks_usec()-started
	current_wall = wall
	master.clear_buffer()
	var parts := {}
	for i in taps.size():
		var t: AudioEffectCapture = taps[i]
		var n := t.get_frames_available()
		if n>0 and watched.has(i):
			parts[i] = t.get_buffer(n)
		else:
			t.clear_buffer()
	AudioServer.unlock()
	if now != last_mix:
		var block_size := maxi(1,roundi((sub_ms+next_ms)*sample_rate/1000.0))
		var first := last_mix
		if block_size < 32 or (now-last_mix)%block_size != 0:
			block_size = now-last_mix
		while first<now:
			var ago := sub_ms*1000.0 + (now-first-block_size)*1.0e6/sample_rate
			mix_blocks.append([first,first+block_size,wall-roundi(ago)])
			first += block_size
	if last_mix > 0: max_step = maxi(max_step,now-last_mix)
	last_mix = now
	if boundaries.size()<20 and now>0:
		boundaries.append([now,snappedf(sub_ms,0.01),snappedf(next_ms,0.01)])
	for i in watched.keys():
		var r: Dictionary = watched[i]
		if parts.has(i):
			var part: PackedVector2Array = parts[i]
			if now-part.size() != r.start+r.pcm.size():
				r.sample_gaps += 1
			r.pcm.append_array(part)
		if r.pcm.size() > sample_rate*0.31 or wall-r.time_us > 600000:
			watched.erase(i)
			analyze(r)
	var jaw: float = g.cast.face.get_blend_shape_value(1)
	if not voice.is_empty() and voice.pose_us == 0 and jaw >= 0.01:
		mark_pose(voice,now)
		voice.jaw = jaw
	if bowl.get("pose_us",0) == 0 and g.cast.bowl.position.y > g.cast.BOWL.y+0.001:
		mark_pose(bowl,now)
		bowl.rise_mm = (g.cast.bowl.position.y-g.cast.BOWL.y)*1000
	for i in g.sound.slots.size():
		var slot: Dictionary = g.sound.slots[i]
		var d: Dictionary = slot.spec
		if is_same(prior[i],d): continue
		prior[i] = d
		if d.is_empty(): continue
		var id: String = "voice" if d.event=="c1.grandma" else d.id
		if id not in ["chop","voice","bowl"]: continue
		if watched.has(i): analyze(watched[i])
		var r := {"id":id,"slot":i,"request_frame":Engine.get_process_frames(),"time_us":wall,
			"start":now,"pose_us":0,"pose_frame":0,"pose_block":0,"pitch":d.pitch,
			"sub_ms":sub_ms,"clip":g.sound.bank[d.id][d.index],"pcm":PackedVector2Array(),"sample_gaps":0}
		if id == "chop":
			mark_pose(r,now)
			r.board_gap_mm = gap_mm()
			check(r.board_gap_mm >= -0.1 and r.board_gap_mm < 1.0,"blade contact")
		elif id == "voice":
			voice = r
		elif id == "bowl":
			r.merge(bowl,true)
			bowl = r
		watched[i] = r

func mark_pose(r: Dictionary, block: int) -> void:
	r.pose_us = current_wall
	r.pose_block = block
	r.pose_frame = Engine.get_process_frames()

func run():
	wasapi = "--wasapi" in OS.get_cmdline_user_args()
	var requested := "WASAPI" if wasapi else "Dummy"
	if wasapi: AudioServer.set_bus_mute(0,true)
	if not safe_output(): return
	print("Pre-scene driver=",AudioServer.get_driver_name()," requested=",requested,
		" Master muted=",AudioServer.is_bus_mute(0))
	if AudioServer.get_driver_name() != requested:
		print("STOP: wrong driver")
		quit(2)
		return
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	if not safe_output(): return
	current_scene = g
	g.testing = true
	b = g.get_node_or_null("HorrorDirector")
	if not b:
		print("STOP: need a loaded scene")
		quit(2)
		return
	await wait(0.55)
	if not safe_output(): return
	var latency_ms := AudioServer.get_output_latency()*1000.0
	if not g.sound.loaded:
		print("STOP: mixer unavailable")
		quit(2)
		return
	wood = g.house.find_child("F_榆木砧板",true,false) as MeshInstance3D
	g.sound.rng.seed = 724
	sample_rate = roundi(AudioServer.get_mix_rate())
	for slot in g.sound.slots:
		taps.append(tap(slot.bus))
		prior.append(slot.spec)
	master = tap(g.sound.buses.master)
	var probe := FrameProbe.new()
	probe.bench = self
	probe.process_priority = 150
	g.add_child(probe)
	g.cast.chop.connect(func():
		if g.gate_open and g.active: signal_counts.chop += 1)
	g.cast.speak.connect(func(): signal_counts.voice += 1)
	print("AudioServer ",AudioServer.get_driver_name()," / ",sample_rate," Hz / slot taps=",taps.size(),
		" / ",Engine.get_version_info().string," / ",DisplayServer.get_name())
	started = Time.get_ticks_usec()
	active = true
	await wait(0.6)
	print("Clock ",boundaries)
	key(KEY_ENTER)
	await wait(0.65)
	key(KEY_E)
	await walk(0,9.46)
	await aim(g.GATE,0.45)
	check(g.action=="gate","gate action")
	key(KEY_E)
	await wait(1.8)
	await walk(0,6.52)
	await walk(0,3.24)
	await walk(-1.72,3.24)
	await aim(g.FACE,0.48)
	await wait(3.8)
	await walk(-2.42,3.24)
	await aim(g.FACE,0.35)
	await wait(6.0)
	active = false
	if not safe_output(): return
	var discarded := master.get_discarded_frames()
	for t in taps: discarded += t.get_discarded_frames()
	var counts := {"chop":0,"voice":0,"bowl":0}
	var within := 0
	var lost := 0
	for r in records:
		counts[r.id] += 1
		if r.detected and absf(r.delay_ms)<=50: within += 1
		lost += r.sample_gaps
	check(counts.chop >= 5 and counts.chop==signal_counts.chop and counts.voice==1 and counts.bowl==1
		and counts.voice==signal_counts.voice, "cue counts")
	check(discarded == 0 and lost == 0 and watched.is_empty(), "ring continuity")
	var report := {"version":Engine.get_version_info().string,"host":ProjectSettings.get_setting("application/config/version"),
		"seed":str(b.core.rng.seed),"audio_seed":724,"driver":AudioServer.get_driver_name(),"rate":sample_rate,
		"method":"Per-slot stereo post-LPF, pre-group DSP. 2 ms RMS >= -30 dB relative to local peak, floor 0.0001, two bins. Positive means sound later. Pose at impact, jaw >= .01 or bowl rise > 1 mm. No microphone.",
		"mix_reference":[ "pushed_frames", "since_mix_ms", "to_next_mix_ms" ],"initial_clock":boundaries,
		"callback_fields":["sample_begin_inclusive","sample_end_exclusive","wall_us"],"callbacks":mix_blocks,
		"wall_seconds":(Time.get_ticks_usec()-started)/1e6,"audio_seconds":last_mix/float(sample_rate),
		"signals":signal_counts,"counts":counts,"within_50ms":within,"sample_gaps":lost,
		"discarded":discarded,"largest_poll_frames":max_step,"events":records,"errors":errors}
	if wasapi:
		report.process_master_mute_checks = mute_checks
		report.driver_estimated_output_latency_ms = latency_ms
		print("Process Master muted checks=",mute_checks," driver estimated latency_ms=",latency_ms)
	var file := FileAccess.open(folder+("av_wasapi.json" if wasapi else "av_samples.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	file.close()
	print("Counts ",counts," signals ",signal_counts," within 50ms ",within,"/",records.size(),
		" gaps=",lost," discarded=",discarded," wall=",report.wall_seconds," mix=",report.audio_seconds," errors=",errors)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)
