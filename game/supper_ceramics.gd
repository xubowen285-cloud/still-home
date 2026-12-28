extends RefCounted
# Cross-section of a single footed rice bowl. The last sections turn back
# over the lip into the hollow interior. Normals blend along the profile.
const PROFILE:=[Vector2(.0001,.005),Vector2(.023,.005),Vector2(.024,.001),Vector2(.025,0),Vector2(.028,0),Vector2(.029,.006),Vector2(.03,.009),Vector2(.043,.015),Vector2(.055,.026),Vector2(.064,.041),Vector2(.070,.057),Vector2(.072,.062),Vector2(.0715,.0635),Vector2(.070,.064),Vector2(.068,.063),Vector2(.066,.057),Vector2(.059,.042),Vector2(.051,.03),Vector2(.039,.02),Vector2(.024,.014),Vector2(.0001,.014)]
const PORCELAIN:="""
shader_type spatial;
render_mode cull_disabled;
float ink(float d,float width){return 1.-smoothstep(width-.002,width+.002,abs(d));}
void fragment(){
 float a=UV.x*6.283185;
 float h=UV.y+.0025*sin(a*8.)+.0016*cos(a*21.);
 float stripe=ink(h-.944,.018)+ink(h-.884,.008)+ink(h-.24,.014)+ink(h-.205,.007);
 vec2 q=vec2(fract(UV.x*10.)-.5,h-.563-.052*sin(a*10.));
 vec2 flower=q*vec2(1.,1.45);
 float petals=length(flower)-.169-.054*sin(5.*atan(flower.y,flower.x)+.3);
 float leaf=length(vec2((abs(q.x)-.35)*.62,(q.y-.074*cos(q.x*16.))*1.72));
 float pattern=.84*(1.-smoothstep(-.015,.015,petals))+.62*ink(petals,.012)+.69*(1.-smoothstep(.058,.09,leaf));
 pattern*=smoothstep(.032,.052,length(flower));
 float dye=clamp(stripe+pattern*(.78+.16*sin(32.*h+2.*sin(40.*a))),0.,1.);
 ALBEDO=mix(vec3(.81,.807,.718),vec3(.018,.056,.144),dye)*(.64+.36*smoothstep(.05,.86,h));
 ROUGHNESS=.29+.08*dye;
 SPECULAR=.37;
}
"""
static func ceramic():
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(1,PROFILE.size()):
		for i in 64:
			for n in [0,1,2,2,1,3]:
				var k:=j-1+(1 if n>1 else 0)
				var u:float=(i+int(n)%2)/64.
				var v:Vector2=PROFILE[k]
				var tangent:Vector2=(PROFILE[mini(PROFILE.size()-1,k+1)]-PROFILE[maxi(0,k-1)]).normalized()
				var radial:=Vector3(cos(u*TAU),0,sin(u*TAU))
				st.set_normal(radial*tangent.y-Vector3.UP*tangent.x)
				st.set_uv(Vector2(u,v.y/.064))
				st.add_vertex(radial*v.x+Vector3.UP*v.y)
	st.index()
	var mesh:=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=PORCELAIN
	mesh.surface_set_material(0,mat)
	return mesh

static func add_vessel(parent,mesh):
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	parent.add_child(node)
	return node

static func serve(room):
	var glaze=ceramic()
	var rnd:RandomNumberGenerator=room.random
	var ball:=SphereMesh.new()
	ball.rings=3
	ball.radial_segments=7
	for bowl in [room.rice,room.mine]:
		room.table.add_child(bowl)
		add_vessel(bowl,glaze)
		var base=room.oval(bowl,Vector3.UP*.055,Vector3(.130,.038,.130),'d5c9a9')
		base.material_override.roughness=.68
		var grains:=SurfaceTool.new()
		grains.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 535:
			var a:=i*2.39996+rnd.randf_range(-.03,.03)
			var r:=.064*sqrt(i/535.)
			var y:=.055+.019*sqrt(1.-pow(r/.065,2.))+rnd.randf_range(-.0004,.0013)
			var at:=Vector3(r*cos(a),y,r*sin(a))
			var euler:=Vector3(.24*sin(17.*a),rnd.randf()*TAU,.43*cos(7.*a))
			room.granny._batch(grains,ball,at,euler,Vector3(.0067,.0031,.0033),Color('fff6d8').darkened(.11*rnd.randf()))
		room.granny._finish_batch(grains,bowl)
	# A low glazed saucer, with wilted greens in an oily dressing.
	var side=room.greens
	room.table.add_child(side)
	side.position=Vector3(.318,0,-.05)
	add_vessel(side,glaze).scale=Vector3(1.37,.47,1.37)
	var oil=room.tube(side,Vector3.UP*.017,.071,.002,'62491f')
	oil.material_override.roughness=.16
	var leaves:=SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stalk:=CylinderMesh.new()
	stalk.height=1.
	stalk.top_radius=.35
	stalk.bottom_radius=.5
	stalk.radial_segments=7
	for i in 24:
		var a:=i*2.4
		var r:=.0126*sqrt(i)
		var at:=Vector3(r*cos(a),.035-r*.201,r*sin(a))
		var rot:=Vector3(rnd.randf_range(-.29,.29),a+1.6,rnd.randf_range(-.37,.37))
		var leaf:Color=[Color('41501c'),Color('637229'),Color('3f5015'),Color('768338')][i%4]
		for j in 3:
			var offset:=Basis.from_euler(rot)*Vector3((j-1)*.007,.002*sin(i+j),j*.002)
			room.granny._batch(leaves,ball,at+offset,rot+Vector3(.14*j,j*.21-.21,.35*j),Vector3(.013,.009,.041+.006*sin(i)),leaf)
		room.granny._batch(leaves,stalk,at+Basis.from_euler(rot)*Vector3(0,.001,-.016),Vector3(1.57+rot.x,rot.y,0),Vector3(.005,.037,.006),leaf.lightened(.19))
		if i%3==0:room.granny._batch(leaves,ball,at+Vector3.UP*.008,rot,Vector3(.006,.004,.011),Color('aa3320'))
	room.granny._finish_batch(leaves,side)
	var bite:=SurfaceTool.new()
	bite.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tofu:=BoxMesh.new()
	tofu.subdivide_width=3
	tofu.subdivide_depth=3
	tofu.subdivide_height=3
	room.granny._batch(bite,tofu,Vector3.ZERO,Vector3(.26,.44,-.12),Vector3(.022,.016,.023),Color('bf7944'))
	room.granny._batch(bite,stalk,Vector3(.002,.008,-.002),Vector3(1.27,.44,.21),Vector3(.004,.009,.005),Color('6e903d'))
	room.granny._finish_batch(bite,room.picked)
