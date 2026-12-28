extends Node
## Independent, scene-local sound director. No edits to the host Master bus.
const CAP := 20
const GROUPS := ["master","amb","fx","voice","music"]
const STATES := ["正常","轻微异常","紧张","压迫","爆发","余悸"]
const AMBIENCE_DB := [0.0,-1.0,-3.0,-6.0,-11.0,-4.0]
const RECOVERY := 16.0
var camera: Camera3D
var room := ""
var house := {}
var bank := {}
var doors := {}
var buses := {}
var owned := []
var levels := {}
var slots := []
var ticket := 0
var clips := {}
var actors := {}
var rng := RandomNumberGenerator.new()
var previous := {}
var seen := {}
var chapter := ""
var phase := 0
var elapsed := 0.0
var last := -100.0
var paused := false
var bed_test := false
var found := false
var dwell := 0.0
var prefix := ""
var base := ""
var verb := AudioEffectReverb.new()
var duck := 0.0
var focus_id := ""
var line_ids := {"chop":"chop","grandma":"vo_grandma","father":"vo_father"}
var grandma:Node

func sync_grandma(controller:Node, ids:Dictionary={}) -> void:
	if is_instance_valid(grandma):
		grandma.disconnect("chop",_chop)
		grandma.disconnect("speak",_speak)
	grandma=controller
	actors["grandma"]=controller.get("actor")
	line_ids.merge(ids,true)
	grandma.connect("chop",_chop)
	grandma.connect("speak",_speak)

func _chop() -> void:
	play_at(line_ids.chop,Vector3(-3.068,.942,1.55),{"db":-4})

func _speak() -> void:
	play_at(line_ids.grandma,Vector3(0,1.46,0),
		{"group":"voice","actor":"grandma","event":"c1.greet","db":-2})

func phone() -> int:
	return play_at(line_ids.father,Vector3.ZERO,
		{"group":"voice","local":true,"event":"c1.father","db":-4})

func make_bus(key:String, send:String) -> int:
	var i := AudioServer.bus_count
	AudioServer.add_bus()
	var label := prefix+key
	AudioServer.set_bus_name(i,label)
	AudioServer.set_bus_send(i,send)
	owned.append(label)
	buses[key]=label
	return i

func setup(ear: Camera3D, folder:String="res://generated/") -> bool:
	if not owned.is_empty() or not is_instance_valid(ear):
		return false
	base=folder.trim_suffix("/")+"/"
	var data = JSON.parse_string(FileAccess.get_file_as_string(base+"manifest.json"))
	if not data is Dictionary or not data.has("clips") or not data.has("house"):
		return false
	house=data.house
	bank=data.clips
	camera=ear
	process_mode=Node.PROCESS_MODE_PAUSABLE
	for k in house.portals:
		doors[k]=float(house.portals[k].open)
	prefix="Home_%s_" % get_instance_id()
	var root := make_bus("master","Master")
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db=-2.0
	AudioServer.add_bus_effect(root, limit)
	var space := make_bus("space",buses.master)
	verb.dry=1.0
	verb.wet=0.0
	AudioServer.add_bus_effect(space,verb)
	for bus in ["amb","fx","voice","music"]:
		make_bus(bus,buses.master if bus in ["voice","music"] else buses.space)
	for key in GROUPS:
		level(key,levels.get(key,0.72 if key=="master" else 1.0))
	for i in CAP:
		var key := str(i)
		var n := make_bus(key,buses.fx)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz=18000
		lp.resonance=0.5
		AudioServer.add_bus_effect(n,lp)
		var player := AudioStreamPlayer3D.new()
		player.bus=buses[key]
		player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		player.attenuation_filter_db=0
		add_child(player)
		slots.append({"player":player,"lp":lp,"bus":buses[key],"spec":{}})
	return true

func _exit_tree() -> void:
	stop_all()
	# All names are private. Resolve indices again in case the host changed its layout.
	owned.reverse()
	for label in owned:
		var n := AudioServer.get_bus_index(label)
		if n>0: AudioServer.remove_bus(n)
	owned.clear()
	clips.clear()
	slots.clear()

func level(key:String, value:float) -> bool:
	if not key in GROUPS: return false
	levels[key]=clampf(value,0,1)
	if not buses.has(key): return true # Saved sliders may arrive before deferred setup.
	var n := AudioServer.get_bus_index(buses[key])
	AudioServer.set_bus_mute(n, levels[key]<=0)
	_gain(key)
	return true

