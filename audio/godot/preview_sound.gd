extends "chapter_one.gd"
## Used only by the isolated first-chapter copy. Record real playheads in route tests.
var observed:={}
var events:=[]
var tracing:=false
var yard:AudioStreamPlayer3D:
	get: return loop_player("wind")
var fire:AudioStreamPlayer3D:
	get: return loop_player("fire")

func loop_player(id:String) -> AudioStreamPlayer3D:
	for s in slots:
		if s.spec.get("id","")==id and s.spec.get("loop",false): return s.player
	return null

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	tracing="--walk-test" in args
	audition_takes="--audition-takes" in args
	# Match the exact cue requested by the current host after hanging up.
	allow_final_knock=false
	super._ready()

func play_at(key:String, pos:Vector3, opt:Dictionary={}) -> int:
	var i:=super.play_at(key,pos,opt)
	if tracing:
		events.append({"id":key,"slot":i,"s":snappedf(elapsed,.001),"event":opt.get("event","")})
	return i

func _process(dt:float) -> void:
	super._process(dt)
	if not tracing: return
	for s in slots:
		if s.spec.is_empty(): continue
		var id:String=s.spec.id
		var time:float=s.player.get_playback_position()
		observed[id]=maxf(observed.get(id,0),time)

func verify_route() -> bool:
	var ids:=["gate","step_path","step_cement","chop","wind","fire","buzz","dial","connect","hangup"]
	if audition_takes:
		ids.append_array(["vo_grandma","vo_v17","vo_father","vo_v27","vo_v18"])
	else:
		ids.append_array(["_host_grandma","_host_father","_host_father2"])
	var missing:=[]
	var spoken:=[]
	var rejected:=[]
	var contacts:=0
	for id in ids:
		if observed.get(id,0.0)<=0: missing.append(id)
	for e in events:
		if e.slot<0: rejected.append(e.id)
		elif e.id in aliases.values() or e.id in ["vo_v17","vo_v27"]: spoken.append(e.id)
		elif e.id=="chop" and e.event=="": contacts+=1
	var expected:=[aliases.grandma,aliases.father,aliases.father2]
	if audition_takes: expected=[aliases.grandma,"vo_v17",aliases.father,"vo_v27",aliases.father2]
	var ok:=missing.is_empty() and spoken==expected and rejected.is_empty() and contacts>0
	print("AUDIO_RESULT ",JSON.stringify({"ok":ok,"audition":audition_takes,
		"spoken":spoken,"missing_playheads":missing,"max_playhead_s":observed,
		"rejected":rejected,"knife_contacts":contacts,"requested":events.size()}))
	return ok
