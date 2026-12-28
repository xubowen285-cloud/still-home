extends Node
## C605-C608. Scene-local. Story code owns decisions and dialogue timing.
signal reached_stop
signal returned_to_road
signal drive_finished
const IN_AT := 150.0
const OUT_AT := 162.0
const FADE := .8
var ride := AudioStreamPlayer.new()
var idle := AudioStreamPlayer.new()
var hand := AudioStreamPlayer3D.new()
var wrist:Node3D
var clips := {}
var route := ""
var variant := 0
var state := "off"
var used := false
var frozen := false
var pending_positions := []
var parked := false
var returned := false
var cross := 0.0
var ambience_gain := 1.0
var fx_gain := 1.0

func prepare(path:String, amb_bus:StringName=&"Master", fx_bus:StringName=&"Master") -> bool:
	if ride.get_parent()!=null or AudioServer.get_bus_index(amb_bus)<0 or AudioServer.get_bus_index(fx_bus)<0:
		return false
	var names := ["car_01","car_idle_01"]
	for n in range(1,7):
		names.append("car_cuff_%02d" % n)
		names.append("cloth_%02d" % n)
	for key in names:
		var file := path.path_join(str(key)+".ogg")
		if not FileAccess.file_exists(file): return false
		var clip := AudioStreamOggVorbis.load_from_file(file)
		if clip==null or clip.get_length()<=0: return false
		clips[key]=clip
	add_child(ride)
	add_child(idle)
	add_child(hand)
	ride.bus=amb_bus
	idle.bus=amb_bus
	hand.bus=fx_bus
	ride.stream=clips.car_01
	idle.stream=clips.car_idle_01
	idle.stream.loop=true
	ride.finished.connect(_finished)
	return true

func begin(branch:String, dinner_take:int) -> bool:
	if state!="off" or not ride.stream or branch not in ["self","hold"]: return false
	if dinner_take<1 or dinner_take>6: return false
	route=branch
	variant=dinner_take
	used=false
	parked=false
	returned=false
	cross=0
	state="driving"
	_bind_hand()
	_levels()
	ride.play()
	pause_audio(false)
	return true

func _bind_hand() -> void:
	hand.stream=clips[("car_cuff_%02d" if route=="hold" else "cloth_%02d") % variant]
	hand.unit_size=.45
	hand.max_distance=4
	hand.attenuation_filter_cutoff_hz=12500
	_place_hand()

func _place_hand() -> void:
	if is_instance_valid(wrist):
		hand.global_position=wrist.global_position
	else:
		var cam:=get_viewport().get_camera_3d()
		if cam:
			hand.global_position=cam.to_global(Vector3(-.49 if route=="hold" else .12,-.29,-.37))

func roll_sleeve() -> bool:
	if frozen or used or not parked or state not in ["driving","to_idle","waiting"]: return false
	used=true
	_place_hand()
	hand.play()
	return true

## Called only after animation, silence and V15 have finished. No automatic choice or dialogue.
func depart() -> bool:
	if state!="waiting" or not used or hand.playing or frozen: return false
	state="to_road"
	ride.play(OUT_AT)
	return true

func set_levels(amb:float, fx:float) -> void:
	ambience_gain=clampf(amb,0.0,1.0)
	fx_gain=clampf(fx,0.0,1.0)
	_levels()

func _levels() -> void:
	ride.volume_db=linear_to_db(maxf(.00001,ambience_gain*cos(cross*PI*.5)))
	idle.volume_db=linear_to_db(maxf(.00001,ambience_gain*sin(cross*PI*.5)))
	hand.volume_db=linear_to_db(maxf(.00001,fx_gain*.48))

func _process(delta:float) -> void:
	if frozen or state=="off": return
	if hand.playing: _place_hand()
	if state=="driving":
		if ride.get_playback_position()>=141 and not parked:
			parked=true
			reached_stop.emit()
		if ride.get_playback_position()>=IN_AT:
			state="to_idle"
			idle.play(3.2) # Decouple from the same 150 s section in the stereo print.
	elif state=="to_idle":
		cross=minf(cross+delta/FADE,1.0)
		_levels()
		if cross>=1:
			ride.stop()
			state="waiting"
	elif state=="to_road":
		cross=maxf(cross-delta/FADE,0.0)
		_levels()
		if cross<=0:
			idle.stop()
			state="leaving"
	elif state=="leaving" and not returned and ride.get_playback_position()>=165.0:
		returned=true
		returned_to_road.emit()

func pause_audio(yes:bool) -> void:
	frozen=yes
	for p in [ride,idle,hand]: p.stream_paused=yes
	if not yes and not pending_positions.is_empty():
		for n in range(3):
			if pending_positions[n]>=0: [ride,idle,hand][n].play(pending_positions[n])
		pending_positions.clear()

func save_audio() -> Dictionary:
	var pos := []
	for p in [ride,idle,hand]: pos.append(p.get_playback_position() if (p.playing or p.stream_paused) else -1.0)
	if not pending_positions.is_empty(): pos=pending_positions.duplicate()
	return {"route":route,"variant":variant,"used":used,"parked":parked,"returned":returned,
		"state":state,"cross":cross,"frozen":frozen,"pos":pos}

func restore_audio(s:Dictionary) -> bool:
	if not ride.stream or s.get("route","") not in ["hold","self"] or int(s.get("variant",0)) not in range(1,7): return false
	if s.get("state","") not in ["off","driving","to_idle","waiting","to_road","leaving"]: return false
	if s.get("pos",[]).size()!=3: return false
	stop_audio()
	route=s.route
	variant=int(s.variant)
	used=s.used
	parked=s.parked
	returned=s.returned
	state=s.state
	cross=clampf(s.cross,0,1)
	_bind_hand()
	_levels()
	pending_positions=s.pos.duplicate()
	pause_audio(s.frozen)
	return true

func stop_audio() -> void:
	pending_positions.clear()
	pause_audio(false)
	for p in [ride,idle,hand]: p.stop()
	state="off"

func _finished() -> void:
	if state=="leaving":
		stop_audio()
		drive_finished.emit()