func _gain(key:String) -> void:
	# One envelope per group, also covering the streamed vehicle and VHS players.
	var reduction:=float({"amb":7., "fx":3.5, "music":7.}.get(key,0.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(buses[key]),
		linear_to_db(maxf(.0001,levels[key]))-duck*reduction)

func _duck(value:float) -> void:
	if is_equal_approx(duck,value):return
	duck=value
	for key in ["amb","fx","music"]:
		if buses.has(key):_gain(key)

func portal(id:String, amount:float) -> void:
	if id in doors: doors[id]=clampf(amount,0,1)

func point(a:Array) -> Vector3:
	return Vector3(a[0],a[2],-a[1])

func anchor(id:String) -> Vector3:
	return point(house.anchors[id])

func locate(p:Vector3) -> String:
	# The fourth chapter stages the bedroom away from the yard at X=24.
	if bed_test or (p.x>20. and p.x<28.): return "bed"
	for id in ["hall","kitchen","road"]:
		var b:Array=house.areas[id].bounds
		if b[0]<=p.x and p.x<=b[2] and b[1]<=-p.z and -p.z<=b[3]: return id
	return "road" if p.z>8.12 else "yard"

# Each non-yard zone opens onto the yard. Minimize attenuation + path length.
func route(ear:Vector3, src:Vector3) -> Dictionary:
	var a:=locate(ear)
	var b:=locate(src)
	if a=="bed" and b!="bed":
		# Outside sources reach the staged bedroom through its closed doorway.
		return {"ids":["bedDoor"],"meters":ear.distance_to(Vector3(24,1.3,1.92)),
			"pos":Vector3(24,1.3,1.92),"hz":1300.,"db":-19.}
	var head:=ear
	var distance:=0.0
	var loss:=0.0
	var ratio:=1.0
	var ids:=[]
	var apparent:=src
	if a!=b:
		for zone in [a,b]:
			if zone=="yard": continue
			var best:=INF
			var name_of_port:=""
			var chosen:=src
			var db:=0.0
			var hf:=1.0
			for port in house.portals:
				var spec:Dictionary=house.portals[port]
				if spec.room!=zone: continue
				var win:bool=spec.get("window",false)
				var v:=point(spec.p)
				var end:=ear if zone==a else src
				var near:=clampf(Vector2(v.x-end.x,v.z-end.z).length()/.85,0,1)
				var gap:=float(doors[port])
				var penalty:=lerpf(16 if win else 13,near*(3.8 if win else 1.5),gap)
				var score:=penalty+linear_to_db(1+head.distance_to(v)+v.distance_to(src))*.6
				if score<best:
					best=score
					db=penalty
					# Either side can be close to an open window. Closing it still
					# restores the same low-pass irrespective of listener side.
					var edge:=minf(Vector2(v.x-head.x,v.z-head.z).length(),Vector2(v.x-src.x,v.z-src.z).length())
					var rolloff:=minf(edge/.85,1.)*.22 if win else near*.17
					hf=lerpf(.065 if win else .09,1.-rolloff,gap)
					name_of_port=port
					chosen=v
			if ids.is_empty():
				apparent=src.lerp(chosen,.7*minf(1,ear.distance_to(chosen)/1.5))
			ids.append(name_of_port)
			distance+=head.distance_to(chosen)
			head=chosen
			loss+=db
			ratio*=hf
	distance+=head.distance_to(src)
	return {"ids":ids,"meters":distance,"pos":apparent,
		"db":-loss-linear_to_db(1+.34*maxf(0,distance-.65)),
		"hz":clampf(19500.0/(1+.035*distance)*ratio,450,18400)}

func load_clip(key:String,index:int,looped:bool=false) -> AudioStreamWAV:
	if not bank.has(key) or index<0 or index>=bank[key].size(): return null
	var path:String=base+bank[key][index]
	var tag:=path+str(looped)
	if not clips.has(tag):
		var wav:AudioStreamWAV
		if FileAccess.file_exists(path):
			wav=AudioStreamWAV.load_from_file(path)
		elif ResourceLoader.exists(path):
			wav=load(path) as AudioStreamWAV
			if wav: wav=wav.duplicate()
		if not wav: return null
		wav.loop_mode=AudioStreamWAV.LOOP_DISABLED
		if looped:
			wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin=0
			wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
		clips[tag]=wav
	return clips[tag]

func warm(keys:Array, looped:bool=false) -> bool:
	for key in keys:
		if not bank.has(key): return false
		for i in bank[key].size():
			if not load_clip(key,i,looped): return false
	return true

# Title / loading screen only. One long clip can exceed the slice by itself.
func prime(keys:Array, slice_us:int=3500) -> bool:
	var start:=Time.get_ticks_usec()
	for key in keys:
		if not bank.has(key): continue
		for i in bank[key].size():
			if not load_clip(key,i): return false
			if Time.get_ticks_usec()-start>=slice_us:
				await get_tree().process_frame
				if not is_inside_tree(): return false
				start=Time.get_ticks_usec()
	return true

func _drop(s:Dictionary) -> void:
	s.player.stop()
	s.player.stream=null
	s.spec={}

func stop_all() -> void:
	for s in slots: _drop(s)
	_duck(0.)

func enter(id:String) -> void:
	if chapter==id: return
	stop_all()
	chapter=id
	dwell=0
	found=false
	phase=0
	focus_id=""
	for s in slots:
		s.lp.cutoff_hz=18000

func set_paused(on:bool) -> void:
	paused=on
	for s in slots:
		if s.spec.is_empty(): continue
		if s.spec.has("resume"):
			if not on:
				s.player.play(s.spec.resume)
				s.spec.erase("resume")
		else:
			s.player.stream_paused=on

func _pose(s:Dictionary, weight:float) -> void:
	var d:Dictionary=s.spec
	var p:AudioStreamPlayer3D=s.player
	var target:=Vector3(d.x,d.y,d.z)
	if d.actor!="":
		var actor:Node3D=actors.get(d.actor)
		if not is_instance_valid(actor):
			_drop(s)
			return
		target=actor.to_global(target)
	var ear:=camera.global_position
	var mix:=route(ear,target)
	if d.local:
		mix.pos=ear-camera.global_basis.z*.1
		mix.db=0
		mix.hz=18400
	p.global_position=mix.pos if d.local else p.global_position.lerp(mix.pos,weight)
	if d.local and d.group=="voice" and not d.id.begins_with("vo_v"):
		mix.hz=4200
	var gain:float=d.db+mix.db
	if d.group=="amb": gain+=AMBIENCE_DB[phase]
	p.volume_db=lerpf(p.volume_db,gain,weight)
	s.lp.cutoff_hz=lerpf(s.lp.cutoff_hz,mix.hz,weight)

func available(opt:Dictionary) -> bool:
	var event:String=opt.get("event","")
	if paused or not is_instance_valid(camera): return false
	if opt.has("chapter") and opt.chapter!=chapter: return false
	if event!="" and seen.has(event): return false
	if opt.get("scare",false):
		if elapsed-last<RECOVERY: return false
		for s in slots:
			if s.spec.get("scare",false) and s.player.playing: return false
	return true

func play_at(key:String,position:Vector3,opt:Dictionary={}) -> int:
	if not available(opt) or not bank.has(key): return -1
	var group:String=opt.get("group","voice" if key.begins_with("vo_v") else "fx")
	if not group in ["amb","fx","voice","music"]: return -1
	var actor:String=opt.get("actor","")
	if actor!="" and not is_instance_valid(actors.get(actor)): return -1
	var priority:int=int(opt.get("priority",100 if group=="voice" else 70 if opt.get("scare",false) else 30))
	var slot:=-1
	var lowest:=priority
	var oldest:=ticket+1
	for i in slots.size():
		var item:Dictionary=slots[i]
		if item.spec.is_empty() or (not item.spec.has("resume") and not item.player.playing):
			slot=i
			break
		if item.spec.scare or item.spec.loop or item.spec.group=="voice":continue
		# Under load retire the oldest ordinary transient first. Equal-priority
		# footsteps must not silence a fresh contact for the life of the pool.
		if item.spec.priority<lowest or (item.spec.priority==lowest and item.order<oldest):
			slot=i
			lowest=item.spec.priority
			oldest=item.order
	if slot<0: return -1
	var size:int=bank[key].size()
	var index:=int(opt.get("index",-1))
	var randomize_variant:=index<0
	if randomize_variant:
		index=rng.randi_range(0,size-1)
		if size>1 and previous.get(key,-1)==index:
			index=(index+rng.randi_range(1,size-1))%size
	var looped:bool=opt.get("loop",false)
	var stream:=load_clip(key,index,looped)
	if not stream: return -1
	var pitch:=float(opt.get("pitch",1))
	if group=="fx" and randomize_variant and not opt.has("pitch"):
		pitch=rng.randf_range(.975,1.025)
	var s:Dictionary=slots[slot]
	_drop(s)
	ticket+=1
	s.order=ticket
	s.spec={"id":key,"x":position.x,"y":position.y,"z":position.z,
		"group":group,"actor":actor,"priority":priority,"index":index,
		"pitch":pitch,"loop":looped,"local":opt.get("local",false),
		"scare":opt.get("scare",false),"event":opt.get("event",""),
		"db":clampf(opt.get("db",-8),-80,0)}
	var p:AudioStreamPlayer3D=s.player
	p.stream=stream
	p.pitch_scale=pitch
	AudioServer.set_bus_send(AudioServer.get_bus_index(s.bus),buses[group])
	_pose(s,1)
	if opt.get("deferred_play",false):
		s.spec.resume=float(opt.get("offset",0))
	else:
		if group=="voice":_duck(maxf(duck,.52))
		p.play(float(opt.get("offset",0)))
	if s.spec.event!="": seen[s.spec.event]=true
	if s.spec.scare: last=elapsed
	previous[key]=index
	return slot

# Called only when the story authorizes this event. Losing sight resets dwell.
func consider(dt:float, candidates:Array) -> int:
	if paused or found: return -1
	var selected:Dictionary={}
	var high:=-1
	for c in candidates:
		if not available(c) or not bank.has(c.id) or not c.get("scare",false): continue
		if c.get("room",room)!=room: continue
		var v:Vector3=c.pos-camera.global_position
		if v.length()>float(c.get("radius",2.25)): continue
		if -camera.global_basis.z.dot(v.normalized())<float(c.get("gaze",.05)): continue
		if int(c.priority)>high:
			selected=c
			high=int(c.priority)
	if selected.is_empty() or focus_id!=selected.event:
		dwell=0
		focus_id=selected.get("event","")
	if selected.is_empty(): return -1
	dwell+=dt
	if dwell<float(selected.get("hold",.82)): return -1
	var slot:=play_at(selected.id,selected.pos,selected)
	if slot>=0: found=true
	return slot

func change_phase(next:int) -> void:
	phase=clampi(next,0,STATES.size()-1)

func release_event_focus() -> void:
	# Explicit authorization for a different story beat. The one-shot ledger survives.
	found=false
	dwell=0
	focus_id=""

func _process(dt:float) -> void:
	if paused or slots.is_empty() or not is_instance_valid(camera): return
	elapsed+=dt
	room=locate(camera.global_position)
	var area:Dictionary=house.areas[room]
	var weight:=1-exp(-dt*11)
	verb.wet=lerpf(verb.wet,area.wet,weight)
	verb.room_size=lerpf(verb.room_size,clampf(area.rt60,0,1),weight)
	var voice:=false
	for s in slots:
		if s.spec.is_empty(): continue
		if not s.player.playing:
			_drop(s)
			continue
		voice=voice or s.spec.group=="voice"
		_pose(s,weight)
	_duck(move_toward(duck,1 if voice else 0,dt*(11 if voice else 3)))

func snapshot() -> Dictionary:
	var voices:=[]
	for s in slots:
		if s.spec.is_empty() or (not paused and not s.player.playing): continue
		var record:Dictionary=s.spec.duplicate()
		record.offset=s.spec.get("resume",s.player.get_playback_position())
		record.erase("resume")
		voices.append(record)
	return {"v":1,"chapter":chapter,"elapsed":elapsed,"last":last,"phase":phase,
		"seen":seen.duplicate(),"doors":doors.duplicate(),"levels":levels.duplicate(),
		"found":found,"dwell":dwell,"focus":focus_id,"paused":paused,
		"bed_test":bed_test,"previous":previous.duplicate(),"rng":str(rng.state),
		"voices":voices}

func restore(data:Dictionary) -> bool:
	if data.get("v",0)!=1: return false
	for d in data.voices:
		if d.actor!="" and not is_instance_valid(actors.get(d.actor)): return false
		if not load_clip(d.id,int(d.index),d.loop): return false
	stop_all()
	paused=false
	seen={}
	chapter=data.chapter
	elapsed=data.elapsed
	last=-100
	phase=int(data.phase)
	found=data.found
	bed_test=data.bed_test
	dwell=data.dwell
	focus_id=data.focus
	doors=data.doors.duplicate()
	for k in data.levels: level(k,data.levels[k])
	for d in data.voices:
		var opt:Dictionary=d.duplicate()
		opt.deferred_play=data.paused
		if play_at(d.id,Vector3(d.x,d.y,d.z),opt)<0: return false
	last=data.last
	seen=data.seen.duplicate()
	previous=data.previous.duplicate()
	rng.state=int(data.rng)
	set_paused(data.paused)
	return true
