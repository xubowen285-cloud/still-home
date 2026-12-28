extends Node3D
const Performer=preload('res://supper_actor.gd')
const T:=Vector3(-1.38,.878,-2.15)
const REST_STICKS:=Vector3(.16,.004,.241)
const SCREEN:=Vector3(-2.935,1.25,-2.20)
const BASIN:=Vector3(-1.917,1.06,-4.48)
const GRAVE:=Vector3(2.25,.99,-3.76)
const TV_SHADER:="""
shader_type spatial;
render_mode unshaded;
uniform float signal_time;
uniform float parallax=0.0;
uniform float luminance=1.0;
float grain(vec2 p){return fract(sin(dot(p,vec2(23.41,12.13)))*4403.2);}
void fragment(){
 vec2 p=UV-.5;
 float band=fract(signal_time*.13);
 float noise=grain(floor(UV*vec2(250.,198.))+floor(signal_time*16.));
 float lum=(.036+.14*noise)*(.68+.28*cos(p.y*628.))+.16*exp(-abs(UV.y-band)*42.);
 // A single viewer in the convex glass, with a broken hairline and sloping shoulders.
 vec2 q=p*(1.+dot(p,p)*.32)-vec2(.074+parallax,-.087);
 q.x+=q.y*.115+.002*(noise-.5);
 float h=q.y;
 float hair=.004*sin(q.x*157.)+.002*cos(q.x*312.);
 float crown=.09*sqrt(max(0.,1.-pow(abs(clamp((h+.015)/.119,-1.,1.)),2.)));
 float jaw=mix(.081,.029,smoothstep(.026,.112,h));
 float face=mix(crown,jaw,smoothstep(-.029,.024,h));
 float shape=(1.-smoothstep(face-.005,face+.009,abs(q.x)))*smoothstep(-.138,-.116,h+hair)*(1.-smoothstep(.103,.115,h));
 float ear=length(vec2(abs(q.x)-.078,(h-.013)*.52));
 shape=max(shape,1.-smoothstep(.009,.017,ear));
 float collar=smoothstep(.114,.204,h);
 float shoulder=.041+collar*.174+.056*smoothstep(.19,.272,h);
 float coat=smoothstep(.063,.088,h)*(1.-smoothstep(shoulder-.009,shoulder+.007,abs(q.x-.04*h)));
 float edge=.004+.036*smoothstep(.12,.19,h);
 float seam=1.-smoothstep(.002,.011,abs(abs(q.x)-edge-.61*max(0.,.21-h)));
 shape=max(shape,coat*(1.-.22*seam*smoothstep(.117,.164,h)));
 shape*=.99-.125*smoothstep(-.075,.069,h)*exp(-abs(q.x+.049)*38.);
 ALBEDO=vec3(.65,.83,.95)*lum*luminance*(1.-.6*min(1.,shape))*(1.-1.49*dot(p,p));
}
"""
var g
var granny
var table:=Node3D.new()
var rice:=Node3D.new()
var mine:=Node3D.new()
var loose:=Node3D.new()
var keyring:=Node3D.new()
var tray:=Node3D.new()
var finger:MeshInstance3D
var tv_light:=OmniLight3D.new()
var screen:MeshInstance3D
var old_screen:Material
var corpse
var lid:Node3D
var coffin:MeshInstance3D
var old_coffin:Mesh
var lid_rest:Transform3D
var lamp:Node3D
var glow:=OmniLight3D.new()
var hand:=Node3D.new()
var sleeve:MeshInstance3D
var folds:Array=[]
var door:Node3D
var pane:Node3D
var door_rest:Transform3D
var pane_rest:Transform3D
var flame:Node3D
var flame_visible:=true
var blockers:Array=[]
var sticks:Array=[]
var sticks_rest:Array=[]
var picked:=Node3D.new()
var greens:=Node3D.new()
var random:=RandomNumberGenerator.new()


func piece(parent,mesh,at,tint):
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.roughness=.72
	mat.albedo_color=Color(tint)
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	return node

func box(parent,at,size,tint):
	var mesh:=BoxMesh.new()
	mesh.size=size
	return piece(parent,mesh,at,tint)

func oval(parent,at,size,tint):
	var mesh:=SphereMesh.new()
	mesh.radial_segments=16
	mesh.rings=8
	var node=piece(parent,mesh,at,tint)
	node.scale=size
	return node

