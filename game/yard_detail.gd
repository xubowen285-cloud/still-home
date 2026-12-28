extends Node3D
# The gate meshes use their hinges as local origins. The line and pegs are
# already in homestead.glb. Only the textiles are free to move with the wind.
const SURFACE = """
shader_type spatial;
render_mode cull_disabled;
uniform int kind=0;
uniform vec3 tint : source_color;
varying vec3 local_pos;
float random2(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
    vec2 i=floor(p),t=fract(p);
    t=t*t*(3.-2.*t);
    return mix(mix(random2(i),random2(i+vec2(1,0)),t.x),mix(random2(i+vec2(0,1)),random2(i+vec2(1)),t.x),t.y);
}
void vertex(){
    local_pos=VERTEX;
    if(kind>0){
        float h=UV.y;
        float a=TIME*.94-3.2*h+VERTEX.x*.9;
        float b=(.61+.39*sin(TIME*.54))*sin(a)+.2*sin(a*2.7+UV.x);
        VERTEX+=vec3(.41,0.,.87)*h*h*b*(kind==1?.057:.029);
    }
}
void fragment(){
    if(!FRONT_FACING){ NORMAL=-NORMAL; }
    vec2 p=local_pos.xy+local_pos.z*vec2(.57,-.64);
    if (kind==0){
        float coarse=grain(p*78.);
        float grit=grain(p*483.);
        float rust=smoothstep(.48,.73,coarse*.72+grit*.46);
        ALBEDO=mix(tint*(.5+grit*.75),vec3(.132,.046,.018)*(.49+grit),rust);
        ROUGHNESS=.32+.42*rust+.12*grit;
        METALLIC=.72-.63*rust;
        NORMAL=normalize(NORMAL+.08*vec3(grit-.5,coarse-.5,0.));
    } else {
        float wear=grain(p*11.4)*.42+grain(p*44.)*.31+grain(p*132.)*.27;
        float weave=sin(UV.x*512.)*sin(UV.y*930.);
        float fade=1.-smoothstep(.5,2.,max(fwidth(UV.x)*512.,fwidth(UV.y)*930.));
        vec3 cloth=tint;
        if(kind==1){
            float hem=abs(UV.y-.896);
            float stripe=1.-smoothstep(.017,.022,hem);
            stripe+=1.-smoothstep(.003,.007,abs(hem-.044));
            cloth=mix(cloth,vec3(.128,.052,.039),.81*stripe);
        }
        float edge=min(min(UV.x,1.-UV.x),1.-UV.y);
        ALBEDO=cloth*(.51+.69*wear+.071*weave*fade)*(.78+.22*smoothstep(.005,.026,edge));
        ROUGHNESS=.96;
        SPECULAR=.18;
    }
}
"""
var _shader=Shader.new()
var _plates=[]

func _mat(hex:String,kind:int=0)->ShaderMaterial:
	var m=ShaderMaterial.new()
	m.shader=_shader
	m.set_shader_parameter('tint',Color(hex))
	m.set_shader_parameter('kind',kind)
	return m

func _part(parent:Node3D,shape:Mesh,surface:Material,pos:Vector3)->MeshInstance3D:
	var item=MeshInstance3D.new()
	item.mesh=shape
	item.material_override=surface
	item.position=pos
	parent.add_child(item)
	return item

func _loop(parent:Node3D,center:Vector3,r:float,thickness:float,m:Material)->Node3D:
	var hoop=TorusMesh.new()
	hoop.inner_radius=r-thickness
	hoop.outer_radius=r+thickness
	hoop.rings=40
	hoop.ring_segments=10
	var part=_part(parent,hoop,m,center)
	part.rotation.x=PI*.5
	return part

func _rosette()->ArrayMesh:
	# Eight scallops pressed from sheet iron, with a rolled edge and central boss.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector3(.001,.028,0),Vector3(.014,.023,0),Vector3(.025,.012,0),Vector3(.038,.009,.001),Vector3(.056,.008,.005),Vector3(.061,.013,.006),Vector3(.065,.009,.006),Vector3(.066,-.002,.006)]
	for row in profile.size():
		var p=profile[row]
		for j in 80:
			var a=j*TAU/80.
			var r=p.x+p.z*cos(a*8.)
			st.add_vertex(Vector3(cos(a)*r,sin(a)*r,p.y))
			if row>0:
				var k=row*80+j
				var next=row*80+(j+1)%80
				for v in [k-80,next-80,k,k,next-80,next]:st.add_index(v)
	st.generate_normals()
	return st.commit()

