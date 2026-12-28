extends RefCounted
## Chapter I, before the invitation and during grounded SecretCall.home breaks.
## Sample the SAME kitchen IK at an independent pose time, never call greet/speak.
const WORK := AABB(Vector3(-3.62,.07,1.25),Vector3(1.10,1.73,1.41))
const END := 2.98
const HOME := Vector3(-3.12,.081,2.035)
const KITCHEN := Rect2(-5.05,1.,3.13,4.55)
const RESERVE := 11.0 # action plus margin before automatic doorway patrol
var host
var cast
var state := "cook"
var motion := 0.0
var age := 0.0
var clock := 0.0
var unseen := 0.0
var impacts := 0
var rounds := 0
var reason := ""
var events := []
var targets := {}
var _pane:Node3D
var _frame:Node3D
var _next := 0.0
var _heard_until := -1.
var _first := "window"
var _last := "door"
var _aim := Vector3.INF
var _allowed := false
var _clear := false
var _watched := false
var _stale := 0.0
var _slots := {}
var _muted := false
var _sweep := PhysicsShapeQueryParameters3D.new()
var _proxy:StaticBody3D
var _ready := false

func bind(home) -> void:
	host=home
	cast=home.cast
	_pane=home.house.find_child('B02_Window_Left',true,false)
	_frame=home.house.find_child('B02_KitchenFrame',true,false)
	_proxy=home.physics.get_node_or_null('Grandmother')
	if not is_instance_valid(_pane) or not is_instance_valid(_frame) or not is_instance_valid(_proxy):return
	# Interior face of the glazed opening, then inside the clear doorway. The
	# jamb, unlike the moving leaf, stays fixed. Reject a differently laid-out set.
	if _pane.global_position.distance_to(Vector3(-2.096,1.07,2.46))>.09:return
	if not _frame.global_transform.is_equal_approx(Transform3D.IDENTITY):return
	targets.window=_pane.global_position+Vector3(-.135,.40,-.25)
	targets.door=_frame.to_global(Vector3(-2.19,1.43,3.25))
	var body:=CylinderShape3D.new()
	body.radius=.23
	body.height=1.50
	_sweep.shape=body
	_sweep.collision_mask=1
	_sweep.exclude=[_proxy.get_rid()]
	_sweep.margin=.002
	cast.chop.connect(_impact)
	_ready=true

func owns() -> bool:
	return state not in ['cook','released']

func _impact() -> void:
	if _ready and not owns() and _free():
		impacts+=1

func _log(kind:String,detail:="") -> void:
	if not host.testing or events.size()>=512:return
	events.append({"t":snappedf(clock,.001),"state":state,"what":kind,"detail":detail,
		"motion":snappedf(motion,.001),"beat":cast.beat,"period":cast.period,
		"root":str(cast.actor.global_position),"bowl":str(cast.bowl.global_position),"aim":str(_aim)})

func _enter(next:String) -> void:
	state=next
	age=0.
	_log('state',reason)

func _sight(point:Vector3) -> bool:
	var eye:Vector3=cast.sk.to_global(cast.sk.get_bone_global_pose(cast.joints.head).origin)
	var q:=PhysicsRayQueryParameters3D.create(eye,point,1,[_proxy.get_rid()])
	q.hit_from_inside=true
	return host.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _reachable() -> bool:
	# Pivot on two planted feet. Reserve the swept 23 cm torso, not a path
	# across the stove, past the player, or through the bellows.
	var space:PhysicsDirectSpaceState3D=host.get_world_3d().direct_space_state
	for i in 6:
		var t:=float(i)/5.
		var p:=HOME+Vector3(.027*sin(PI*t)+.013*sin(4.*PI*t),.764,.099*t)
		_sweep.transform=Transform3D(Basis.IDENTITY,p)
		if not space.intersect_shape(_sweep,1).is_empty():return false
		var q:=PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*.82,1,[_proxy.get_rid()])
		var floor_hit:Dictionary=space.intersect_ray(q)
		if floor_hit.is_empty() or absf(floor_hit.position.y-.08)>.015 or floor_hit.normal.y<.95:return false
	return true

