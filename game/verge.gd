extends Node3D
## Road shoulders in metres. Geometry only, all motion stays on the renderer.
const SOIL := -.0375
const WIND := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex(){
	vec2 p = MODEL_MATRIX[3].xz;
	float phase = dot(p,vec2(.69,.32));
	float gust = sin(TIME*1.56+phase) + .36*sin(TIME*3.65+phase*2.13);
	float bend = clamp(VERTEX.y*4.0,0.,1.);
	VERTEX.xz += vec2(.015,.006)*bend*bend*gust;
	if (INSTANCE_CUSTOM.x>.5){
		float t = fract(TIME*.064+INSTANCE_CUSTOM.y);
		float lift = smoothstep(.0,.07,t)*(1.0-smoothstep(.08,.24,t));
		VERTEX.y += lift*(.035+.055*abs(gust)) + lift*VERTEX.x*gust*.45;
		VERTEX.xz += vec2(.20,.022)*lift*gust;
	}
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .98;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
"""
var _rng:=RandomNumberGenerator.new()
var _positions:=[[],[],[],[],[],[]]
var _houses:Array=[]
var _mesh:SurfaceTool
var _index:=0

func _r(a:float,b:float)->float:
	return _rng.randf_range(a,b)

func _dir(angle:float)->Vector3:
	return Vector3(cos(angle),0.,sin(angle))

func _vertex(at:Vector3,normal:Vector3,tint:Color):
	_mesh.set_normal(normal)
	_mesh.set_color(tint)
	_mesh.add_vertex(at)
	_index+=1

func _tri(a:int,b:int,c:int):
	_mesh.add_index(a)
	_mesh.add_index(b)
	_mesh.add_index(c)

func _blade(base:Vector3,dir:Vector3,h:float,w:float,lean:float,tint:Color):
	var side:=dir.cross(Vector3.UP)*w
	var tip:=base+dir*lean+Vector3.UP*h
	var mid:=base+dir*lean*.26+Vector3.UP*h*_r(.63,.88)
	var n:=(Vector3.UP-dir*.68).normalized()
	var k:=_index
	_vertex(base-side,n,tint*.30)
	_vertex(base+side,n,tint*.49)
	_vertex(mid-side*.76,n,tint*.89)
	_vertex(mid+side*.76,n,tint)
	_vertex(tip,n,tint*1.22)
	_tri(k,k+2,k+1)
	_tri(k+1,k+2,k+3)
	_tri(k+2,k+4,k+3)

func _leaf(base:Vector3,d:Vector3,len:float,tint:Color):
	# A folded ridge, asymmetric wings and curled tip catch the lamplight.
	var w:=d.cross(Vector3.UP)*len*_r(.16,.26)
	var mid:=base+d*len*.46+Vector3.UP*.012
	var k:=_index
	_vertex(base,Vector3.UP,tint*.45)
	_vertex(mid-w-Vector3.UP*.007,(Vector3.UP-w*18.).normalized(),tint*.8)
	_vertex(mid,Vector3.UP,tint*1.24)
	_vertex(mid+w+d*.009-Vector3.UP*.005,(Vector3.UP+w*18.).normalized(),tint)
	_vertex(base+d*len+w*.36+Vector3.UP*_r(.005,.028),Vector3.UP,tint*.78)
	_tri(k,k+1,k+2)
	_tri(k,k+2,k+3)
	_tri(k+1,k+4,k+2)
	_tri(k+2,k+4,k+3)

func _sprig(kind:int)->ArrayMesh:
	_mesh=SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_index=0
	if kind>=4:
		for j in (1 if kind==5 else 4):
			var d:=_dir(_r(0.,TAU))
			var tone:=Color('8a4d24').lerp(Color('b29455'),_rng.randf()).srgb_to_linear()
			_leaf(d*_r(.0,.085)+Vector3.UP*.003,d,_r(.056,.124),tone)
	else:
		var moss:=kind==3
		var scale_h:float=[.14,.22,.32,.073][kind]
		for j in (19 if moss else 13):
			var d:=_dir(j*2.399+_r(-.26,.26))
			var root_pos:=d*_r(.002,.072)-Vector3.UP*.005
			var hue:=Color('566136').lerp(Color('af935c'),_r(.0,.32 if moss else .92)).srgb_to_linear()
			var h:=scale_h*_r(.48,1.13)
			var lean:=_r(.038,.121)
			_blade(root_pos,d,h,_r(.003,.008) if not moss else .012,lean,hue)
			if kind==2 and j%5==0:
				# Thin seed spikes on a few of the taller stalks.
				_blade(root_pos+d*lean+Vector3.UP*(h-.008),d,.058,.006,.026,Color('b6a071').srgb_to_linear())
			if moss and j%3==0:_leaf(root_pos+Vector3.UP*.009,d,.067,hue)
	return _mesh.commit()

func _clear(x:float,z:float)->bool:
	if absf(x)>41.58 or z< -4.66 or z>61.6:return false
	if absf(x)<2.38 or absf(z-30.5)<1.72 or absf(z-48.5)<1.72:return false
	if x> -5.78 and x<8.2 and z<12.94:return false
	if x> -4.88 and x< -2. and z>50.28 and z<55.86:return false
	# Allow water to show in the two shop drains and keep thresholds clear.
	if absf(x-2.96)<.36 and absf(z-39.84)<4.23:return false
	if absf(x+3.25)<.36 and absf(z-20.62)<3.43:return false
	if x>2. and x<8.6 and z>38.54 and z<40.73:return false
	if x< -2. and x> -10.3 and z>19.49 and z<21.54:return false
	if Vector2(x+3.,z-34.).length_squared()<.37:return false
	for a in _houses:
		if absf(x-a[0])<a[2]*.5+.15 and absf(z-a[1])<a[3]*.5+.15:return false
		if absf(x-a[0])<1.0 and absf(z-a[1]-3.42)<.92:return false
	return true

func _patch(x:float,z:float,along_x:bool,moss:=false):
	for j in _rng.randi_range(3,8):
		var spread:=_r(-.74,.74)
		var jitter:=_r(-.18,.18)
		var px:=x+(spread if along_x else jitter)
		var pz:=z+(jitter if along_x else spread)
		if not _clear(px,pz):continue
		var kind:=_rng.randi_range(0,2) if not moss else 3
		if _rng.randf()<.27:
			kind=5 if _rng.randf()<.19 and not moss and absf(px)>2.74 and absf(px)<40.8 else 4
		var size:=_r(.59,1.22)
		var basis:=Basis(Vector3.UP,_r(0.,TAU)).scaled(Vector3(size,size*_r(.78,1.2),size))
		_positions[kind].append(Transform3D(basis,Vector3(px,SOIL,pz)))

func build(v):
	if get_child_count()>0:return
	_rng.seed=19880723
	_houses=v.addresses
	for s:float in [-1.,1.]:
		for i in 48:_patch(s*_r(2.42,3.04),_r(13.12,60.),false)
		for road:float in [30.5,48.5]:
			for i in 48:_patch(_r(-41.2,41.2),road+s*_r(1.77,2.35),true)
		for i in 15:_patch(s*41.55,_r(-4.,60.),false,true)
	for a in _houses:
		for s:float in [-1.,1.]:
			var edge:float=a[0]+s*(a[2]*.5+.27)
			_patch(edge,a[1]+_r(-2.4,2.4),false,true)
			_patch(edge-s*.8,a[1]+a[3]*.5+.27,true,true)
	for i in 9:_patch(_r(-3.5,-2.53),_r(32.4,36.5),false)
	for z:float in [-3.8,.6,4.8,7.9]:_patch(-5.88,z,false,true)
	_houses=[]
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=WIND
	for kind in _positions.size():
		var poses:Array=_positions[kind]
		if poses.is_empty():continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=_sprig(kind)
		mm.instance_count=poses.size()
		for i in poses.size():
			mm.set_instance_transform(i,poses[i])
			mm.set_instance_custom_data(i,Color(1. if kind==5 else 0.,_rng.randf(),0.,1.))
		var patch:=MultiMeshInstance3D.new()
		patch.name='LaneVerge_%d'%kind
		patch.multimesh=mm
		patch.material_override=mat
		patch.extra_cull_margin=.36
		patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(patch)
		if '--verge-check' in OS.get_cmdline_user_args():
			print('VERGE ',kind,' count=',mm.instance_count,' triangles=',mm.instance_count*mm.mesh.surface_get_array_index_len(0)/3)
		poses.clear()
	_mesh=null