func tube(parent,at,r,h,tint,top=-1.):
	var mesh:=CylinderMesh.new()
	mesh.bottom_radius=r
	mesh.top_radius=r if top<0 else top
	mesh.height=h
	mesh.radial_segments=28
	return piece(parent,mesh,at,tint)

func ring(parent,at,r,thick,tint):
	var mesh:=TorusMesh.new()
	mesh.inner_radius=r-thick
	mesh.outer_radius=r+thick
	mesh.rings=40
	mesh.ring_segments=8
	return piece(parent,mesh,at,tint)

func find_prop(label:String):return g.house.find_child(label,true,false)

func wall(parent,at,size):
	var block:=StaticBody3D.new()
	parent.add_child(block)
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	block.add_child(shape)
	block.position=at
	blockers.append(block)

func build_room(wake:bool):
	random.seed=19860823
	granny=Performer.new()
	add_child(granny)
	granny.prepare(false)
	add_child(table)
	table.position=T
	wall(table,Vector3(0,-.32,0),Vector3(1.15,.72,.78))
	wall(self,Vector3(-1.38,.8,-2.74),Vector3(.54,1.24,.46))
	var stool=find_prop('H_Stool_under_table').duplicate()
	add_child(stool)
	stool.position=Vector3(-1.38,.418,-2.73)
	for i in 6:
		var plank=box(table,Vector3(0,-.028,(i-2.5)*.13),Vector3(1.16,.055,.1292),'653922')
		plank.material_override=stool.get_active_material(0)
	for s in [-1,1]:
		for j in [-1,1]:
			var leg=box(table,Vector3(s*.506,-.36,j*.323),Vector3(.059,.679,.059),'4d291a')
			leg.material_override=stool.get_active_material(0)
		box(table,Vector3(0,-.101,.324*s),Vector3(1.055,.103,.042),'573525')
		box(table,Vector3(.507*s,-.101,0),Vector3(.042,.103,.677),'573525')
	granny.bowl.reparent(table)
	granny.bowl.position=Vector3(-.212,0,.058)
	granny.bowl.scale=Vector3.ONE*1.13
	add_child(loose)
	add_child(picked)
	preload('res://supper_ceramics.gd').serve(self)
	mine.position=Vector3(.047,0,.254)
	rice.position=Vector3(.265,0,.195)
	for i in [-1,1]:
		var chop=tube(loose,Vector3(i*.010,0,0),.004,.238,'93532c',.0027)
		chop.rotation.z=i*.018
	loose.rotation.x=-PI/2
	loose.position=T+REST_STICKS
	picked.hide()
	add_child(keyring)
	ring(keyring,Vector3.ZERO,.022,.0024,'c5a367')
	for i in 2:
		var key:=Node3D.new()
		keyring.add_child(key)
		key.rotation.y=.54*i-.28
		ring(key,Vector3(0,0,.024),.011,.0037,'ceab67')
		box(key,Vector3(0,0,.058),Vector3(.007,.006,.054),'d4af66')
		for tooth in 3:box(key,Vector3(.005,0,.081-.006*tooth),Vector3(.013-.002*tooth,.007,.003),'d4af66')
	keyring.hide()
	add_child(tray)
	tray.position=BASIN
	tube(tray,Vector3(0,.048,0),.108,.093,'ded8bc',.161)
	ring(tray,Vector3(0,.095,0),.161,.006,'8d3028')
	tube(tray,Vector3(0,.096,0),.153,.003,'6d685b')
	for i in 6:
		var cloth=box(tray,Vector3(.077+i*.012,.044,.156),Vector3(.0125,.156,.012),'b7afa0' if i not in [2,3] else 'ad6a64')
		cloth.rotation.x=-.28
	screen=find_prop('H_CRT_screen')
	old_screen=screen.material_override
	add_child(tv_light)
	tv_light.position=SCREEN+Vector3(.14,0,0)
	tv_light.light_color=Color('9accff')
	tv_light.light_energy=0
	tv_light.omni_range=2.9
	add_child(glow)
	glow.position=Vector3(-1.02,2.23,-1.611)
	glow.light_color=Color('ffd8a8')
	glow.light_energy=.67 if not wake else .41
	glow.omni_range=3.54
	glow.shadow_enabled=true
	glow.shadow_bias=.035
	var bounce:=OmniLight3D.new()
	add_child(bounce)
	bounce.position=Vector3(-1.48,1.485,-1.614)
	bounce.light_color=Color('f8d9ba')
	bounce.omni_range=2.31
	bounce.light_energy=.195 if wake else .28
	bounce.light_specular=.39
	build_hand()
	if wake:build_wake()