func _home() -> bool:
	var s=host.secret
	if not s:return not host.greeted and not cast.requested and not cast.spoken
	# requested/spoken stay latched. Never clear them or re-arm the invitation.
	if s.mode!='home' or s.alert or s.ringing or s.lure_time>0. or s.confidence>.001 or s.sprint:return false
	if s.feet.distance_to(HOME)>.025 or not s.path.is_empty():return false
	if host.greeted:return host.can_call and cast.spoken
	return not cast.requested and not cast.spoken

func _free() -> bool:
	if not host.active or host.mode!='play' or host.chapter_id!=1 or host.changing or host.part:return false
	if host.opening or host.hud.phone or host.locked or host.bow>0. or host.hud.sub_left>0.:return false
	if host.calling or host.dialing or host.answered or host.supper_called or host.shock.busy:return false
	if not host.gate_open and not host.secret:return false
	if cast.speaking or cast.turn>=0. or cast.stalk or cast._settling or not cast.is_processing():return false
	var at:Vector3=host.body.global_position
	if KITCHEN.has_point(Vector2(at.x,at.z)) or host.action!='':return false
	return _home()

# Called in physics, after the real eye sample. No render-frame ray queries.
func observe(dt:float,frame:Dictionary,actor_free:bool) -> void:
	if not _ready or dt<=0. or not is_finite(dt) or host.mode!='play':return
	_stale=0.
	_clock_observation(dt,frame,actor_free)
	if state=='released':
		if _allowed:_enter('cook')
		return
	if owns():
		if (cast.requested and not cast.spoken) or cast.stalk:return
		if host.body.global_position.distance_to(HOME)<1.04:interrupt('close')
		elif not _allowed:interrupt('interaction')
		elif not _reachable():interrupt('blocked')
		elif not _sight(_aim):interrupt('sight_blocked')
		elif _watched and state not in ['return','handoff']:
			# Let a glance meet an actual movement. Don't rewind on the first visible frame.
			if motion<1.20:interrupt('noticed')
			elif state in ['first','second'] and age>.44:interrupt('noticed')
		return
	if not _allowed or _watched or clock<_next or unseen<2.65 or impacts<3:return
	if host.secret and host.secret.next_round-host.secret.elapsed<RESERVE:return
	if host.body.global_position.distance_to(HOME)<1.04:return
	if cast.BEATS[cast.beat]-cast.period<.39 or cast.period<.06:return
	if cast.actor.global_position.distance_to(HOME)>.015 or cast.bowl.global_position.distance_to(cast.BOWL)>.01:return
	if not _reachable() or not is_instance_valid(_pane) or not is_instance_valid(_frame):return
	_clear=_sight(targets.window) and _sight(targets.door)
	if not _clear:return
	_first='door' if clock<_heard_until or rounds%2==1 else 'window'
	_last='window' if _first=='door' else 'door'
	_aim=targets[_first]
	motion=0.
	reason=''
	_muted=false
	_enter('rest')

func _clock_observation(dt:float,frame:Dictionary,actor_free:bool) -> void:
	clock+=dt
	if frame.get('grandma_heard',false):_heard_until=clock+2.4
	_allowed=actor_free and _free() and is_instance_valid(cast.knife) and is_instance_valid(cast.bowl)
	for owner in frame.get('busy',[]):
		if owner=='C104' and host.greeted and host.secret and host.can_call and cast.spoken:continue
		_allowed=false
	if frame.get('activity','') in ['inspect','tv','vhs','kitchen'] or frame.get('window_claimed',false):_allowed=false
	if host.secret and host.secret.mode!='home':impacts=0
	var safe:Dictionary=frame.get('safe',{})
	_watched=not safe.get('grandma',false) or not safe.get('board',false) or frame.get('visible',{}).get('grandma',true)
	unseen=unseen+dt if _allowed and not _watched else 0.

func interrupt(why:String) -> void:
	if not owns() or state=='handoff':return
	if not _muted and why in ['interaction','blocked','close','sight_blocked','stale']:
		_muted=true
		_stop_own()
	if state=='return':return
	reason=why
	_enter('return')

