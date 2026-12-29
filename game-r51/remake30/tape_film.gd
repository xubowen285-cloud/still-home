# A small, time-addressable second world. Every pose and camera offset is a
# function of tape time, so reversing playback also reverses the handoff.
extends SubViewport
var host
var camera:Camera3D
var granny
var set3d:Node3D
var crt:ShaderMaterial
var child=preload('res://remake30/child_actor.gd').new()
var other:Node3D
var backlight:OmniLight3D

func setup(part)->bool:
	host=part
	size=Vector2i(640,480)
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED # only actual visible frame requests
	set3d=Node3D.new()
	add_child(set3d)
	camera=Camera3D.new()
	camera.current=true
	camera.fov=43.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('130d11')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('9ea1bd')
	env.ambient_light_energy=.235
	camera.environment=env
	set3d.add_child(camera)
	_lamp(Vector3(-.77,1.50,.84),'ffd299',1.65,3.7,true)
	_lamp(Vector3(.4,.18,.98),'8098be',.28,1.5,false)
	backlight=_lamp(Vector3(.68,.97,-.39),'b3d1ee',.73,1.52,false)
	_build_bed()
	if not _person():return false
	_shader()
	var stamp:=Label.new()
	stamp.text='  88   7   15'
	stamp.add_theme_font_size_override('font_size',20)
	stamp.add_theme_color_override('font_color',Color('e5d6b1'))
	stamp.add_theme_constant_override('outline_size',4)
	stamp.position=Vector2(37,427)
	add_child(stamp)
	seek(0.,false)
	return true

func _lamp(pos:Vector3,col:String,energy:float,reach:float,shadow:bool) -> OmniLight3D:
	var l:=OmniLight3D.new()
	set3d.add_child(l)
	l.position=pos
	l.light_color=Color(col)
	l.light_energy=energy
	l.omni_range=reach
	l.shadow_enabled=shadow
	l.shadow_normal_bias=.43
	return l

func _build_bed():
	host._material('dark','3e3938','homestead_linen.jpg',4.)
	host._box(set3d,Vector3(0,1.1,-1.15),Vector3(4.7,2.3,.18),'wall')
	host._box(set3d,Vector3(0,.38,-1.05),Vector3(4.7,.76,.025),'stain')
	host._box(set3d,Vector3(0,-.047,.12),Vector3(5.,.08,4.),'floor')
	host._box(set3d,Vector3(1.4,1.,0),Vector3(.17,2.7,3.),'stain')
	for x in [-.931,.931]:
		for z in [-.354,.354]:host._box(set3d,Vector3(x,.5,z),Vector3(.085,1.,.085),'wood')
		for z in [-.254,-.127,0.,.127,.254]:host._box(set3d,Vector3(x,.681,z),Vector3(.047,.47,.06),'edge')
		host._box(set3d,Vector3(x,.916,0),Vector3(.082,.072,.778),'wood')
	host._box(set3d,Vector3(0,.373,0),Vector3(1.932,.088,.756),'wood')
	for i in 11:host._ring(set3d,Vector3(.931,.703+i*.008,.354),.054,.009,'red')
	for j in 2:host._box(set3d,Vector3(.898,.637,.399+j*.007),Vector3(.005,.186,.005),'red').rotation.z=.04+.06*j
	for j in 5:host._box(set3d,Vector3(-.82+j*.43,1.11,-1.013),Vector3(.042,2.42,.046),'edge')
	host._box(set3d,Vector3(-.502,1.24,-.946),Vector3(.39,.43,.035),'wood')
	host._box(set3d,Vector3(-.502,1.24,-.922),Vector3(.334,.38,.015),'photo')
	var slat:MeshInstance3D=host._box(set3d,Vector3(-.49,.218,-.676),Vector3(.46,.418,.44),'pine')
	slat.rotation.y=.166

func _person()->bool:
	granny=load('res://remake30/memory_performer.gd').new()
	set3d.add_child(granny)
	if not granny.valid:return false
	load('res://remake28b/wardrobe.gd').fit(granny.actor)
	var apron:Node3D=granny.actor.find_child('Work apron',true,false)
	if apron:apron.hide()
	granny.set_process(false)
	for n in granny.get_children():
		if n!=granny.actor and n is Node3D:n.visible=false
	granny.sk.reset_bone_poses()
	granny.actor.transform=Transform3D(Basis.IDENTITY,Vector3(-.105,-.294,-.363))
	var hands:MeshInstance3D=granny.actor.find_child('grandma_hands',true,false)
	set3d.add_child(child)
	child.setup(host,granny)
	if not hands:return false
	other=_bracelet_hand(hands)
	return true

func _bracelet_hand(hands:MeshInstance3D) -> Node3D:
	var n:=Node3D.new()
	set3d.add_child(n)
	var a:=hands.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var tris:=PackedInt32Array()
	var wrist:Vector3=granny._point('hand.R')
	for i in range(0,indices.size(),3):
		if vertices[indices[i]].x<0.:
			tris.append(indices[i]);tris.append(indices[i+1]);tris.append(indices[i+2])
	for i in vertices.size():
		var p:=vertices[i]-wrist
		if p.y>.044:p.y=.044
		vertices[i]=p
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_INDEX]=tris
	a[Mesh.ARRAY_BONES]=null
	a[Mesh.ARRAY_WEIGHTS]=null
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var hand:=MeshInstance3D.new()
	n.add_child(hand)
	hand.mesh=mesh
	hand.material_override=hands.get_active_material(0)
	host._ring(n,Vector3(0,.015,0),.036,.008,'silver')
	for j in 3:host._ring(n,Vector3(.034,.015,.007-j*.007),.006,.0027,'brass').rotation.x=PI/2
	return n

