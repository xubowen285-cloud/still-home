# The childhood image exists only in the 1988 tape. Every channel is sampled
# from its local playhead. No tween, timer or shared material survives a seek.
extends Node3D
const UPPER = .214
const FORE = .173
const SI = 18
const ROWS = 31
const START = Vector3(.358,.615,.17)
var head:MeshInstance3D
var shirt:MeshInstance3D
var hand:MeshInstance3D
var arm:MeshInstance3D
var dark:MeshInstance3D
var shoulder:Vector3
var elbow:Vector3
var support_point:Vector3
var support_local:Vector3
var seam:=PackedInt32Array()
var colors:=PackedColorArray()
var last_time:=-1.0

func _wear(host, mesh:ArrayMesh, materials:Array) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	add_child(n)
	n.mesh=mesh
	for i in materials.size():n.set_surface_override_material(i,host.mat[materials[i]])
	return n

func setup(host,granny):
	var skin:StandardMaterial3D=host._material('young','e3bbaa')
	skin.albedo_texture=load('res://remake30/memory_assets/hero_hero_detail.png')
	skin.metallic_specular=.14
	var hair:StandardMaterial3D=host._material('crop','87756b')
	hair.albedo_texture=load('res://remake30/memory_assets/hero_short01_diffuse.png')
	hair.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hair.alpha_scissor_threshold=.34
	hair.cull_mode=BaseMaterial3D.CULL_DISABLED
	hair.metallic_specular=.15
	host._material('indigo','526f7a','homestead_linen.jpg',4.)
	host._material('trim','b8c7ba','homestead_linen.jpg',5.)
	host._material('quilt','ba9581','grandma_calico.png',2.84)
	host._material('fold','95866f','homestead_linen.jpg',3.1)
	host._material('cot','9e9078','homestead_linen.jpg',3.2)
	host._material('sleeper','90493c','homestead_linen.jpg',3.4)
	for id in ['quilt','fold','sleeper','trim','indigo']:
		host.mat[id].cull_mode=BaseMaterial3D.CULL_DISABLED
	head=_wear(host,load('res://remake30/memory_assets/child_face.res'),['young','crop'])
	shirt=_wear(host,load('res://remake30/memory_assets/child_shirt.res'),['indigo','trim'])
	hand=_wear(host,load('res://remake30/memory_assets/child_hand.res'),['young'])
	_wear(host,load('res://remake30/memory_assets/child_quilt.res'),['quilt','fold','sleeper','cot'])
	var blue:StandardMaterial3D=host._material('sleeve','526f7a','homestead_linen.jpg',4.)
	blue.vertex_color_use_as_albedo=true
	arm=host._put(self,Vector3.ZERO,ArrayMesh.new(),'sleeve')
	dark=host._put(self,Vector3.ZERO,ArrayMesh.new(),'dark')
	support_local=granny._point('finger3-1.R')-granny._point('hand.R')+Vector3(.009,0,0)
	for i in ROWS:
		var band:=i>=26 and i<=28
		for j in SI:
			colors.append(Color.WHITE if band else Color(.62,.71,.79))
			if i==ROWS-1:continue
			var p:=i*SI+j
			var q:=i*SI+(j+1)%SI
			seam.append_array(PackedInt32Array([p,p+SI,q,q,p+SI,q+SI]))

