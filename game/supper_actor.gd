extends "res://grandma.gd"
# The same performer is posed independently at the supper table and in the coffin.
var still := false
var wake_yaw:=INF
var wake_look:=0.
var glance_roll:=0.
var trial_dip:=0.
var door_glance:=0.
var sticks:Node3D
var mark:Node3D
var seat := Vector3(-1.38,-.14,-2.73)
var right := Vector3.ZERO
var left := Vector3.ZERO
var eyes := Vector3.ZERO
var distance_walked := 0.0
var food_point:=Vector3.ZERO
var take_food:=0.
var release_sticks:=0.
var sticks_rest:=Vector3.ZERO
var pinky:=Vector3.ZERO
const GRIP:=Vector3(.032,-.081,.033)
const STICK_REACH:=.166

static func scar(cast):
	var bone := BoneAttachment3D.new()
	bone.bone_name = 'hand.R'
	cast.sk.add_child(bone)
	var node:=Node3D.new()
	bone.add_child(node)
	node.basis = cast.rest['hand.R'].basis.inverse()
	var center:=Node3D.new()
	node.add_child(center)
	center.position=Vector3(-.017,-.045,.009)
	# Work in skin rest coordinates so the faded mark stretches with the hand.
	var hand:MeshInstance3D=cast.actor.find_child('grandma_hands*',true,false)
	var arrays=hand.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors:=PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color.WHITE)
	for i in points.size():
		var p:Vector3=points[i]-cast._point('hand.R')-center.position
		if p.x>.008 or absf(p.y)>.023:continue
		var z:=p.z-.0045*cos(p.y*137.)
		var d:=Vector2(p.y/.019,z/.0065).length()
		var w:=1.-smoothstep(.38,1.14,d)
		colors[i]=Color.WHITE.lerp(Color(.82,.29,.19),w)
	arrays[Mesh.ARRAY_COLOR]=colors
	var skin:StandardMaterial3D=hand.get_active_material(0).duplicate()
	skin.vertex_color_use_as_albedo=true
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.surface_set_material(0,skin)
	hand.mesh=surface
	hand.set_surface_override_material(0,skin)
	return center

func prepare(dead:bool):
	set_process(false)
	still=dead
	for child in get_children():
		if child!=actor and (child!=bowl or dead):child.hide()
	mark=scar(self)
	if dead:
		actor.transform=Transform3D(Basis(Vector3.FORWARD,Vector3.LEFT,Vector3.UP),Vector3(3.135,.749,-3.76))
		for mask in ['grandma_face*','grandma_hands*']:
			var mesh=actor.find_child(mask,true,false)
			var mat=mesh.get_active_material(0)
			mat.albedo_color=Color('c9d6df')
		for i in sk.get_bone_count():sk.reset_bone_pose(i)
		_set_rotation('head',Basis.IDENTITY,Basis(Vector3.UP,-.12))
		face.set_blend_shape_value(0,1.0)
		lashes.set_blend_shape_value(0,1.0)
		for s in [-1,1]:
			var su:='.R' if s<0 else '.L'
			var wrist:=Vector3(.145*s,.908 if s<0 else .875,.202)
			var fore:=_solve('arm','forearm','hand',su,_point('arm'+su),wrist,Vector3(s,-.42,-1),Basis.IDENTITY)
			var palm:=Basis(Vector3.UP,-s*1.55)*Basis(Vector3.BACK,s*.97)
			_set_rotation('hand'+su,fore,palm)
			_fingers(su,s,.16)
		return
	preload('res://wardrobe.gd').fit(actor)
	sticks=Node3D.new()
	add_child(sticks)
	for s in [-1,1]:
		var stick:=CylinderMesh.new()
		stick.bottom_radius=.004
		stick.top_radius=.0023
		stick.height=.24
		var rod:=_piece(sticks,stick,Vector3(.010*s,0,0),Color('905125'))
		rod.rotation.z=.015*s
	turn=8.0