func seek(t:float,rev:bool):
	crt.set_shader_parameter('timecode',t)
	crt.set_shader_parameter('reverse',rev)
	var bend:=.426+.014*sin(t*2.1)
	var chest:=Basis(Vector3.RIGHT,bend)
	granny._set_rotation('chest',Basis.IDENTITY,chest)
	granny._set_rotation('neck',chest,Basis(Vector3.RIGHT,.51))
	granny._set_rotation('head',Basis(Vector3.RIGHT,.51),Basis(Vector3.RIGHT,.58)*Basis(Vector3.UP,-.264))
	var demo:=smoothstep(2.32,3.78,t)*(1.-smoothstep(6.1,7.74,t))
	for side in [-1,1]:
		var k:='.L' if side==1 else '.R'
		var pivot:Vector3=granny._point('chest')+chest*(granny._point('arm'+k)-granny._point('chest'))
		var lifted:=demo if side==1 else 0.
		var pat:=sin(t*3.3+side*.6)*.012*(1.-lifted)
		var target:=Vector3(side*.155,1.042-.009*side+.154*lifted+pat,.421-.11*lifted)
		var fore:Basis=granny._solve('arm','forearm','hand',k,pivot,target,Vector3(.6*side,-1.,-.25),chest)
		var palm:=Basis(Vector3.RIGHT,-1.321-1.05*lifted)*Basis(Vector3.BACK,-side*(1.15-.87*lifted))
		granny._set_rotation('hand'+k,fore,palm)
		granny._fingers(k,side,.31+.30*lifted+pat*2.)
		if lifted>.0:
			var last:=Basis.IDENTITY
			for i in 3:
				var delta:=last*Basis(Vector3.BACK,-(.11+.61*smoothstep(4.16,5.4,t))*lifted)
				granny._set_rotation('finger5-'+str(i+1)+k,last,delta)
				last=delta
	granny.sk.force_update_all_bone_transforms()
	child.seek(t,other)
	var reveal:=smoothstep(7.8,10.37,t)
	var swing:=smoothstep(17.83,19.42,t)
	var eye:=Vector3(.53,1.06,1.69).lerp(Vector3(.476,.812,1.55),reveal)
	var focus:=Vector3(.096,.861,.012).lerp(Vector3(.125,.576,.134),reveal)
	focus+=Vector3(.022*sin(.97*t)+.005*sin(6.03*t),.012*cos(2.05*t)+.005*cos(9.03*t),0.)
	camera.transform=Transform3D(Basis.IDENTITY,eye)
	camera.look_at(focus)
	camera.rotate_y(-1.78*swing)
	camera.rotate_z(.014*sin(t*1.3)-.15*swing)
	camera.fov=43.-demo*17.-reveal*5.8

func _shader():
	var s:=Shader.new()
	s.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D video:filter_linear,repeat_disable;
uniform float timecode;
uniform float luminance=1.;
uniform bool reverse;
uniform bool calm;
float rnd(vec2 p){return fract(sin(dot(p,vec2(41.32,51.4)))*21713.11);}
void fragment(){
	vec2 uv=UV; float t=floor(timecode*25.);
	if(calm){t=0.;}
	float row=floor(uv.y*240.);
	float grain=rnd(floor(UV*vec2(672.,418.))+t);
	float n=rnd(vec2(row,t));
	float fault=step(.975,n)*.014+step(.961,uv.y)*.016;
	uv.x+=(n-.5)*(.001+fault)+(reverse && !calm?.023*sin(uv.y*64.+t):0.);
	vec3 rgb=texture(video,uv).rgb;
	rgb.r=texture(video,uv-vec2(.0035,0)).r;
	rgb.b=texture(video,uv+vec2(.003,0)).b;
	float k=dot(rgb,vec3(.30,.59,.11));
	// Chroma is softer than luma. A faint delayed luma echo trails hot edges.
	vec3 echo=texture(video,uv-vec2(.007,0.)).rgb;
	float delayed=dot(echo,vec3(.30,.59,.11));
	vec3 col=mix(vec3(k),rgb,.69)*vec3(1.02,.966,.878);
	col+=.05*(delayed-k);
	col=pow(max(col,vec3(.0)),vec3(1.12));
	col*=.86+.14*cos(uv.y*3.14159*490.);
	float streak=1.-smoothstep(.0,.014,abs(uv.y-fract(.01*t)));
	col+=vec3(.005,.009,.012)+(grain-.32)*.023+streak*.038;
	col*=1.-.68*dot(uv-.5,uv-.5);
	if(timecode<.54||reverse)col=mix(col,vec3(n*.24+grain*.29),calm?.08:(reverse?.31:.91));
	ALBEDO=max(col,vec3(.0))*luminance*(1.-smoothstep(19.17,19.38,timecode));
}"""
	crt=ShaderMaterial.new()
	crt.shader=s
	crt.set_shader_parameter('video',get_texture())