func cotton_sleeve(rolled:bool):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=12 if rolled else 92
	var length_m:=.022 if rolled else .504
	for j in count:
		for i in 36:
			for n in [0,1,2,2,1,3]:
				var u:float=(i+int(n)%2)/36.
				var v:float=(j+(1. if n>1 else 0.))/count
				var a:=TAU*u
				var h:=length_m*v
				var radius:=.032+.018*smoothstep(.05,.18,h)+.015*smoothstep(.16,.47,h)
				var rumple:=sin(78.*h+2.3*cos(a)+sin(7.*a+9.*h))
				radius+=.0038*rumple*smoothstep(.03,.082,h)+.0018*sin(6.*a+14.*h)
				radius+=.0016*sin(131.*h+3.*sin(a*2.))
				if rolled:
					radius=.0345+.0038*sin(PI*v)+.0012*sin(3.*a+v)+.0007*cos(a*9.)
					h+=.0015*cos(3.*a)
				elif h<.006:radius-=.0035*(1.-h/.006)
				st.set_uv(Vector2(u*1.34,1.-h/.247))
				st.add_vertex(Vector3(radius*cos(a),h-.5*length_m,radius*sin(a)))
	st.generate_normals()
	st.index()
	var node=piece(hand,st.commit(),Vector3.ZERO,'46515b')
	var source:MeshInstance3D=granny.actor.find_child('Quilted sleeve*',true,false)
	if source:node.material_override=source.get_active_material(0)
	return node

func build_hand():
	add_child(hand)
	hand.hide()
	# In wrist coordinates fingers point forwards (-Z), palm up.
	sleeve=cotton_sleeve(false)
	sleeve.position=Vector3(0,0,.269)
	sleeve.rotation.x=PI/2
	for i in 2:
		var fold=cotton_sleeve(true)
		fold.position=Vector3(0,0,.028+i*.022)
		fold.rotation.x=PI/2
		fold.hide()
		folds.append(fold)
	# Reuse just the right-hand topology. Work in wrist space, excluding the
	# other side, its skin weights and the burn that belongs only to Grandma.
	var skin:MeshInstance3D=granny.actor.find_child('grandma_hands*',true,false)
	var a=skin.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var kept:=PackedInt32Array()
	for i in range(0,indices.size(),3):
		if points[indices[i]].x<0:
			kept.append(indices[i])
			kept.append(indices[i+1])
			kept.append(indices[i+2])
	var curl:=PackedVector3Array()
	curl.resize(points.size())
	var change:=PackedVector3Array()
	change.resize(points.size())
	var grip:=PackedVector3Array()
	var grip_normals:=PackedVector3Array()
	grip.resize(points.size())
	grip_normals.resize(points.size())
	var basis:=Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
	for i in points.size():
		var p:Vector3=points[i]-granny._point('hand.R')
		var wrist:=basis*p*1.22
		wrist.x-=.016*smoothstep(0,.083,-p.y)
		wrist.x+=.033*smoothstep(0,.077,p.y)
		wrist.y+=.014*smoothstep(0,.108,-p.y)
		# Taper the unused forearm into the cuff so the sleeve can bend
		# at the wrist without exposing the mesh's open proximal edge.
		wrist=wrist.lerp(Vector3(0,0,.023),smoothstep(.011,.039,p.y))
		points[i]=wrist
		normals[i]=basis*normals[i]
		var knuckle:=Vector3(0,.006,-.083)
		var curl_grip:=Basis(Vector3.RIGHT,1.49*smoothstep(.054,.132,-p.y))
		grip[i]=knuckle+curl_grip*(wrist-knuckle)-wrist
		grip_normals[i]=curl_grip*normals[i]-normals[i]
		var amount:=smoothstep(.060,.074,-p.y)*(1.-smoothstep(-.008,-.004,p.z))
		if amount>0:
			# Bend from the tip back toward the knuckle to preserve each
			# phalanx's length while the little finger wraps around hers.
			var curled:=wrist
			var normal:=normals[i]
			for joint in [Vector3(.42,.010,-.123),Vector3(.86,.006,-.106),Vector3(.74,.001,-.089)]:
				var pivot:=Vector3(-.034,joint.y,joint.z)
				var bend:=Basis(Vector3.RIGHT,joint.x*amount*smoothstep(-.006,.006,joint.z-wrist.z))
				curled=pivot+bend*(curled-pivot)
				normal=bend*normal
			curl[i]=curled-wrist
			change[i]=normal-normals[i]
	var mesh:=ArrayMesh.new()
	mesh.add_blend_shape('hook')
	mesh.add_blend_shape('grasp')
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	var shape:=[]
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX]=curl
	shape[Mesh.ARRAY_NORMAL]=change
	var src:=[]
	src.resize(Mesh.ARRAY_MAX)
	src[Mesh.ARRAY_VERTEX]=points
	src[Mesh.ARRAY_NORMAL]=normals
	src[Mesh.ARRAY_TEX_UV]=a[Mesh.ARRAY_TEX_UV]
	src[Mesh.ARRAY_INDEX]=kept
	var grasp:=shape.duplicate()
	grasp[Mesh.ARRAY_VERTEX]=grip
	grasp[Mesh.ARRAY_NORMAL]=grip_normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src,[shape,grasp])
	var material:StandardMaterial3D=skin.get_active_material(0).duplicate()
	material.vertex_color_use_as_albedo=false
	material.normal_enabled=false
	material.albedo_color=Color(1.23,1.23,1.21)
	finger=piece(hand,mesh,Vector3.ZERO,'d9a67c')
	finger.material_override=material

