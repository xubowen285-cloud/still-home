# Chapter one only. The story and navigation own decisions and movement.
# Here the actor is skinned in place against floor targets in world space.
extends RefCounted

var kitchen: Transform3D
var fixed_props: Array[Node3D] = []
var elapsed := 0.0
var setting_down := false
var routine_time := -1.0
var routine_aim := Vector3.INF
var blade_lift := 0.0
var blade_lay := 1.0
var preparation := 0.0
var enter_time := 0.0
var pose_start: Transform3D
var rotations: Array[Quaternion] = []
var yaw := 0.0
var look := 0.0
var tilt := 0.0
var chase := 0.0
var reach := 0.0
var listen := 0.0
var search := 0.0
var effort := 0.0
var stride := 0.0
var last := Vector3.INF
var planted: Array[Vector3] = []
var soles: Array[float] = []
var swing := -1
var phase := 0.0
var duration := 0.0
var origin := Vector3.ZERO
var landing := Vector3.ZERO
var bearing := 0.0
var previous := 0
var mode_age := 0.0
var prior_mode := ''

func _capture(c):
	pose_start = c.actor.global_transform
	rotations.clear()
	for i in c.sk.get_bone_count():rotations.append(c.sk.get_bone_pose_rotation(i))

func _blend(c, fraction:float):
	if fraction >= 1.0:return
	c.actor.global_transform = pose_start.interpolate_with(c.actor.global_transform,fraction)
	for i in rotations.size():
		c.sk.set_bone_pose_rotation(i,rotations[i].slerp(c.sk.get_bone_pose_rotation(i),fraction))

func begin(c):
	kitchen = c.global_transform
	# The bowl and loose chopped scallions are siblings of the rig. Keep their
	# parent for chapter teardown, but separate them from the moving root.
	for node in c.get_children():
		if node==c.actor or not node is Node3D or node.top_level:continue
		if node!=c.bowl and not node is MeshInstance3D:continue
		fixed_props.append(node)
		node.top_level=true
	setting_down = c.turn >= 1.21 and c.bowl.global_position.distance_to(c.BOWL)>.015
	if c.routine and c.routine.owns():
		if c.routine.motion>1.20:
			routine_time=c.routine.motion
			routine_aim=c.routine._aim
			setting_down=true
		c.routine.yield_to_route()
	yaw = c.actor.global_rotation.y
	look = c.gaze
	tilt = c.pitch
	_capture(c)
	if c.knife and not setting_down and c.turn<0.:
		var edge:Vector3=c.knife.global_transform*Vector3(0,.071,.014)
		blade_lift=clampf((edge.y-c.BOARD.y-.0023)/.087,0.,1.)
		blade_lay=clampf(acos(clampf(c.knife.global_basis.z.dot(Basis(Vector3.UP,1.77).z),-1.,1.))/1.55,0.,1.)
		if blade_lay<.99:
			setting_down=true
			preparation=.26+.145*blade_lift

func _lower_bowl(c,feet:Vector3,dt:float,moving:bool):
	# Run only the pose of the original hand-off backwards. Never replay
	# chop, speech or story signals. Leave the bowl before taking a step.
	var near:bool = feet.distance_to(c.BASE)<.19 and not moving
	var t := smoothstep(.04,1.22,elapsed) if near else 1.0
	var saved:float = c.turn
	c.global_transform = kitchen
	if routine_time>=0.:
		c._kitchen_pose(dt,0.,1.,lerpf(routine_time,1.20,t),routine_aim)
	elif preparation>0.:
		# If interrupted mid-cut, lower the edge before rolling the knife
		# flat onto the board. Do not emit another cooking beat.
		t = smoothstep(preparation-.26,preparation,elapsed) if near else 1.
		var lift:=blade_lift*(1.-smoothstep(0.,maxf(.001,preparation-.26),elapsed)) if near else 0.
		c._kitchen_pose(dt,lift,lerpf(blade_lay,1.,t))
	else:
		c.turn = lerpf(2.87,1.12,t)
		c._kitchen_pose(dt,0.0,1.0)
	c.turn = saved
	var place:Transform3D = c.actor.global_transform
	c.global_position = feet
	c.actor.global_transform = place
	if t < 1.0:return
	setting_down = false
	yaw = c.START_YAW
	look = 0.0
	tilt = .49
	enter_time = elapsed
	_capture(c)

