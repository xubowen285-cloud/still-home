extends Node3D
# World-space dust. Each volume samples an ellipsoid of light, with a gentle
# cross-draught. The mesh holds the grain positions, only the shader animates.
const MOTES := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform vec3 center;
uniform vec3 radius;
uniform vec3 breeze;
uniform float amount;
uniform float clock;
varying float strength;
varying float soft;
void vertex(){
    vec4 r=INSTANCE_CUSTOM;
    vec3 p=MODEL_MATRIX[3].xyz;
    float a=r.x*6.2832;
    float t=clock*(.33+r.y*.52)+a;
    vec3 drift=vec3(sin(t*0.57+2.0*r.z)+.3*sin(1.37*t),cos(.46*t+a)+.38*sin(1.04*t),.8*cos(.68*t-3.0*r.z));
    p+=drift*breeze;
    vec3 rel=(p-center)/radius;
    float weight=exp(-1.75*dot(rel,rel));
    vec4 local=VIEW_MATRIX*vec4(p,1.0);
    float d=-local.z;
    float flutter=.72+.28*sin(a+1.7*t+sin(t));
    soft=1.0-smoothstep(.42,1.45,d);
    float size=mix(.0012,.0056,r.z*r.z)+soft*.004;
    size=max(size,.0021*d);
    strength=amount*flutter*(.2+.8*r.w)*(.094+1.13*weight);
    strength*=smoothstep(.18,.62,d)*(1.0-smoothstep(3.1,7.9,d))*(1.0-.68*soft);
    local.xy+=VERTEX.xy*size*vec2(.84,1.0);
    POSITION=PROJECTION_MATRIX*local;
}
void fragment(){
    vec2 q=UV*2.0-1.0;
    float f=dot(q,q);
    float profile=exp(-f*mix(5.4,2.9,soft))*(1.0-smoothstep(.72,1.0,f));
    ALBEDO=tint;
    ALPHA=clamp(profile*strength,0.,.74);
}
"""
var mats:Array[ShaderMaterial]=[]
var shader:=Shader.new()
var rng:=RandomNumberGenerator.new()
var clock:=0.0
func _ready():
	rng.seed=20081116
	shader.code=MOTES
	cloud(Vector3(-1.1,1.85,9.9),Vector3(2.7,1.7,1.33),550,'ffd49a',.84,true)
	cloud(Vector3(.43,1.61,4.58),Vector3(2.7,1.54,3.17),880,'a0bdce',.54,true)
	cloud(Vector3(.0,1.63,.62),Vector3(1.09,1.36,1.22),420,'ffda9b',.91)
	cloud(Vector3(0,1.63,-2.94),Vector3(1.65,1.17,1.85),660,'efcd9f',.84)
	cloud(Vector3(2.12,1.69,-1.99),Vector3(.87,1.03,2.3),300,'94bac8',.64)
	cloud(Vector3(-2.77,1.5,2.38),Vector3(1.16,1.08,1.18),370,'ffd497',.85)
	cloud(Vector3(-2.21,1.66,3.32),Vector3(1.12,1.18,.85),250,'bad3ca',.56)

func cloud(c:Vector3,sz:Vector3,n:int,tint:String,strength:float,outside:=false):
	var quad:=QuadMesh.new()
	quad.size=Vector2(2,2)
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter('tint',Color(tint))
	mat.set_shader_parameter('amount',strength)
	mat.set_shader_parameter('radius',sz)
	mat.set_shader_parameter('center',c)
	mat.set_shader_parameter('breeze',Vector3(.34,.13,.2) if outside else Vector3(.117,.087,.099))
	mats.append(mat)
	quad.material=mat
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=n
	for i in n:
		var offset=Vector3(rng.randf(),rng.randf(),rng.randf())*2.-Vector3.ONE
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,sz*offset))
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var cluster:=MultiMeshInstance3D.new()
	cluster.position=c
	cluster.multimesh=mm
	cluster.custom_aabb=AABB(-sz,sz*2).grow(.6)
	cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cluster)

func _process(dt):
	clock+=dt
	for mat in mats:mat.set_shader_parameter('clock',clock)