func start_tv():
	var shader:=Shader.new()
	shader.code=TV_SHADER
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	screen.material_override=mat

func build_wake():
	lid=find_prop('H_Coffin_lid')
	lid_rest=lid.transform
	coffin=find_prop('H_Coffin_body')
	old_coffin=coffin.mesh
	# This export uses a closed solid shell. Keep the carved sides, replacing
	# the upper polygons with actual depth, a lip, padding and a second rig.
	var hollow:=ArrayMesh.new()
	for slot in old_coffin.get_surface_count():
		var arrays:=old_coffin.surface_get_arrays(slot)
		if slot<=2:
			var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			var out:=PackedInt32Array()
			for k in range(0,idx.size(),3):
				var a:=p[idx[k]]
				var b:=p[idx[k+1]]
				var c:=p[idx[k+2]]
				if minf(a.y,minf(b.y,c.y))>.141 and absf((b-a).cross(c-a).normalized().y)>.93:continue
				out.append(idx[k]);out.append(idx[k+1]);out.append(idx[k+2])
			arrays[Mesh.ARRAY_INDEX]=out
		hollow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		hollow.surface_set_material(slot,old_coffin.surface_get_material(slot))
	coffin.mesh=hollow
	box(self,GRAVE+Vector3(0,-.367,0),Vector3(1.94,.061,.597),'4c3933')
	oval(self,GRAVE+Vector3(-.535,-.289,0),Vector3(.415,.132,.489),'b3a58c')
	for s in [-1,1]:
		var rail=box(self,GRAVE+Vector3(0,-.158,s*.315),Vector3(2.001,.313,.044),'39251f')
		rail.rotation.y=-s*.029
		box(self,GRAVE+Vector3(.978*s,-.158,0),Vector3(.084,.313,.62),'39251f')
	corpse=Performer.new()
	add_child(corpse)
	corpse.prepare(true)
	lamp=OmniLight3D.new()
	add_child(lamp)
	lamp.position=GRAVE+Vector3(-.16,.696,.16)
	lamp.light_color=Color('ffca9c')
	lamp.light_energy=0
	lamp.omni_range=1.45
	var candle_bounce:=OmniLight3D.new()
	add_child(candle_bounce)
	candle_bounce.position=GRAVE+Vector3(-.18,.946,.774)
	candle_bounce.light_energy=.206
	candle_bounce.light_color=Color('ffc99d')
	candle_bounce.omni_range=2.21
	flame=find_prop('H_Flame_2')
	flame_visible=flame.visible
	flame.hide()
	pane=find_prop('A05_Window1_Left')
	pane_rest=pane.transform
	pane.rotation.y+=.37
	door=find_prop('A06_OpenDoor1')
	door_rest=door.transform
	for s in [-1,0,1]:
		var incense=find_prop('H_Incense_stick_%d'%s)
		sticks.append(incense)
		sticks_rest.append([incense.transform,incense.visible])
		incense.hide()
	loose.hide()

func cleanup():
	screen.material_override=old_screen
	if lid:
		lid.transform=lid_rest
		coffin.mesh=old_coffin
		pane.transform=pane_rest
		door.transform=door_rest
		flame.visible=flame_visible
		for i in sticks.size():
			sticks[i].transform=sticks_rest[i][0]
			sticks[i].visible=sticks_rest[i][1]
	g.locked=false
