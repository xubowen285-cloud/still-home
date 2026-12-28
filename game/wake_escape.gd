extends RefCounted
## WE023 — between confirmed C303 and the existing C304. One seated actor.
## Invoked from the room's physics tick, after the host's motion and foot contacts.
const MECHANIC := "WE023"
const EVENT := "WAK023" # reserved for the single reply, not a production count
const SEAT := Vector3(-1.38, .18, -1.28)
const OPEN := [1.82, 2.22, 1.57, 2.06]
const LISTEN := [2.27, 1.85, 2.66, 2.14]
const WARNING := .74
const LIMIT := .69
var room
var g
var phase := "idle"
var age := 0.0
var clock := 0.0
var cycle := 0
var risk := 0.0
var crouch := false
var retries := 0
var seen := false
var sound_lead := Vector3.INF
var lead := Vector3.INF
var heard_for := 0.0
var gaze := .0
var lift := .0
var attention := 0.0
var still := .0
var previous := Vector3.ZERO
var checkpoint := {}
var _owned := {}
var _steps := []
var _foot := Vector3.INF
var _quiet := false
var _answer := ""
var _gap := .0
var _second := .0
var _callout := ""
var _line_until := 0.0
var _phase_hit := false
var _was_clear := false
var _first_exposure := false
var _guide_until := 0.0
var log_rows := []

func begin(part) -> void:
	room=part
	g=room.g
	checkpoint={"feet":g.body.global_position,"stride":g.step_dist,"walk":g.walk,"meal":room.eating}
	previous=checkpoint.feet
	lift=checkpoint.meal
	g.hud.hint=""
	g.hud.say("右手背，月牙形的旧烫伤。刚才在灶房里，我见过。",3.1)
	_state("scar")

func _record(kind:String, data:Dictionary={}) -> void:
	if not g.testing or log_rows.size()>=4096: return
	var row={"t":snappedf(clock,.001),"try":retries,"phase":phase,"kind":kind,
		"feet":str(g.body.global_position.snapped(Vector3.ONE*.001)),"risk":snappedf(risk,.001)}
	row.merge(data)
	log_rows.append(row)

func _state(next:String) -> void:
	phase=next
	age=0.
	_phase_hit=false
	_record("phase")

func _play(id:String, at:Vector3, db:float, pitch:=1.) -> void:
	# The mixer owns routing, gain, occlusion and bus lifetimes. Only stop our own ticket.
	var n:int=g.sound.play_at(id,at,{"db":db,"pitch":pitch,"group":"fx","priority":47})
	if n>=0: _owned[n]=g.sound.slots[n].order
	_record("sound",{"clip":id,"at":str(at),"slot":n})

func _silence() -> void:
	for n in _owned:
		if n<g.sound.slots.size() and g.sound.slots[n].order==_owned[n]:
			g.sound._drop(g.sound.slots[n])
	_owned.clear()

func _clear(a:Vector3,b:Vector3) -> bool:
	if a.distance_squared_to(b)<.0001: return true
	# Exclude the seated figure's own proxy and the player, never the dining table.
	var omit:Array[RID]=[g.body.get_rid(),room.blockers[1].get_rid()]
	var q:=PhysicsRayQueryParameters3D.create(a,b,1,omit)
	q.hit_from_inside=true
	return g.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _visible(eye:Vector3,head:Vector3) -> bool:
	var delta:=head-eye
	var flat:=Vector3(delta.x,0,delta.z)
	if flat.length()>6.2 or flat.normalized().dot(Vector3(sin(gaze),0,cos(gaze)))<.42: return false
	return _clear(eye,head) or _clear(eye,head-Vector3.UP*(.14 if crouch else .34))

func _watching() -> bool:
	var mouth:Vector3=room.granny.eyes
	var ray:Vector3=mouth-g.cam.global_position
	return -g.cam.global_basis.z.dot(ray.normalized())>.91 and g.cam.is_position_in_frustum(mouth) and _clear(g.cam.global_position,mouth)

func footstep() -> void:
	# Called instead of the normal step, at the host's actual .61 m contact.
	if phase in ["caught","recover","done"]: return
	_foot=g.body.global_position+Vector3.UP*.07
	_quiet=crouch
	var surface:="step_cement"
	if absf(_foot.x)<.82 and absf(_foot.z-.116)<.13: surface="step_wood"
	elif _foot.z>8.12: surface="step_path"
	elif _foot.x>2.1 and _foot.z>4.22 and _foot.z<7.69: surface="step_soil"
	_play(surface,_foot,-21. if crouch else -8.5,.88 if crouch else 1.)

