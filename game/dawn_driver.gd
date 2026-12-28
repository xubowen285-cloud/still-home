extends 'res://grandma.gd'
# The player keeps his own coat and hands. Only the driver wears the bronze frames.
var passenger:=false
var wrist:=Vector3.ZERO
var cuff:Node3D
var glasses:Node3D
var _contact:=Vector3.ZERO
var _blink:int
var _talk:int
var _lashes:int

# 47 RMS windows, 113011 frames at 48 kHz from vo_v16_01.wav. The four earlier
# subtitle-only beats use hand-keyed syllable times, independent of this recording.
const V16:=[0,0,5,68,92,64,77,100,100,80,92,96,44,59,75,82,61,55,56,73,76,52,65,75,50,77,33,69,69,82,82,80,58,51,74,73,80,89,74,79,76,74,66,60,30,4,0]
const LINES:=[
	[21.12,21.33,21.59,22.12,22.34,22.56,22.82,23.15,23.41,23.65,23.87,24.14,24.47],
	[54.1,54.29,54.55,54.8,55.,55.33,56.15,56.42,56.71,57.03,57.35],
	[135.13,135.4,135.62,135.86,136.13,136.66,136.87,137.16,137.38,137.69,137.95],
	[143.13,143.36,143.61,143.83,144.33,144.55,144.8,145.09,145.31,145.55]
]
const BLINKS:=[2.3,8.5,12.74,17.15,20.74,25.59,29.85,34.77,39.27,46.15,49.8,55.71,59.2,63.71,70.85,74.48,78.71,83.77,90.2,95.89,101.68,106.25,112.7,118.3,125.76,129.46,134.12,136.43,141.06,144.09,150.68,154.38,158.87,163.81,169.44,170.85,174.12,179.36]

func _ready():
	set_process(false)
	actor=load('res://assets/hero.glb' if passenger else 'res://assets/father.glb').instantiate()
	add_child(actor)
	actor.rotation.y=PI
	sk=actor.find_children('*','Skeleton3D',true,false)[0]
	for i in sk.get_bone_count():
		var key=String(sk.get_bone_name(i))
		joints[key]=i
		rest[key]=sk.get_bone_global_rest(i)
	actor.position=Vector3(.363 if passenger else -.363,1.215-_point('head').y,.1)
	if passenger:
		for item in actor.find_children('*','MeshInstance3D',true,false):
			item.visible=item.name in [&'hero_hands',&'Wadded jacket',&'hero_trousers']
	else:
		face=actor.find_child('father_face_neck',true,false)
		lashes=actor.find_child('father_eyelashes01',true,false)
		_talk=face.find_blend_shape_by_name('Speak')
		_blink=face.find_blend_shape_by_name('Blink')
		_lashes=lashes.find_blend_shape_by_name('Blink')
		# Eyewear is skinned in the GLB. Keep an acoustic marker at its bridge.
		glasses=Marker3D.new()
		actor.add_child(glasses)
		glasses.set_meta('offset',Vector3(0,1.592,.157)-_point('head'))
		_shoulders()
	for side in ['.L','.R']:
		var bend:=Basis(Vector3.RIGHT,-1.49)
		_set_rotation('thigh'+side,Basis.IDENTITY,bend)
		_set_rotation('shin'+side,bend,Basis(Vector3.RIGHT,-.44))
	_make_cuff()
	pose(0.,false)

func _shoulders():
	# The chest stays still in the seat. The strap follows the coat around the
	# shoulder instead of spanning the neck or the arm's reach across the console.
	var path:=[Vector3(-.638,1.31,.249),Vector3(-.543,1.11,.159),Vector3(-.511,1.093,.042),Vector3(-.457,1.046,-.018),Vector3(-.386,.973,-.052),Vector3(-.311,.87,-.085),Vector3(-.241,.766,-.083),Vector3(-.172,.626,-.039)]
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:=Vector3.ZERO
	var across:=Vector3(.83,.56,0.)*.022
	for i in path.size():
		var p:Vector3=path[i]
		if i>0:
			for vertex in [last-across,last+across,p+across,last-across,p+across,p-across]:s.add_vertex(vertex)
		last=p
	s.generate_normals()
	var strap:=MeshInstance3D.new()
	strap.name='DriverShoulderBelt'
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color('262624')
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.89
	strap.mesh=s.commit()
	strap.material_override=m
	add_child(strap)

