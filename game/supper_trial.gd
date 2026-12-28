extends RefCounted
# The dropped chopsticks remain in the world throughout the choice. The
# second bowl is held in a separate left hand, leaving the right free.
const Clues:=preload('res://supper_clues.gd')
const KNOB:=Vector3(-2.904,1.042,-2.365)
var room
var g
var state:Dictionary
var rest:Transform3D
var steady:=Vector3.ZERO
var left:Node3D
var forearm:MeshInstance3D
var arm_age:=0.
var hold_age:=0.
var early:=false
var home:=false
var covered:=false
var aim:=''

func begin(scene):
	room=scene
	g=room.g
	state=Clues.begin(g.trace)
	rest=room.mine.global_transform
	early=state.retry_help
	left=room.hand.duplicate()
	room.add_child(left)
	forearm=left.get_child(room.sleeve.get_index())
	left.get_child(room.finger.get_index()).set_blend_shape_value(1,.32)
	left.hide()

func place()->Vector3:return rest.origin+Vector3.UP*.056

func _clear(from:Vector3,to:Vector3)->bool:
	var physics=g.get('physics')
	if physics and not physics.stalk_clear(from,to):return false
	var table:=AABB(room.table.global_position+Vector3(-.575,-.055,-.39),Vector3(1.15,.055,.78))
	return table.intersects_segment(from,to)==null

func focus()->String:
	if g.body.position.z>.04:return ''
	var camera:Transform3D=g.cam.global_transform
	var points:={'mine':place(),'face':room.granny.eyes,'drop':room.DROP,'screen':KNOB}
	for id in points.keys():
		var point:Vector3=points[id]
		# End before the cabinet's own solid proxy. The screen and the small
		# tuning dial are different targets even at the same distance.
		if id=='screen':point=point.lerp(camera.origin,.065)
		if camera.origin.distance_squared_to(point)>3.20 or not _clear(camera.origin,point):points.erase(id)
	var id:=Clues.aimed(camera,points)
	if id=='screen' and not g.trace.get('tv_shadow',false):
		if -camera.basis.z.dot(camera.origin.direction_to(room.SCREEN)) > -camera.basis.z.dot(camera.origin.direction_to(KNOB)):
			return ''
	if state.phase=='blocked' and id!='mine':return ''
	if state.phase=='tv' and id!='drop':return ''
	if id=='screen' and state.phase!='ready':return ''
	if id=='face' and state.phase!='lift':return ''
	return id

func hint()->String:
	match aim:
		'screen':return 'E　拨电视旋钮'
		'mine':
			if state.phase=='blocked':return 'E　把手缩回碗边'
			return 'E　端起自己的饭碗' if state.phase=='ready' else 'E　放回碗'
		'face':return 'E　稳住碗沿'
		'drop':return 'E　捡筷子'
	return ''

func guide():
	match state.phase:
		'blocked':g.hud.say('她按住了我的手。看向自己那碗饭，先把手缩回来。',3.5)
		'lift':g.hud.say('把碗端到她的视线里，对着她的眼睛稳住。',3.4)
		'rim':g.hud.say('碗沿挡住她了。低头捡筷子。' if covered else '她还看得见。对准碗原来的位置，放下重来。',3.3)
		'tv':g.hud.say('趁她看电视，回到桌边捡筷子。',2.3)
		_:g.hud.say('刚才电视一响，她就扭头了。端高自己的碗，也能挡住她的视线。',4.)

func suspend():
	state=Clues.suspend(state)
	room.mine.global_transform=rest
	room.turn_to_tv=0.
	left.hide()
	room.hand.hide()
	hold_age=0.
	arm_age=0.
	covered=false
	aim=''

func _hold(dt:float):
	if state.phase in ['lift','rim']:
		hold_age+=dt
		var camera:Transform3D=g.cam.global_transform
		var at:=camera.origin+steady if state.phase=='rim' else camera*Vector3(-.118,-.128,-.285)
		room.mine.global_position=room.mine.global_position.move_toward(at,dt*2.25)
		left.visible=true
		left.global_position=room.mine.global_position+Vector3(-.088,.034,.073)
		left.global_basis=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)*Basis.from_euler(Vector3(.03,.04,1.63))
		var wrist:=left.to_global(Vector3(0,0,.008))
		var elbow:=camera*Vector3(-.32,-.41,.03)
		forearm.global_position=(wrist+elbow)*.5
		forearm.global_basis=Basis.looking_at(elbow-wrist)*Basis(Vector3.RIGHT,-PI/2)
		forearm.scale.y=wrist.distance_to(elbow)/.504
		covered=Clues.bowl_blocks(room.granny.eyes,camera.origin,room.mine.global_transform)
	else:
		room.mine.global_position=room.mine.global_position.move_toward(rest.origin,dt*2.9)
		left.hide()
		covered=false

func update(dt:float,press:bool=false):
	var near:bool=g.body.position.distance_to(room.T+Vector3(0,-.70,.38))<1.98 and g.body.position.z<.04
	if home and not near:suspend()
	home=near
	if not near and state.phase in ['lift','rim','tv']:suspend()
	_hold(dt)
	aim=focus()
	if not near and aim not in ['screen']:aim=''
	var seen:=true
	if press and aim=='drop':seen=_clear(room.granny.eyes,g.cam.global_position)
	state=Clues.advance(state,dt,aim,press,room.turn_to_tv,covered,seen)
	match state.event:
		'retune':room.audio('tv',room.SCREEN,-3.)
		'raise':
			room.audio('bowl',rest.origin,-8.)
			g.hud.say('她偏了偏头，像在找我的眼睛。',2.3)
		'steady':
			steady=Clues.raised_pose(g.cam.global_transform).origin-g.cam.global_position
			room.audio('cloth',room.mine.global_position,-11.)
		'lower','hands_back':
			room.audio('cloth',rest.origin,-10.)
			arm_age=0.
			room.hand.hide()
		'look_back':g.hud.say('她又看过来了。',1.75)
		'wrist_stop':
			arm_age=0.
			room.audio('sleeve',room.HAND,-5.)
			g.hud.say('筷子还在地上。她按住了我的袖口。',2.9)
		'pickup_tv','pickup_bowl','pickup_occluded':
			g.trace=Clues.commit(state,g.trace)
			room.audio('bowl',rest.origin,-10.)
			room.hand.hide()
			room.start_action()
			return
	if state.phase=='blocked' and near:
		arm_age+=dt
		var wrist:Vector3=room.granny.pinky+Vector3(.042,-.041,.033)
		room.place_arm(wrist,Vector3(.0,.0,2.9),.16,smoothstep(.02,.35,arm_age))
	elif not near:room.hand.hide()
	if early and room.wait>3.5:
		early=false
		guide()