func _hear(eye:Vector3) -> void:
	if not _foot.is_finite():return
	var origin:=_foot
	_foot=Vector3.INF
	var muffled:=not _clear(eye,origin)
	var reach:float=(1.25 if _quiet else 4.55)*(.37 if muffled else 1.)
	var heard:bool=eye.distance_to(origin)<=reach
	var alert:bool=heard and phase in ["warn","watch"]
	_record("step",{"at":str(origin),"blocked":muffled,"heard":heard,"alert":alert,"soft":_quiet})
	if alert:
		sound_lead=origin
		lead=origin
		heard_for=1.7
	if phase=="eat" and _answer=="" and heard and not _quiet:
		_steps.append(clock)
		if _steps.size()>2:_steps.pop_front()

func _line(text:String,seconds:float) -> void:
	_callout=text
	_line_until=clock+seconds

func guide() -> void:
	if phase not in ["caught","recover"]:_guide_until=clock+4.0

func handle(e:InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo:
		if phase=="caught" and e.keycode==KEY_R:retry()
		elif e.keycode==KEY_C and phase not in ["caught","recover"]:
			crouch=not crouch
			_record("crouch",{"on":crouch})
	# Keep free mouse look. The room owns the H key; all action bindings are inert here.
	return not e is InputEventMouseMotion

func _pose(dt:float,target:float,alert:float,rise:=0.) -> void:
	var actor=room.granny
	lift=move_toward(lift,target,dt*3.65)
	attention=move_toward(attention,alert,dt*2.15)
	var yaw:=.0
	if alert>.0:
		var v:Vector3=lead-actor.eyes if lead.is_finite() else Vector3(.95,0,.88)
		yaw=clampf(atan2(v.x,v.z),-.78,.78)
	gaze=move_toward(gaze,yaw,dt*1.49)
	actor.wake_yaw=gaze
	actor.wake_look=attention
	actor.release_sticks=smoothstep(.0,.16,rise)
	room.eating=lift
	actor.pose(dt,lift,0.,0.,0.,rise,0.,0.)

func _tap(reply:bool) -> void:
	var sticks:Node3D=room.granny.sticks
	var tip:=sticks.to_global(Vector3(0,.119,0))
	_play("chopsticks",tip,-6. if reply else -3.,1.32 if reply else 1.)
	_record("reply_contact" if reply else "meal_contact",{"tip":str(tip),"lift":lift})

func _reply(dt:float) -> bool:
	# The missed second contact is itself a response. No camera turn, duplicate actor or voice.
	if _answer=="" and _steps.size()==2 and still>=.16 and age<1.05:
		_gap=clampf(_steps[1]-_steps[0],.6,.86)
		_answer="first"
		_record(EVENT,{"interval":_gap})
	if _answer not in ["first","second"]:return false
	if _watching():
		_answer="held"
		_record("withheld")
		_line("她的筷子悬在半空。",1.4)
		return false
	var strike:bool=_answer=="first" or clock>=_second
	_pose(dt,0. if strike or _second-clock<.14 else .22,1.)
	if strike and lift<.005:
		_tap(true)
		if _answer=="first":
			_second=clock+_gap
			_answer="second"
		else:
			_answer="answered"
			_line("……那是我刚才的脚步。",1.8)
	return true

func _caught() -> void:
	_state("caught")
	g.locked=true
	g.body.velocity=Vector3.ZERO
	g.test_motion=Vector2.ZERO
	g.hud.sub_left=0.
	g.hud.hint=""
	_silence()
	_play("cloth",room.granny.eyes-Vector3.UP*.27,-3.)

func retry() -> void:
	if phase!="caught" or age<1.05:return
	# The curtain is opaque before movement. Preserve the player's chosen view and the story.
	_silence()
	retries+=1
	if g.get('stride'):g.stride.reset()
	g.body.global_position=checkpoint.feet
	g.body.velocity=Vector3.ZERO
	g.step_dist=checkpoint.stride
	g.walk=checkpoint.walk
	g.roll=0.
	previous=checkpoint.feet
	g.test_motion=Vector2.ZERO
	crouch=false
	g.head.position.y=1.61
	_foot=Vector3.INF
	seen=false
	_was_clear=false
	_first_exposure=false
	_steps.clear()
	_answer=""
	lead=Vector3.INF
	sound_lead=Vector3.INF
	heard_for=0.
	risk=0.
	still=0.
	cycle=0
	_line_until=0.
	_guide_until=0.
	gaze=0.
	attention=0.
	lift=checkpoint.meal
	_pose(0.,lift,0.)
	_state("recover")

func _at_seat(feet:Vector3) -> bool:
	return absf(feet.x-SEAT.x)<.54 and absf(feet.z-SEAT.z)<.29

func tick(dt:float) -> void:
	if g.mode!="play" or g.changing or dt<=0. or phase=="done":return
	age+=dt
	clock+=dt
	if phase=="caught":
		_pose(dt,0.,1.,.225*smoothstep(.02,.77,age))
		return
	if phase=="recover":
		if age>=.68:
			g.locked=false
			_state("scar")
			guide()
		return
	var feet:Vector3=g.body.global_position
	var speed:=Vector2(feet.x-previous.x,feet.z-previous.z).length()/dt
	previous=feet
	still=still+dt if speed<.08 else 0.
	var eye:Vector3=room.granny.eyes
	heard_for=maxf(0.,heard_for-dt)
	_hear(eye)
	if phase=="scar":
		# A head start is not an alternate way to skip the crossing.
		_pose(dt,.18,.6)
		if age>=3.15 or feet.distance_to(checkpoint.feet)>.30:
			_state("warn")
			g.hud.hint=""
			guide()
	elif phase=="eat":
		var span:float=OPEN[cycle%OPEN.size()]
		var t:=age/span
		_pose(dt,smoothstep(.16,.56,t)*(1.-smoothstep(.62,1.,t)),0.)
		if not _phase_hit and lift<=.01:
			_phase_hit=true
			_tap(false)
		if age>=span:
			_state("warn")
	elif phase=="warn":
		_pose(dt,.29,1.)
		if not _phase_hit:
			_phase_hit=true
			_play("sleeve",room.granny.right,-5.)
		if age>=WARNING:_state("watch")
	elif phase=="watch":
		if not _reply(dt):_pose(dt,.29,1.)
		eye=room.granny.eyes
		var head:Vector3=g.cam.global_position
		seen=_visible(eye,head)
		if seen!=_was_clear:
			_record("sight",{"clear":seen,"eyes":str(eye),"head":str(head)})
			_was_clear=seen
		if seen and speed>.08:
			lead=head
			risk+=dt*(1.23 if heard_for>.0 else 1.)
			if not _first_exposure:
				_first_exposure=true
				_record("exposed")
			if risk>=LIMIT:
				_caught()
				return
		else:risk=maxf(0.,risk-dt*(1.6 if not seen else .85))
		if age>=LISTEN[cycle%LISTEN.size()] and _answer not in ["first","second"] and risk<.02:
			cycle+=1
			lead=Vector3.INF
			heard_for=0.
			seen=false
			_first_exposure=false
			_steps.clear()
			_state("eat")
	if _at_seat(feet) and still>=.35 and risk<.02 and phase=="eat" and not crouch:
		_state("done")
		cleanup()
		room.wait=0.
		room.escape=null

func cleanup() -> void:
	_silence()
	room.granny.wake_yaw=INF
	room.granny.wake_look=0.
	g.hud.hint=""
	g.locked=false

func paint(h,c:Vector2) -> void:
	if phase in ["caught","recover"]:
		var fade:float=smoothstep(.55,.99,age) if phase=="caught" else 1.-smoothstep(.04,.66,age)
		h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.009,.006,.006,fade))
		if phase=="caught":
			h.text("她看见我从棺材那边回来了。",c,38,Color(h.PAPER,fade),h.serif,true)
			h.text("R　从认出烫伤后重试",c+Vector2(0,72),25,Color(h.MUTED,fade),h.ui,true)
		return
	var line:="趁筷子碰碗，回到饭桌靠门那边。"
	if phase=="warn":line="她要抬头了。"
	elif phase=="watch":line="她在看。" if seen else "她在听。"
	elif phase=="scar":line="筷子停了。"
	if risk>.04:line="停下！"
	elif _at_seat(g.body.global_position):line="C　起身，再停稳。" if crouch else "就在这儿，等她低头。"
	h.text(line,Vector2(c.x,c.y+158),27,h.PAPER,h.ui,true)
	if clock<_guide_until:
		h.text("她低头吃饭时走，抬眼就停。C 蹲低借桌沿遮身，回到座位再站起。",Vector2(c.x,146),24,h.MUTED,h.ui,true)
	elif clock<_line_until:h.text(_callout,Vector2(c.x,146),26,h.MUTED,h.serif,true)