func _make_cuff():
	cuff=Node3D.new()
	add_child(cuff)
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color('888984') if passenger else Color('393021')
	m.roughness=.97
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	# One continuous folded strip, with a soft hem following the uneven sleeve.
	var rows:=[Vector2(-.021,.028),Vector2(-.014,.041),Vector2(-.009,.049),Vector2(0.,.05),Vector2(.006,.048),Vector2(.012,.05),Vector2(.024,.049),Vector2(.038,.041)]
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(1,rows.size()):
		for i in 32:
			for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
				var a:float=(i+corner.x)*TAU/32.
				var section:Vector2=rows[j-1+corner.y]
				var r:=section.y+.002*sin(5.*a+section.x*42.)+.001*cos(a*8.)
				surface.add_vertex(Vector3(r*cos(a),section.x+.004*cos(2.*a),r*1.05*sin(a)))
	surface.generate_normals()
	surface.index()
	var fold:=MeshInstance3D.new()
	fold.mesh=surface.commit()
	fold.material_override=m
	cuff.add_child(fold)

func _driver_expression(t:float,changed:bool):
	var eyes:=0.
	for at in BLINKS:
		if at>t+.11:break
		if at>t-.16:eyes=smoothstep(at-.09,at,t)*(1.-smoothstep(at+.015,at+.16,t))
	var jaw:=0.
	if t>=171. and t<173.355:
		var tick:=(t-171.)*47.*48000./113011.-.5
		var k:=clampi(floori(tick),0,V16.size()-2)
		jaw=lerpf(V16[k],V16[k+1],tick-k)*.01
	elif t>=21. and t<=146.:
		for line in LINES:
			if t<line[0]-.2 or t>line[-1]+.2:continue
			for at in line:
				if changed and at>144.81:break
				jaw=maxf(jaw,(1.-smoothstep(.012,.167,absf(t-at)))*(.64+.13*sin(at*10.)))
	face.set_blend_shape_value(_talk,jaw)
	face.set_blend_shape_value(_blink,eyes)
	lashes.set_blend_shape_value(_lashes,eyes)

# Returned in cabin space and updated in the same frame as the IK.
func grip()->Vector3:
	return _contact

