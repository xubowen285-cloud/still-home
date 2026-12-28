extends Node3D
# North counter, pegs and west wall, in the exported homestead's metre coordinates.
# Bake the little objects into a single coloured surface. The lamp uses
# separate surfaces to keep the bulb and shade out of the point light shadow.
var st := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var cursor := 0
const IRON=Color('42372b')
const ROPE=Color('aa8758')
const RIM=Color('254859')
const CREAM=Color('d2c3a0')
const WOOD=Color('72462b')
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

func build(_house:Node):
	rng.seed=19880715
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_counter()
	_rack()
	_braid(Vector3(-3.924,1.939,1.238),false)
	_braid(Vector3(-4.7,1.939,1.238),true)
	_sieve(Vector3(-4.854,1.715,1.94))
	_switch()
	st.generate_normals()
	var model=MeshInstance3D.new()
	model.name='灶间旧物'
	model.mesh=st.commit()
	st=null
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
varying vec3 local;
void vertex(){ local=VERTEX; }
float hash(vec2 p){
    vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float grime(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
    vec2 p=local.xy+local.z*vec2(.61,-.38);
    float dust=grime(p*66.)*.39+grime(p*vec2(28.,13.))*.41+grime(p*390.)*.2;
    float streak=grime(p*vec2(4.,261.));
    float age=mix(.85,1.1,dust)-.34*(1.-smoothstep(.18,.39,dust));
    if(UV.y>.5) age*=mix(.47,1.32,streak);
    ALBEDO=COLOR.rgb*age;
    ROUGHNESS=clamp(UV.x+.19*(.6-dust),.19,1.);
    SPECULAR=.35;
}
"""
	var material=ShaderMaterial.new()
	material.shader=shader
	model.material_override=material
	add_child(model)
	_lamp(material)

func _fixture(label:String,material:Material):
	st.generate_normals()
	var part=MeshInstance3D.new()
	part.name=label
	part.mesh=st.commit()
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.material_override=material
	add_child(part)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	cursor=0

func _lamp(material:ShaderMaterial):
	var p=Vector3(-3.86,2.21,2.84)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	cursor=0
	_path([Vector3(-3.86,2.42,1.121),Vector3(-3.86,2.501,1.131),Vector3(-3.86,2.504,1.553),Vector3(-3.85,2.493,2.07),p+.295*UP],[.007],Color('564332'))
	for z in [1.243,1.552,2.363]:
		_box(Vector3(-3.854,2.505,z),Vector3(.031,.023,.016),IRON)
	_pot(p,[[.261,.018],[.273,.033],[.28,.034],[.286,.051],[.311,.053]],Color('553626'))
	_path([p+.111*UP,p+.188*UP+.004*X,p+.283*UP],[.005],Color('322b23'),9)
	_pot(p,[[.046,.019],[.059,.027],[.085,.025],[.089,.027],[.108,.023],[.12,.014]],Color('493625'),.49)
	for i in 4:
		var h=.091+i*.004
		_pot(p,[[h,.0245],[h+.002,.0245]],IRON)
	var enamel=Color('24534c')
	_pot(p,[[.019,.16],[.023,.165],[.03,.165],[.034,.157],[.041,.124],[.064,.086],[.077,.054],[.078,.028]],enamel,.29,false)
	_fixture('墨绿搪瓷罩',material)
	# Constant axis for the folded white underside of the spun metal shade.
	var rows=[[.024,.073],[.05,.073],[.083,.06],[.12,.037],[.156,.029],[.161,.018]]
	for j in rows.size():
		var ring=cursor
		for i in 48:
			var a=TAU*i/48
			_point(p+UP*rows[j][1]+(X*cos(a)+Z*sin(a))*rows[j][0],CREAM,.41)
			if j:
				var k=ring+(i+1)%48
				_quad(ring+i-48,k-48,k,ring+i)
	var inside=StandardMaterial3D.new()
	inside.albedo_color=Color('c9ac80')
	inside.emission_enabled=true
	inside.emission=Color('f9ba70')
	inside.emission_energy_multiplier=.43
	inside.roughness=.68
	inside.cull_mode=BaseMaterial3D.CULL_DISABLED
	_fixture('米白灯罩内壁',inside)
	_pot(p,[[-.033,.002],[-.031,.012],[-.025,.021],[-.017,.027],[-.006,.031],[.004,.031],[.015,.028],[.028,.021],[.038,.016],[.051,.015]],CREAM)
	var glass=StandardMaterial3D.new()
	glass.emission_enabled=true
	glass.emission=Color('ffce8d')
	glass.emission_energy_multiplier=7.
	_fixture('钨丝泡',glass)
	st=null

func _point(p:Vector3,c:Color,r:float):
	st.set_uv(Vector2(absf(r),1 if r<0 else 0))
	st.set_color(c.srgb_to_linear())
	st.add_vertex(p)
	cursor+=1

func _quad(a:int,b:int,c:int,d:int):
	for i in [a,b,c,a,c,d]:st.add_index(i)

func _box(p:Vector3,size:Vector3,col:Color,r:=.84):
	for axis in [X,UP,Z]:
		var u:Vector3=Z if axis==X else X
		var v=u.cross(axis)*size*.5
		u=u*size*.5
		for k in [-1,1]:
			var o:Vector3=p+axis*size*.5*k
			var start=cursor
			for t in [-u-v*k,u-v*k,u+v*k,-u+v*k]:_point(o+t,col*rng.randf_range(.84,1.),r)
			_quad(start,start+1,start+2,start+3)

func _path(pts:Array,rs:Array,col:Color,n:=8,r:=.82,wobble:=.0,caps:=true):
	var u:=X
	var original=cursor
	for j in pts.size():
		var tangent:Vector3=(pts[mini(j+1,pts.size()-1)]-pts[maxi(j-1,0)]).normalized()
		if absf(tangent.dot(u))>.98:u=Z if absf(tangent.z)<.9 else UP
		var v:=u.cross(tangent).normalized()
		u=tangent.cross(v)
		var ring=cursor
		for i in n:
			var a=TAU*i/n
			var radius:float=rs[mini(j,rs.size()-1)]*(1.+wobble*(sin(5*a+.4*j)*.66+rng.randf_range(-.45,.45)))
			_point(pts[j]+radius*(cos(a)*u+sin(a)*v),col*rng.randf_range(1.-wobble,1.),r)
			if j>0:
				var next=ring+(i+1)%n
				_quad(ring+i-n,next-n,next,ring+i)
	if not caps:return
	for i in range(1,n-1):
		for idx in [original,original+i+1,original+i,cursor-n,cursor-n+i,cursor-n+i+1]:st.add_index(idx)

func _line(a:Vector3,b:Vector3,r:float,col:Color,n:=6):
	_path([a,b],[r],col,n)

func _pot(p:Vector3,profile:Array,c:Color,r:=.32,caps:=true):
	var pts=[];var rs=[]
	for row in profile:
		pts.append(p+UP*row[0]);rs.append(row[1])
	_path(pts,rs,c,24,r,.0,caps)

func _counter():
	_box(Vector3(-3.11,1.09,1.106),Vector3(1.402,.473,.014),Color('595545'))
	for j in 3:
		for i in 9:
			var p=Vector3(-3.73+.155*i,.935+j*.155,1.117+rng.randf_range(-.001,.001))
			var c=Color('ada892')*rng.randf_range(.72,.97)
			if i==3 and j==1:c=Color('879388')
			_box(p,Vector3(.152,.152,.014),c,.49)
			_box(p+.007*Z,Vector3(.147,.147,.002),c*1.08,.39)
			if rng.randf()<.29:
				var b=p-.074*X+.074*UP+.0085*Z
				_path([b,b+Vector3(.018,-.037,0),b+Vector3(.031,-.041,0),b+Vector3(.054,-.083,0)],[.0016,.0012,.0008,.00035],IRON,4)

func _rack():
	_box(Vector3(-3.11,1.874,1.206),Vector3(1.266,.033,.205),WOOD,-.83)
	_box(Vector3(-3.11,1.897,1.3),Vector3(1.26,.017,.014),WOOD,-.84)
	for x in [-3.614,-2.599]:
		var b=Vector3(x,1.85,1.124)
		_box(b-.089*UP,Vector3(.033,.195,.017),IRON)
		_line(b-.167*UP,b+.182*Z,.012,IRON)
		for h in [.04,.153]:_line(b-h*UP,b-h*UP+.013*Z,.006,Color('997251'))
	for i in 3:
		var p=Vector3([-3.64,-3.538,-3.43][i],1.891,1.204+rng.randf_range(-.04,.04))
		var c:Color=[Color('37311c'),Color('263d30'),Color('44261c')][i]
		var h:float=[.233,.281,.218][i]
		_pot(p,[[0,.031],[.008,.039],[h*.57,.039],[h*.66,.037],[h*.77,.016],[h,.014]],c,.2)
		_pot(p,[[h-.007,.017],[h+.014,.017]],Color('944329') if i!=1 else CREAM)
		_pot(p,[[.028,.0394],[.119,.0394]],Color('ad783c') if i!=1 else CREAM,.65)
		for y in [.042,.108]:_pot(p,[[y,.0398],[y+.004,.0398]],Color('81261d'))
	for i in 2:
		var p=Vector3(-2.92+.257*i,1.892,1.21)
		for j in range(2+i):
			var b=p+.025*j*UP+.002*j*X
			_pot(b,[[0,.041],[.01,.044],[.015,.054],[.037,.078],[.075,.088],[.078,.082],[.044,.075],[.025,.05],[.021,.001]],CREAM)
			_pot(b,[[.071,.088],[.077,.089],[.079,.082]],RIM)
	var hook=Vector3(-2.524,1.868,1.29)
	_line(hook,hook+.068*Z+.006*UP,.005,IRON)
	var hub=hook+.051*Z-.119*UP
	_path([hub+.078*UP,hub+.114*UP,hub+.134*UP+.021*X,hub+.117*UP+.041*X,hub+.075*UP+.04*X],[.005],RIM)
	_pot(hub,[[0,.048],[.008,.055],[.09,.055]],CREAM)
	_pot(hub,[[.086,.055],[.091,.057],[.093,.05],[.09,.001]],RIM)
	_pot(hub,[[.019,.056],[.022,.056]],RIM)

func _braid(p:Vector3,garlic:bool):
	var step=.033 if garlic else .0147
	var count=12 if garlic else 30
	_path([p+.013*Z-.07*UP,p+.019*UP,p-.083*UP,p-UP*(step*count+.032)+.017*Z],[.004,.004,.012,.005],ROPE)
	for i in count:
		var angle=2.4*i
		var dir=Vector3(cos(angle),0.,sin(angle))
		var knot=p-UP*(.063+i*step)+.022*Z
		var b=knot+dir*rng.randf_range(.029,.053)-UP*.027
		_line(knot,b,.004,ROPE)
		if garlic:
			_path([b,b-.018*UP,b-.044*UP,b-.056*UP,b-.061*UP],[.008,.029,.034,.027,.012],CREAM*rng.randf_range(.72,1.),15,.75,.21)
			for j in 4:_line(b-.058*UP,b-UP*.071+Vector3(rng.randf_range(-.013,.013),0,rng.randf_range(-.014,.014)),.0015,ROPE,4)
		else:
			var length=rng.randf_range(.088,.142)
			var d=dir.rotated(UP,rng.randf_range(-1.,1.))
			_path([b,b-.013*UP+.009*dir,b-.045*UP+.024*dir,b-length*.79*UP+.039*d,b-length*UP+.053*d],[.006,.017,.014,.009,.001],Color('b3321c')*rng.randf_range(.62,1.16),9,.51,.23)

func _sieve(p:Vector3):
	var cane=Color('bc8644')
	_line(p-.022*X+.206*UP,p+.11*X+.22*UP,.007,IRON)
	for i in 2:
		var pts=[]
		for j in 49:pts.append(p+X*i*.025+(.201+.012*i)*(cos(j*TAU/48)*Z+sin(j*TAU/48)*UP))
		_path(pts,[.009],cane*.77,7)
	for k in range(-21,22):
		var t=.0093*k
		var edge=sqrt(.201*.201-t*t)
		for a in [Z,UP]:
			var b=UP if a==Z else Z
			var o=p+t*a+X*(.006 if a==Z else -.001)
			_line(o-edge*b,o+edge*b,.004,cane*rng.randf_range(.53,1.),5)

func _switch():
	var p=Vector3(-2.301,1.553,1.126)
	_box(p,Vector3(.087,.094,.044),Color('9f8f6d'))
	_box(p+.025*Z,Vector3(.069,.076,.017),CREAM)
	_box(p+.037*Z,Vector3(.03,.049,.016),Color('887758'))
	_path([p+.042*UP,p+.17*UP,p+.51*UP-.008*X,p+.827*UP,p+.861*UP-.025*X,Vector3(-3.18,2.406,1.123),Vector3(-3.86,2.42,1.121)],[.008],Color('514433'))
	for y in [.167,.487,.774]:_box(p+y*UP,Vector3(.036,.013,.022),Color('887961'))