func _sound(id:String,at:Vector3,db:float) -> void:
	if _muted or host.hud.phone or host.calling or host.hud.sub_left>0. or host.changing:return
	var slot:int=host.sound.play_at(id,at,{"group":"fx","db":db,"priority":34})
	if slot>=0:_slots[slot]=host.sound.slots[slot].order
	_log('contact',id if slot>=0 else 'missing:'+id)

func _stop_own() -> void:
	if is_instance_valid(host) and is_instance_valid(host.sound):
		for i in _slots:
			if i<host.sound.slots.size() and host.sound.slots[i].order==_slots[i]:host.sound._drop(host.sound.slots[i])
	_slots.clear()

func _sample(dt:float) -> void:
	cast.time+=dt
	cast._kitchen_pose(dt,0.,-1.,motion,_aim)

func _finish() -> void:
	cast.gaze=0.
	cast.pitch=0.
	cast.eye_lead=Vector2.ZERO
	rounds+=1
	_next=clock+[24.2,37.6,29.8][(rounds-1)%3]
	unseen=0.
	impacts=0
	_aim=Vector3.INF
	_enter('cook')

func _handoff(dt:float) -> bool:
	# Only after the host's actual greet request. Pick up at the current
	# physical contact instead of laying the blade and lifting the bowl twice.
	if state!='handoff':
		reason='requested'
		_enter('handoff')
	_aim=host.cam.global_position
	if motion>2.0 and age<.62:
		_sample(dt)
		return true
	cast.turn=motion
	cast.listen=.38 if motion<.10 else 0.
	if motion>=.46:host.blade_down=true
	if motion>=1.23:host.lifted=true
	impacts=0
	unseen=0.
	_enter('released')
	return false

# Called before the route controller captures the skeleton. It alone finishes
# setting down any carried bowl during its normal 1.22 s listening transition.
func yield_to_route() -> void:
	_stop_own()
	impacts=0
	unseen=0.
	if owns():
		reason='route'
		_enter('released')

# Called from the actor before its own _update. Returning false is the sole
# permission to run its existing clock; no second process or tween writes IK.
func advance(dt:float) -> bool:
	if not owns():return false
	if not is_finite(dt) or dt<=0. or host.mode!='play':return true
	if cast.stalk or cast._settling or host.chapter_id!=1 or host.changing:
		yield_to_route()
		return false
	age+=dt
	_stale+=dt
	if cast.requested and not cast.spoken:return _handoff(dt)
	if _stale>.3:interrupt('stale')
	if host.body.global_position.distance_to(HOME)<1.04:interrupt('close')
	elif not _free():interrupt('interaction')
	var old:=motion
	var step:=minf(dt,.09)
	match state:
		'rest':
			if age>=.32:_enter('gather')
		'gather':
			motion=move_toward(motion,END,step*.85)
			if motion==END:_enter('first')
		'first':
			if age>=[1.08,1.42,1.21][rounds%3]:
				_aim=targets[_last]
				_enter('second')
		'second':
			if age>=1.73:_enter('return')
		'return':motion=move_toward(motion,0.,step*.91)
	_sample(step)
	if old<.46 and motion>=.46:_sound('blade_rest',cast.BOARD,-10.)
	if old<1.23 and motion>=1.23:_sound('bowl',cast.bowl.global_position,-14.)
	if old>1.20 and motion<=1.20:_sound('bowl',cast.bowl.global_position,-12.)
	if state=='return' and motion==0.:_finish()
	return true

func detach() -> void:
	_stop_own()
	if is_instance_valid(cast):
		if owns() and not cast.stalk and not cast._settling and is_instance_valid(cast.knife) and is_instance_valid(cast.bowl) and cast.is_inside_tree():
			cast.gaze=0.
			cast.pitch=0.
			cast.eye_lead=Vector2.ZERO
			cast._kitchen_pose(0.,0.,-1.,0.)
		if cast.chop.is_connected(_impact):cast.chop.disconnect(_impact)
		if cast.routine==self:cast.routine=null
	_ready=false
	state='released'