func pose(t:float,changed:bool):
	var action:=smoothstep(140.75,141.7,t)*(1.-smoothstep(149.5,153.,t))
	var offer_bun:=smoothstep(141.7,143.7,t)
	var accept:=smoothstep(142.71,143.7,t)*(1.-smoothstep(147.8,150.4,t))
	var draw_back:=smoothstep(144.1,144.92,t)
	var roll:=smoothstep(144.24,145.,t)*(1.-smoothstep(147.1,148.4,t))
	var second:=smoothstep(146.7,147.8,t)*(1.-smoothstep(149.,151.5,t)) if changed else 0.
	var notice:=smoothstep(145.,145.32,t)*(1.-smoothstep(149.,150.8,t)) if changed else 0.
	if not passenger:
		_driver_expression(t,changed)
		var pause:=1.-notice*.93
		var glance_at:=.036*sin(t*.74)*pause+.53*action+.19*notice+.38*smoothstep(170.81,171.58,t)*(1.-smoothstep(173.,174.3,t))
		var tilt:=.22*action-.115*notice+.012*sin(1.77*t)*pause+.062*smoothstep(163.9,164.7,t)*(1.-smoothstep(166.,167.5,t))
		var rot:=Basis(Vector3.UP,-glance_at)*Basis(Vector3.RIGHT,tilt)
		_set_rotation('head',Basis.IDENTITY,rot)
		glasses.basis=rot
		glasses.position=_point('head')+rot*glasses.get_meta('offset')
	for side in [-1,1]:
		var suffix:='.R' if side==-1 else '.L'
		# Keep the rim under the knuckles in wheel space, including steering oscillation.
		var steer:=.048*sin(t*.8)+.012*sin(t*4.)
		var wheel:=Basis(Vector3.RIGHT,-.35)*Basis(Vector3.BACK,steer-side*.35)
		var target:=Vector3(-.363,.915,-.4)+wheel*Vector3(-side*.195,-.023,.083)
		var cup:=0.
		var reach:=0.
		if passenger:
			target=Vector3(.36-side*.121,.712,-.237)
			if side==1:
				cup=accept
				var retreat:=Vector3(.295,.846,-.267) if changed else Vector3(.405,.902,-.212)
				target=target.lerp(Vector3(.262,.884,-.177).lerp(retreat,draw_back),accept)
			else:
				reach=roll
				var fold:=smoothstep(145.,145.29,t)+smoothstep(145.57,145.87,t) if changed else smoothstep(145.,145.54,t)
				var stroke:=smoothstep(146.,146.47,t)*(1.-smoothstep(146.52,146.93,t)) if changed else 0.
				var dest:=Vector3(.206-.012*fold,.96-.012*stroke,-.098-.025*stroke) if changed else Vector3(.533,.966,-.152)
				target=target.lerp(dest,roll)
				target.y+=.159*sin(PI*roll)
		elif side==-1:
			cup=action
			var give:=Vector3(-.195,.673,-.2).lerp(Vector3(.045,.918,-.229),offer_bun)
			give.y+=.08*sin(PI*offer_bun)
			give=give.lerp(Vector3(.069,.893,-.132) if changed else Vector3(-.109,.845,-.239),draw_back)
			target=target.lerp(give,action)
		else:
			target=target.lerp(Vector3(-.191,.964,-.139),second)
			target.z+=.127*sin(PI*second)
		var aim:Vector3=actor.transform.affine_inverse()*target
		var parent:=_solve('arm','forearm','hand',suffix,_point('arm'+suffix),aim,Vector3(side*.38,-1.,-.13),Basis.IDENTITY)
		var hand:=Basis(Vector3.RIGHT,-1.51)
		if not passenger:
			hand=actor.basis.transposed()*wheel*actor.basis*Basis(Vector3.RIGHT,-PI*.5)
		if not passenger and side==1 and second>0.:
			var direction:=Vector3(.957,0.,-.29).normalized()
			hand=hand.slerp(Basis(Vector3.DOWN,direction,Vector3.DOWN.cross(direction)),second)
		if cup>0.:
			var x:Vector3=Vector3.DOWN*side
			var y:=Vector3(-side*.8,0.,-.6)
			hand=hand.slerp(Basis(x,y,x.cross(y)),cup)
		if reach>0.:
			var y:=Vector3(-.98,0.,-.199).normalized()
			hand=hand.slerp(Basis(Vector3.DOWN,y,Vector3.DOWN.cross(y)),reach)
		_set_rotation('hand'+suffix,parent,hand)
		if (side==1)==passenger:
			var actual:Vector3=sk.get_bone_global_pose(joints['hand'+suffix]).origin
			wrist=actor.transform*actual
			_contact=actor.transform*(actual+hand*Vector3(-side*.008,-.095,.013))
			var elbow:Vector3=actor.transform*sk.get_bone_global_pose(joints['forearm'+suffix]).origin
			var along:=(elbow-wrist).normalized()
			var visible_roll:=changed!=passenger and t>145. and t<152.
			cuff.visible=visible_roll
			if visible_roll:
				var first:=smoothstep(145.,145.3,t)*(1.-smoothstep(150.,152.,t))
				var next:=smoothstep(145.57,145.87,t)*(1.-smoothstep(150.,152.,t)) if changed else 0.
				cuff.position=wrist+along*(.004+.008*first+.008*next)
				cuff.basis=Basis(Quaternion(Vector3.UP,along))
				cuff.get_child(0).scale.y=.66*first+.39*next
		for digit in range(2,6):
			var old:=hand
			for j in range(1,4):
				var relax:=smoothstep(144.22,144.85,t) if not passenger else 0.
				var bend:=lerpf(.24 if passenger else .66,.084+.22*relax,cup)+.14*reach
				if not passenger and side==1:bend=lerpf(bend,.16,second)
				var curve:=old*Basis(Vector3.BACK,-side*bend)
				_set_rotation('finger%d-%d%s'%[digit,j,suffix],old,curve)
				old=curve