func pose(dt:float, eating:float, turn_tv:float, touch:float, tap:float, leave:float, talk:float, key:float):
	time+=dt
	var up:=smoothstep(0.0,.31,leave)
	var away:=smoothstep(.26,1,leave)
	var lean:=.13+.14*touch+.07*key+.02*sin(time*1.88)+.32*sin(PI*up)-.06*up
	var walk_cycle:=away*PI*7.0
	var lift_feet:=sin(PI*away)
	actor.position=seat+Vector3(-.54*away,.32*up+.021*absf(sin(walk_cycle))*lift_feet,-1.153*away)
	actor.rotation.y=-2.51*smoothstep(.19,.62,leave)-.58*smoothstep(.75,1,leave)
	var spine:=Basis(Vector3.RIGHT,lean*.45)
	var chest:=Basis(Vector3.UP,-.30*turn_tv)*Basis(Vector3.RIGHT,lean)
	_set_rotation('spine',Basis.IDENTITY,spine)
	_set_rotation('chest',spine,chest)
	var look:=Vector3(0,0,1)
	var view:=get_viewport().get_camera_3d()
	if view:look=actor.to_local(view.global_position)-Vector3(0,1.39,.19)
	var yaw:=lerpf(clampf(atan2(look.x,look.z),-.78,.78),-1.12,turn_tv)*(1.0-up)
	var tilt:=lerpf(.23,-.23,talk)+.22*touch+.13*eating+.44*up-.18*turn_tv+.025*sin(time*2.3)
	yaw=lerpf(yaw,.62,door_glance)
	tilt+=trial_dip
	if is_finite(wake_yaw):
		yaw=wake_yaw
		tilt=lerpf(tilt,-.17,wake_look)
	var neck:=Basis(Vector3.UP,yaw*.45)*Basis(Vector3.RIGHT,(lean+tilt)*.5)
	var head:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,.03+.02*sin(time)+glance_roll)
	_set_rotation('neck',chest,neck)
	_set_rotation('head',neck,head)
	var back:=_point('spine')+spine*(_point('chest')-_point('spine'))
	eyes=actor.to_global(back+chest*(_point('neck')-_point('chest'))+neck*(_point('head')-_point('neck'))+head*Vector3(0,.041,.076))
	# Solve the wrist from the paired chopsticks' pinch point. Leave the
	# bowl accessible to the player's serving hand until the bite begins.
	var mouth:=eyes+head*Vector3(0,-.055,.020)
	var bite:=food_point+Vector3(-.111,-.065,.021)*(1.-take_food)
	var tip:=bite.lerp(mouth,eating)+Vector3.UP*(.043*sin(PI*eating)+.048*sin(PI*take_food))
	var dir:=Vector3(.69,lerpf(-.38,-.87,take_food),.47).lerp(Vector3(.94,.19,-.68),eating).normalized()
	tip=tip.lerp(sticks_rest+Vector3.BACK*.119,release_sticks)
	dir=dir.lerp(Vector3.BACK,release_sticks).normalized()
	var grip:=tip-dir*STICK_REACH
	for s in [-1,1]:
		var suffix:='.R' if s<0 else '.L'
		var a:=back+chest*(_point('arm'+suffix)-_point('chest'))
		var wrist:=Vector3(.224*s,1.074,.348)
		var palm:=Basis(Vector3.UP,-s*.30)*Basis(Vector3.BACK,s*(1.44-.84*eating)*(1.0-up))*Basis(Vector3.RIGHT,lerpf(-1.55,-.12,up))
		if s<0:
			var holding:=Basis(Vector3.UP,.32+.94*eating)*Basis(Vector3.BACK,.55-1.79*eating)*Basis(Vector3.RIGHT,-1.51)
			palm=holding.slerp(palm,maxf(release_sticks,maxf(up,maxf(touch,key))))
			wrist=actor.to_local(grip)-palm*GRIP
			wrist=wrist.lerp(Vector3(-.31,1.07,.265),release_sticks)
			wrist=wrist.lerp(Vector3(-.035,1.166,.494),touch)
			wrist=wrist.lerp(Vector3(-.024,1.152,.443),key)
		else:
			wrist=wrist.lerp(Vector3(.136,1.181-.045*tap,.532),touch)
		wrist=wrist.lerp(Vector3(s*.21,.858,.126+s*.119*sin(walk_cycle)*lift_feet),up)
		wrist=wrist.lerp(Vector3(s*.119,1.022,.443),smoothstep(.78,.98,leave))
		var fore:=_solve('arm','forearm','hand',suffix,a,wrist,Vector3(s*.67,-1,-.41),chest)
		_set_rotation('hand'+suffix,fore,palm)
		_fingers(suffix,s,lerpf(.73,.16,maxf(release_sticks,maxf(touch,maxf(key,up)))) if s<0 else .21)
		var hand_pos:=actor.to_global(sk.get_bone_global_pose(joints['hand'+suffix]).origin+palm*Vector3(s*.001,-.081,.013))
		if s<0:
			right=hand_pos
			pinky=actor.to_global(sk.get_bone_global_pose(joints['finger5-3.R']).origin)
			grip=actor.to_global(sk.get_bone_global_pose(joints['hand.R']).origin+palm*GRIP)
		else:left=hand_pos
		var foot:=Vector3(.111*s,.41,.385).lerp(_point('foot'+suffix),up)
		foot+=Vector3(0,.066*maxf(0,s*cos(walk_cycle)),s*.165*sin(walk_cycle))*lift_feet
		var shin:=_solve('thigh','shin','foot',suffix,_point('thigh'+suffix),foot,Vector3(0,.39,1),Basis.IDENTITY)
		_set_rotation('foot'+suffix,shin,Basis.IDENTITY)
	var axis:=(tip-grip).normalized().lerp(dir,release_sticks).normalized()
	var spread:=axis.cross(Vector3.FORWARD.lerp(Vector3.DOWN,release_sticks)).normalized()
	sticks.global_basis=Basis(spread,axis,spread.cross(axis))
	sticks.global_position=tip-axis*.119
	_expression(dt,1)
	face.set_blend_shape_value(1,.15*eating+talk*(.38+.21*sin(time*22)+.13*sin(time*13)))
	face.set_blend_shape_value(2,.21+.54*touch)