func _knocker(leaf:Node3D,side:int,plate:Mesh,iron:Material,worn:Material):
	var base=_part(leaf,plate,iron,Vector3(-side*.87,1.333+side*.006,.0565))
	base.name='HandForgedKnocker'
	_plates.append(base)
	_loop(base,Vector3(0,0,.011),.035,.0022,worn)
	for j in 4:
		var a=TAU*j/4.
		var rivet=SphereMesh.new()
		rivet.radius=.0058
		rivet.height=.009
		rivet.radial_segments=10
		rivet.rings=5
		_part(base,rivet,worn,Vector3(cos(a)*.048,sin(a)*.048,.008)).rotation.x=PI/2.
	var eye=_loop(base,Vector3(0,0,.027),.017,.0067,iron)
	eye.rotation=Vector3(0,0,PI/2.)
	var ring=_loop(base,Vector3(0,-.079,.019),.073,.0088,worn)
	ring.rotation.x+=.091
	ring.scale.x=.93
	var strike=CylinderMesh.new()
	strike.top_radius=.022
	strike.bottom_radius=.025
	strike.height=.006
	strike.radial_segments=24
	_part(base,strike,iron,Vector3(0,-.151,.002)).rotation.x=PI*.5

func _cloth(towel:bool,side:int,mat:Material):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols=44 if towel else 16
	var rows=28
	for j in rows+1:
		var v=j/float(rows)
		for i in cols+1:
			var u=i/float(cols)
			var w=u-.5
			var p:Vector3
			if towel:
				# Follow the existing sag at the two clips at t=.11 and .13.
				var t=.128+w*(.092+.009*v)
				var h=2.35-.948*t*(1.-t)+.012
				var fall=(.584 if side==1 else .353)+.04*w+.011*sin(12.*u+side)
				var wave=.018*sin(20.*u+v*2.)+.009*cos(34.*u-v*3.)+.025*sin(7.*u+1.2*v)
				var offset=side*(.008*smoothstep(0.,.03,v)+.014*v)+wave*smoothstep(0.,.32,v)
				p=Vector3(1.864+t*2.584,h-v*fall,6.926-t*3.541)+Vector3(-.808,0,-.59)*offset
			else:
				# Unbleached cotton tied around the east column, two uneven tails.
				var length=.673 if side==1 else .421
				var crease=sin(15.*u+v*2.4+side)*.008+sin(v*7.+u)*.012
				p=Vector3(1.129+side*(.013+.077*v)+w*(.058+.079*v),2.334-v*(length+.041*w+.007*sin(10.*u)),1.014+crease+side*.014+.052*v)
			st.set_uv(Vector2(u,v))
			st.add_vertex(p)
			if i>0 and j>0:
				var k=j*(cols+1)+i
				for n in [k-cols-2,k-cols-1,k,k,k-1,k-cols-2]:st.add_index(n)
	st.generate_normals()
	var sheet=_part(self,st.commit(),mat,Vector3.ZERO)
	sheet.extra_cull_margin=.15
	sheet.name='Towel' if towel else 'CottonTail'

func _tie(cotton:Material):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		var v=j/8.
		for i in 49:
			var a=i/48.*TAU
			var r=(.102+.005*sin(15.*v+a)) / maxf(absf(cos(a)),absf(sin(a)))
			st.set_uv(Vector2(i/48.,0))
			st.add_vertex(Vector3(1.13+cos(a)*r,2.381-.088*v+.018*cos(a),.884+sin(a)*r))
			if i>0 and j>0:
				var k=49*j+i
				for n in [k-50,k-49,k,k,k-1,k-50]:st.add_index(n)
	st.generate_normals()
	_part(self,st.commit(),cotton,Vector3.ZERO)
	for side in [-1,1]:
		var knot=_loop(self,Vector3(1.13+.013*side,2.34,1.),.023,.012,cotton)
		knot.rotation=Vector3(.3,1.06*side,.6*side)
		knot.scale.z=1.42

func build(house:Node3D):
	_shader.code=SURFACE
	var iron=_mat('867563')
	var worn=_mat('a9987d')
	var faded=_mat('bcaf94',1)
	var cotton=_mat('d9ccb3',2)
	var plate=_rosette()
	for side in [-1,1]:
		var leaf=house.find_child('C03_Gate'+str(side),true,false) as Node3D
		if leaf:_knocker(leaf,side,plate,iron,worn)
		_cloth(true,side,faded)
		_cloth(false,side,cotton)
	_tie(cotton)

func _exit_tree():
	for p in _plates:
		if is_instance_valid(p) and not p.is_queued_for_deletion():p.queue_free()