# A continuous cuff-to-shoulder tube. Both sleeve segments share one bent
# centreline with eased transitions; the end closes inward around the wrist.
func _cloth(mesh:ArrayMesh,a:Vector3,b:Vector3,c:Vector3,small:bool,tip:Vector3):
	var pos:=PackedVector3Array()
	var norm:=PackedVector3Array()
	pos.resize(ROWS*SI);norm.resize(ROWS*SI)
	var first:=a.direction_to(b)
	var second:=b.direction_to(c)
	var u:=(Vector3.RIGHT if small else Vector3.BACK).slide(first).normalized()
	var scale:=1. if small else 1.22
	for i in ROWS:
		var w:=i/15.
		var blend:=smoothstep(.73,1.27,w)
		var turn:=smoothstep(1.4,1.71,w)
		var line:=first.lerp(second,blend).lerp(tip,turn).normalized()
		u=u.slide(line).normalized()
		var v:=line.cross(u)
		var center:=a.lerp(b,w) if i<=15 else b.lerp(c,w-1.)
		center+=(second-first)*.012*exp(-36.*(w-1.)*(w-1.))
		var radius:=.054-.012*w+.0024*cos(27*w)
		center+=(second-tip)*.039*turn
		if i>=25:
			radius=[.034,.032,.033,.032,.031,.019][i-25]
			center=c-tip*float([.044,.036,.031,.024,.02,.024][i-25])*scale
		for j in SI:
			var angle:=TAU*j/SI
			var radial:=u*cos(angle)+v*sin(angle)
			var crease:=.0028*sin(4.*angle+3.*w)+.0017*sin(7.*angle-4.*w)+.0025*cos(36*w+sin(angle)*2.)
			pos[i*SI+j]=center+radial*(radius+crease*(1. if i<25 else .24))*scale
			norm[i*SI+j]=(radial+line*(.22*sin(27.*w)+.14*sin(36*w+sin(angle)*2.))).normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=norm
	arrays[Mesh.ARRAY_INDEX]=seam
	if small:arrays[Mesh.ARRAY_COLOR]=colors
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func seek(t:float,other:Node3D):
	if t==last_time:return
	last_time=t
	var up:=smoothstep(10.64,13.25,t)
	var withdraw:=smoothstep(16.29,18.1,t)
	var lift:=smoothstep(13.48,14.76,t)
	var tuck:=smoothstep(14.63,15.91,t)
	var turn:=smoothstep(14.18,16.23,t)
	var breath:=sin(1.98*t+.18*sin(2.1*t))
	var pivot:=Vector3(.53,.661,.039)
	head.basis=Basis(Vector3.RIGHT,.19*turn+.005*breath)
	head.position=pivot-head.basis*pivot+Vector3(0,.001*breath,-.007*turn)
	shirt.position=Vector3(0,.004*breath+.008*turn,-.012*turn)
	shoulder=START+shirt.position
	hand.position=Vector3(.337,.45,.449).lerp(Vector3(.252,.745,.45),lift).lerp(Vector3(.155,.686,.158),tuck)
	hand.position.y+=.0018*breath+.019*sin(PI*tuck)
	var axis:=shoulder.direction_to(hand.position)
	var d:=shoulder.distance_to(hand.position)
	var along:=(d*d+UPPER*UPPER-FORE*FORE)/(2*d)
	var pole:=Vector3(.42,.82-.86*lift,.95).slide(axis).normalized()
	elbow=shoulder+axis*along+pole*sqrt(maxf(0.,UPPER*UPPER-along*along))
	var idle:=Basis(Vector3.BACK,-.24)*Basis(Vector3.UP,-1.46)
	var raised:=Basis(Vector3.RIGHT,.16)*Basis(Vector3.BACK,-1.33)
	var rest:=Basis(Vector3.UP,-.55)*Basis(Vector3.BACK,-1.59)
	hand.basis=idle.slerp(raised,lift).slerp(rest,tuck)
	var release:=smoothstep(15.2,16.4,t)
	hand.set_blend_shape_value(0,.68+.035*breath-.39*up+.48*release)
	_cloth(arm.mesh,shoulder,elbow,hand.position,true,-hand.basis.y)
	# Support the child's wrist on the third metacarpal. Move the palm with
	# the wrist through the lift, then let it slide out toward the bed edge.
	var n:=-hand.basis.x
	var forward:=Vector3(.65,.78,0).lerp(Vector3(.24,0,-1),lift).slide(n).normalized()
	var pose:=Basis(n,-forward,n.cross(-forward)).orthonormalized()
	support_point=hand.position+hand.basis*Vector3(.016,-.014,.005)
	var grip:=support_point-pose*support_local
	var start:=Vector3(.135,.143,.146)
	var leave:=smoothstep(15.48,16.44,t)
	var end:=grip.lerp(Vector3(.157,.606,.495),leave)
	other.position=start.lerp(end,up*(1.-withdraw))
	other.position.z+=.153*sin(PI*up)+.178*sin(PI*withdraw)+.095*sin(PI*leave)
	other.position.y+=.062*sin(PI*leave)
	var lowered:=Basis(Vector3.BACK,2.72)
	other.basis=lowered.slerp(pose,up*(1.-withdraw)*(1.-leave*.88))
	other.visible=up>.08 and withdraw<.91
	dark.visible=other.visible
	if other.visible:
		var corner:=Vector3(.117,.131,.255).lerp(Vector3(.116,.224,.469),up*(1.-withdraw))
		corner+=Vector3(0,.081,.022)*lift*(1.-withdraw)
		_cloth(dark.mesh,Vector3(.017,.135,-.009),corner,other.position,false,-other.basis.y)
