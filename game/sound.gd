extends "res://mix/chapter_one.gd"
# Director temporarily adjusts the active loop players after the spatial mix pass.
var yard:AudioStreamPlayer3D:
	get:return loop_player('wind')
var fire:AudioStreamPlayer3D:
	get:return loop_player('fire')

func _ready():
	folder='res://mix/generated/'
	super._ready()

func loop_player(id:String) -> AudioStreamPlayer3D:
	for s in slots:
		if s.spec.get('id','')==id and s.spec.get('loop',false):return s.player
	return null

func play(key:String, db:=0.0, where:=Vector3.ZERO, pitch:=1.0) -> AudioStreamPlayer3D:
	if key=='gate' and seen.has('c1.gate'):return null
	return super.play(key,db,where,pitch)

func move_voice(keys:Array,at:Vector3) -> void:
	for s in slots:
		if s.spec.get("id","") in keys:
			s.spec.x=at.x
			s.spec.y=at.y
			s.spec.z=at.z
			if not paused:_pose(s,1.)

# Measured end of hinge travel for these six takes, before the reverberant tail.
const STOPS:=[1.17120,1.07245,1.16609,1.37465,1.26773,1.09471]
func play_at(key:String,position:Vector3,opt:Dictionary={}) -> int:
	# Never inject a new procedural transient over a line or into a phone pause.
	if key in ["dog","insect","wood_tick"] and opt.get("group","")=="amb" and not opt.has("offset"):
		if quiet_now or duck>.01:return -1
	if key in ["wind","bird"] and not opt.has("group"):
		opt=opt.duplicate()
		opt.group="amb"
		if key=="wind":opt.loop=true
	if key=='gate' and not opt.has('index') and bank.get('gate',[]).size()==STOPS.size():
		opt=opt.duplicate()
		opt.index=rng.randi_range(0,STOPS.size()-1)
		opt.pitch=STOPS[opt.index]/1.39
	elif key=='insect':
		if quiet_now:return -1
		for s in slots:
			if s.spec.get('id','')=='insect' and s.player.playing:return -1
	var channel:=super.play_at(key,position,opt)
	if channel>=0 and opt.get('event','')=='director.HD10':
		next_events.wood_tick=maxf(next_events.wood_tick,elapsed+55)
	return channel
