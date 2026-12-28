extends Node3D
## Only the isolated scene loads this façade in place of the chapter's sound.gd.
const Director = preload("res://home_audio.gd")
const BOARD := Vector3(-3.068,0.942,1.55)
const CONTACTS = [[1.92,"foot.R"],[2.24,"foot.L"],[2.64,"foot.R"],[2.96,"foot.L"]]
var mix := Director.new()
var camera: Camera3D
var performer
var gate: Node3D
var trace := []
var misses := []
var sounds := {}
var yard
var fire
var last_turn := -1.0
var dog_cd := 38.0
var live := false
var clock := 0.0
var was_quiet := false
var step_side := 1.0
var last_room := ""
var log_events := not "--interactive" in OS.get_cmdline_user_args()

func _ready():
	connect_scene.call_deferred()

func connect_scene():
	if live: return
	camera=get_viewport().get_camera_3d()
	if not camera: return
	add_child(mix)
	if not mix.setup(camera,ProjectSettings.globalize_path("res://generated/")):
		push_error("Invalid chapter bank")
		return
	mix.enter("c1")
	for key in mix.bank:
		var looped:bool=key in ["yard","wind","fire","insect","leaves"]
		sounds[key]=mix.load_clip(key,0,looped)
		if not mix.warm([key],looped): misses.append(key)
	mix.portal("gate",0)
	live=true
	bind_actor()
	var bed: String="wind" if mix.bank.has("wind") else "yard"
	yard=emit_at(bed,Vector3(0,3.2,6.0),{"loop":true,"group":"amb","db":-9,"priority":60})
	fire=emit_at("fire",mix.anchor("fire"),{"loop":true,"group":"amb","db":-9,"priority":60})
	if bed=="wind" and mix.bank.has("insect"):
		emit_at("insect",Vector3(2.8,.19,5.8),{"loop":true,"group":"amb","db":-17,"priority":60})
	if mix.bank.has("leaves"):
		emit_at("leaves",mix.anchor("tree"),{"loop":true,"group":"amb","db":-13,"priority":60})

func bind_actor():
	for node in get_parent().find_children("*","Node3D",true,false):
		if node.has_signal("chop") and node.has_signal("speak"):
			performer=node
			mix.actors["grandma"]=performer.actor
			break
	gate=get_parent().find_child("C03_Gate1",true,false)

func record(key:String,extra:Dictionary):
	if log_events:
		trace.append({"key":key,"s":snappedf(clock,.0001),"frame":Engine.get_process_frames(),"room":mix.locate(camera.global_position),"detail":extra})

func emit_at(key:String,p:Vector3,opts:Dictionary):
	var n:=mix.play_at(key,p,opts)
	if n<0:
		misses.append([key,clock])
		return null
	var s:Dictionary=mix.slots[n]
	record(key,{"variant":s.spec.index+1,"at":str(s.player.global_position),"slot":n,"turn":performer.turn if is_instance_valid(performer) else -1.0})
	return s.player

func play(key:String,db:=0.0,where:=Vector3.ZERO,pitch:=1.0):
	if not live: connect_scene()
	if not live:
		misses.append([key,"camera not ready"])
		return null
	var opts:={"db":db,"pitch":pitch,"local":where==Vector3.ZERO}
	if key=="grandma":
		if not is_instance_valid(performer): bind_actor()
		opts={"group":"voice","actor":"grandma","event":"c1.greet","db":-2.0}
		where=Vector3(0,1.36,.148)
	elif key in ["father","father2"]:
		opts={"group":"voice","local":true,"event":"c1."+key,"db":-3.0}
	elif key=="gate":
		where=Vector3(0,1.17,8.112)
		opts={"db":-4.5}
		if mix.house.has("gate_stops"):
			var index:=mix.rng.randi_range(0,mix.house.gate_stops.size()-1)
			opts.index=index
			opts.pitch=mix.house.gate_stops[index]/1.39
	elif key in ["dial","connect","hangup","buzz"]:
		opts.local=true
	return emit_at(key,where,opts)

func length(key:String) -> float:
	if not live: connect_scene()
	return sounds[key].get_length() if key in sounds else 2.5

func step(_inside):
	if not live: return
	var p:=camera.global_position
	var k:="step_path" if p.z>8.12 else "step_cement"
	if p.x>2.125 and p.x<4.995 and p.z>4.263 and p.z<7.663: k="step_soil"
	step_side*=-1
	var foot:=p+camera.global_basis.x*.095*step_side-Vector3.UP*1.48
	emit_at(k,foot,{"db":-7})

func chop():
	if not live: return
	emit_at("chop",BOARD,{"db":-4})

func space(_pos:Vector3,quiet:bool,dt:float):
	if not live or mix.paused: return
	clock+=dt
	if not is_instance_valid(performer): bind_actor()
	if is_instance_valid(gate): mix.portal("gate",absf(gate.rotation.y)/(PI*.5))
	var region:=mix.locate(camera.global_position)
	if region!=last_room:
		record("region",{"gate":mix.doors.gate,"route":mix.route(camera.global_position,BOARD)})
		last_room=region
	if is_instance_valid(performer):
		var t:float=performer.turn
		if last_turn<0 and t>=0: record("turning",{})
		if last_turn<.52 and t>=.52: emit_at("cloth",performer.actor.global_position+Vector3.UP,{"db":-15})
		if last_turn<1.2 and t>=1.2 and mix.bank.has("bowl"): emit_at("bowl",performer.bowl.global_position,{"db":-10})
		for c in CONTACTS:
			if last_turn<c[0] and t>=c[0]:
				var sk:Skeleton3D=performer.sk
				var pt:=sk.to_global(sk.get_bone_global_pose(sk.find_bone(c[1])).origin)
				emit_at("cotton_step",pt,{"db":-12 if c[0]<2.63 else -19})
		last_turn=t
	mix.phase=3 if quiet else (2 if last_turn>=0 and last_turn<2.63 else 0)
	if quiet and not was_quiet:
		dog_cd=mix.rng.randf_range(35,110)
	was_quiet=quiet
	if not quiet and mix.duck<.1 and region in ["yard","road"]:
		dog_cd-=dt
		if dog_cd<0 and mix.bank.has("dog"):
			emit_at("dog",Vector3(-5,.6,10.3),{"group":"amb","db":-10})
			dog_cd=mix.rng.randf_range(35,110)
