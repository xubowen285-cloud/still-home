extends "home_audio.gd"
## Optional adapter for game/main.gd. The host already connects cast signals.
const BOARD:=Vector3(-3.068,.942,1.55)
var allow_final_knock:=false
@export var audition_takes:=false
var aliases:={"grandma":"_host_grandma","father":"_host_father","father2":"_host_father2"}
var next_events:={"insect_l":6.0,"insect_r":12.0,"wood_tick":48.0,"dog":38.0}
var gate_elapsed:=-1.0
var quiet_now:=false
var loaded:=false
var folder:=""

func _ready() -> void:
	_boot.call_deferred()

func _boot() -> void:
	if loaded or not is_inside_tree(): return
	var ear:=get_viewport().get_camera_3d()
	if not ear: return
	if folder.is_empty():
		folder=get_script().resource_path.get_base_dir()+"/generated/"
	if not setup(ear,folder): return
	enter("c1")
	if bank.has("vo_v02_023") and bank.has("vo_v18_023"):
		aliases.father="vo_v02_023";aliases.father2="vo_v18_023"
	portal("gate",0)
	if audition_takes:
		var takes:={"grandma":"vo_grandma","father":"vo_father","father2":"vo_v18"}
		for key in takes:
			if bank.has(takes[key]): aliases[key]=takes[key]
	# Retain the host's temporary lines by explicit key. Never play a related line instead.
	for key in ["grandma","father","father2","buzz","dial","connect","hangup","chop1","chop2","chop3","dog","fire","yard"]:
		if (key=="yard" and bank.has("wind")) or (key.begins_with("chop") and bank.has("chop")):
			continue # Legacy files are intentionally absent from the release package.
		var id:String=aliases.get(key,key)
		if bank.has(id): continue
		var path:String="res://audio/"+key+".wav"
		if not ResourceLoader.exists(path): continue
		var wav:=load(path) as AudioStreamWAV
		if not wav: continue
		var looped:bool=key in ["yard","fire"]
		if looped:
			wav=wav.duplicate()
			wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
		bank[id]=[path]
		clips[base+path+str(looped)]=wav
	loaded=true
	if bank.has("wind"):
		play_at("wind",anchor("tree"),{"group":"amb","loop":true,"db":-10,"priority":60})
	elif bank.has("yard"):
		play_at("yard",anchor("tree"),{"group":"amb","loop":true,"db":-8,"priority":60})
	if bank.has("fire"):
		play_at("fire",anchor("fire"),{"group":"amb","loop":true,"db":-10,"priority":60})
	prime(["step_path","gate","step_cement","chop","insect","step_wood","step_soil",
		"dog","wood_tick","slipper","slipper_fast","gate_draw","gate_meet","sleeve_fold","sole_brake","blade_rest","vo_v17_023","vo_v27_seen_023","vo_v27_023",aliases.grandma,aliases.father,aliases.father2,"buzz","dial","connect","hangup"])

func play(key:String, db:=0.0, where:=Vector3.ZERO, pitch:=1.0) -> AudioStreamPlayer3D:
	if not loaded: _boot()
	if not loaded: return null
	var id:String=aliases.get(key,key)
	var opts:={"db":db,"pitch":pitch,"local":where==Vector3.ZERO}
	if key in ["buzz","dial","connect","hangup","gate","palm","scratch","car_cuff"]:
		opts.priority=80
	if key in ["grandma","father","father2"]:
		opts.group="voice"
		opts.event="c1."+key
	if key=="gate":
		gate_elapsed=0
		opts.event="c1.gate"
	if key=="chop2" and pitch<.85:
		if not allow_final_knock: return null
		opts.event="c1.last_knock"
		opts.scare=true
	if key.begins_with("chop") and bank.has("chop"): id="chop"
	var i:=play_at(id,where,opts)
	return slots[i].player if i>=0 else null

func length(key:String) -> float:
	var id:String=aliases.get(key,key)
	if not bank.has(id): return 2.5
	var wav:=load_clip(id,previous.get(id,0))
	return wav.get_length() if wav else 2.5

func step(inside:bool) -> void:
	if not loaded: return
	var pos:=camera.global_position
	var clip:="step_cement"
	if pos.z>8.12:
		clip="step_path"
	elif pos.x>2.1 and pos.z>4.22 and pos.z<7.69:
		clip="step_soil"
	elif absf(pos.x)<.82 and absf(pos.z-.116)<.13:
		clip="step_wood"
	play_at(clip,pos-Vector3.UP*1.57,{"db":-8.5 if inside else -7.0})

func chop() -> void:
	if not loaded: return
	if bank.has("chop"):
		_chop()
	else:
		play("chop"+str(rng.randi_range(1,3)),-4,BOARD)

func space(_pos:Vector3, quiet:bool, dt:float) -> void:
	if not loaded: _boot()
	if not loaded or paused or chapter!="c1": return
	if gate_elapsed>=0:
		gate_elapsed+=dt
		portal("gate",smoothstep(0,1.38,gate_elapsed))
		if gate_elapsed>=1.38: gate_elapsed=-1
	if quiet_now!=quiet:
		quiet_now=quiet
		phase=2 if quiet else 0
		if quiet:
			next_events.dog=elapsed+rng.randf_range(35,110)
			next_events.wood_tick=elapsed+rng.randf_range(40,120)
	for key in next_events:
		if elapsed<next_events[key]: continue
		var pos:=anchor("beam")
		var id:String=key
		var gain:=-15
		if key.begins_with("insect"):
			next_events[key]=elapsed+rng.randf_range(6,25)
			if quiet and key=="insect_r": continue
			id="insect"
			pos=Vector3(-1.4,.13,6.1) if key=="insect_l" else Vector3(3.63,.15,5.9)
		elif key=="dog":
			next_events[key]=elapsed+rng.randf_range(35,110)
			if quiet or room not in ["yard","road"]: continue
			pos=Vector3(8,.6,10.3) if rng.randf()>.5 else Vector3(-5,.6,11.1)
			gain=-6
		else:
			next_events[key]=elapsed+rng.randf_range(40,120)
			if quiet: continue
		play_at(id,pos,{"group":"amb","db":gain,"priority":10})

func snapshot() -> Dictionary:
	var data:=super.snapshot()
	data.next_events=next_events.duplicate()
	data.gate_elapsed=gate_elapsed
	data.quiet=quiet_now
	return data

func restore(data:Dictionary) -> bool:
	if not super.restore(data): return false
	next_events=data.next_events.duplicate()
	gate_elapsed=data.gate_elapsed
	quiet_now=data.quiet
	return true