func perform(c, feet:Vector3, forward:Vector3, speed:float, mode:String, dt:float):
	elapsed += dt
	c.time += dt
	mode_age = mode_age+dt if prior_mode==mode else 0.0
	prior_mode = mode
	if setting_down:
		_lower_bowl(c,feet,dt,speed>=.12)
		if setting_down:return
	c.bowl.global_position = c.BOWL
	c.offer = 0.0
	c.global_position = feet
	var fade := smoothstep(enter_time,enter_time+.42,elapsed)
	var aim := atan2(forward.x,forward.z) if Vector2(forward.x,forward.z).length_squared()>.001 else yaw
	var velocity := Vector3.ZERO
	if last.is_finite() and dt>.00001:
		velocity = (feet-last).slide(Vector3.UP)/dt
	last = feet
	var moving := minf(2.2,velocity.length())
	var pace := minf(maxf(0.0,speed),moving+.12) if moving>.018 else 0.0
	if mode=='return':aim=lerp_angle(aim,c.START_YAW,1.0-smoothstep(.08,.43,feet.distance_to(c.BASE)))
	var ease := 1.-exp(-dt*6.4)
	chase = lerpf(chase,1. if mode=='chase' else 0.,ease)
	reach = lerpf(reach,1. if mode=='caught' else 0.,ease)
	search = lerpf(search,1. if mode in ['search','inspect'] else 0.,ease)
	listen = lerpf(listen,1. if mode=='listen' else 0.,ease)
	effort = lerpf(effort,smoothstep(.01,1.86,pace),ease)
	var turn_rate := (2.9+chase*1.8+reach)*dt
	yaw = rotate_toward(yaw,aim,turn_rate)
	var basis := Basis(Vector3.UP,yaw)
	var scan := (.39*sin(mode_age*1.79)+.14*sin(mode_age*3.31))*search+.22*listen*sin(2.74*mode_age)
	var wish := clampf(angle_difference(yaw,aim)+scan,-.83,.83)
	look = move_toward(look,wish,dt*(1.64+1.21*chase))
	var breath := sin(1.87*c.time+sin(.51*c.time)*.28)
	tilt = move_toward(tilt,.057+.105*search+.04*listen-.12*chase-.09*reach+.009*breath,dt*1.18)
	c.eye_lead = Vector2(clampf(wish-look,-.18,.18),-.04*chase+.02*search)
	c.gaze=look;c.pitch=tilt
	_legs(c,feet,basis,velocity,pace,dt)
	var twist := .21*look-.096*stride
	var bend := .172+.012*breath+.091*search+.151*chase+.11*reach
	var spine := Basis(Vector3.UP,twist*.47)*Basis(Vector3.RIGHT,bend*.51)
	var chest := Basis(Vector3.UP,twist)*Basis(Vector3.RIGHT,bend)*Basis(Vector3.BACK,.023*stride+.009*breath)
	var neck := Basis(Vector3.UP,lerpf(twist,look,.43))*Basis(Vector3.RIGHT,lerpf(bend,tilt,.52))
	var head := Basis(Vector3.UP,look)*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,.081*listen+.013*breath)
	c._set_rotation('spine',Basis.IDENTITY,spine)
	c._set_rotation('chest',spine,chest)
	c._set_rotation('neck',chest,neck)
	c._set_rotation('head',neck,head)
	var back:Vector3=c._point('spine')+spine*(c._point('chest')-c._point('spine'))
	for s in [-1,1]:
		var key:='.R' if s<0 else '.L'
		var a:Vector3=back+chest*(c._point('arm'+key)-c._point('chest'))
		var counter:float = -s*stride
		var hand:=Vector3(s*(.233+.024*effort),.808+.069*chase+.021*absf(counter),.116+counter*(.136+.069*chase))
		hand+=Vector3(0,.016*breath+.028*search,.068*search+.023*listen+.055*chase)
		hand=hand.lerp(Vector3(s*.163,1.15-.043*s,.553),reach)
		var elbow:Basis=c._solve('arm','forearm','hand',key,a,hand,Vector3(.49*s,-.77,-.74),chest)
		var wrist:=Basis(Vector3.UP,-s*.11)*Basis(Vector3.RIGHT,-.29-counter*.19-.86*reach)*Basis(Vector3.BACK,s*.065)
		c._set_rotation('hand'+key,elbow,wrist)
		c._fingers(key,s,.24+.054*breath+.10*chase-.16*reach)
	c._expression(dt,1.)
	c.face.set_blend_shape_value(2,0.)
	_blend(c,fade)

func _legs(c,feet:Vector3,basis:Basis,velocity:Vector3,pace:float,dt:float):
	var rest:Array[Vector3]=[c._point('foot.R'),c._point('foot.L')]
	var home:Array[Vector3]=[feet+basis*rest[0],feet+basis*rest[1]]
	if planted.is_empty() or planted[0].distance_to(feet)>.95:
		planted=home.duplicate();soles=[yaw,yaw];swing=-1
	var lead:=velocity.limit_length(2.2)
	var travel:=clampf(.36-.073*pace,.199,.37)
	if swing<0:
		var choice:=1-previous
		var worst:=0.0
		for i in 2:
			var drift:=planted[i].distance_to(home[i])+.118*absf(angle_difference(soles[i],yaw))
			if drift>worst:worst=drift;choice=i
		if pace>.025 or worst>.065:
			swing=choice if pace<.025 else 1-previous
			origin=planted[swing];bearing=soles[swing];phase=0.
			duration=travel*(.53 if pace>.025 and worst<.096 else 1.)
			if dt>.00001:duration=maxf(dt,roundf(duration/dt)*dt)
			landing=home[swing]+lead*(duration+.46*travel)
	var lift:=0.
	if swing>=0:
		phase=minf(1.,phase+dt/duration)
		if phase>.99999:phase=1.
		var step:=smoothstep(0.,1.,phase)
		# Predict only the remaining swing plus half a stance. The planted
		# foot remains fixed in world space until the next change of support.
		var target:=home[swing]+lead*((1.-phase)*duration+.46*travel)
		landing=landing.move_toward(target,dt*(1.9-.9*step))
		planted[swing]=origin.lerp(landing,step)
		soles[swing]=lerp_angle(bearing,yaw,step)
		lift=sin(PI*phase)*(.033+.026*effort)
		if phase>=1.:
			previous=swing;swing=-1;lift=0.
	var delta:float=(planted[1]-planted[0]).dot(basis.z)
	stride=lerpf(stride,clampf(delta/.4,-1.,1.),1.-exp(-dt*17.))
	var sway:float=(1. if swing==0 else -1.)*.018*sin(PI*phase) if swing>=0 else 0.
	var drop:=.012+.04*effort+.013*absf(stride)-lift*.17
	# At a stop or corner the lead foot can be further out than a steady
	# stride. Bend the supporting knee before the IK solver hits full reach.
	for i in 2:
		var suffix:='.R' if i==0 else '.L'
		var thigh:Vector3=c._point('thigh'+suffix)
		var shin:Vector3=c._point('shin'+suffix)
		var span:=thigh.distance_to(shin)+shin.distance_to(rest[i])-.0045
		var horizontal:=(feet+basis.x*sway+basis*thigh-planted[i]).slide(Vector3.UP).length_squared()
		var vertical:=thigh.y-rest[i].y-(lift if i==swing else 0.)
		drop=maxf(drop,minf(.115,vertical-sqrt(maxf(.0,span*span-horizontal))))
	c.actor.global_transform=Transform3D(basis,feet+basis.x*sway-Vector3.UP*drop)
	for i in 2:
		var suffix:='.R' if i==0 else '.L'
		var point:=planted[i]
		point.y=home[i].y+(lift if i==swing else 0.)
		var target:Vector3=c.actor.to_local(point)
		var calf:Basis=c._solve('thigh','shin','foot',suffix,c._point('thigh'+suffix),target,Vector3.BACK,Basis.IDENTITY)
		var sole:=Basis(Vector3.UP,angle_difference(yaw,soles[i]))
		if i==swing:sole*=Basis(Vector3.RIGHT,.13*sin(TAU*phase))
		c._set_rotation('foot'+suffix,calf,sole)

func finish(c):
	# A quiet departure by the player can release us immediately after the
	# greeting. In that case allow automatic processing to finish placing it.
	if setting_down:return
	_capture(c)
	elapsed=0.
	c.global_transform=kitchen
	for n in fixed_props:
		if is_instance_valid(n):n.top_level=false
	c.bowl.position=c.BOWL
	c.turn=-1.;c.listen=0.;c.offer=0.;c.gaze=0.;c.pitch=0.;c.eye_lead=Vector2.ZERO
	c.beat=2;c.period=0.
	# A hard chapter reset may relocate the character while off camera.
	if pose_start.origin.distance_to(c.BASE)>.38:elapsed=.83

func resume_meal(c,dt:float)->bool:
	elapsed+=dt
	if setting_down:
		_lower_bowl(c,c.global_position,dt,false)
		if setting_down:return false
		finish(c)
	# Her fingers arrive at the handle before she rights the cleaver.
	c._kitchen_pose(dt,0.,1.-smoothstep(.57,.83,elapsed))
	_blend(c,smoothstep(0.,.57,elapsed))
	return elapsed>=.83
