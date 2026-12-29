# First-chapter wardrobe pass. Use the fitted jacket and apron UV charts so the
# grain, seams, oil and creases move with each skin, even during the hand-off.
extends RefCounted

const CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D linen : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int garment;

float rnd(vec2 x) {
    vec3 p=fract(vec3(x.xyx)*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float field(vec2 p){
    vec2 a=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(rnd(a),rnd(a+vec2(1,0)),f.x),mix(rnd(a+vec2(0,1)),rnd(a+vec2(1)),f.x),f.y);
}
float rim(float d,float width){
    float blur=max(fwidth(d)*.6,.00016);
    return 1.-smoothstep(width-blur,width+blur,abs(d));
}
float seam_thread(float d,float run){
    float pitch=run*155.;
    float dash=mix(.5+.5*sin(6.28318*pitch),.5,smoothstep(.18,.56,fwidth(pitch)));
    return rim(d,.00064)*(.2+.8*dash);
}
// Screen-space gradient of cloth relief in metres; no tangent assumption for
// mirrored straps or the auto-generated tangent frame on the apron.
vec3 emboss(vec3 n, vec3 pos,float height){
    vec3 dx=dFdx(pos),dy=dFdy(pos);
    vec3 u=cross(dy,n),v=cross(n,dx);
    float det=dot(dx,u);
    vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(abs(det),1e-9);
    return normalize(n-slope/max(1.,length(slope)*1.6));
}
void fragment(){
    bool apron=garment==2;
    bool sleeve=garment==1;
    bool bib=apron && COLOR.r<.1;
    bool belt=apron && COLOR.r>.1 && COLOR.r<.4;
    vec2 m=UV*vec2(.237,.24);
    if(sleeve) m=UV*vec2(.19,.247);
    if(apron) m=UV*(bib?vec2(.44,.63):(belt?vec2(.91,.029):vec2(.028,.41)));
    vec2 q=m+vec2(.45,2.71);
    float soft=field(q*12.);
    float blotch=field(q*29.);
    float stipple=field(q*92.);
    float speck=field(q*238.);
    float wear=.43*soft+.29*blotch+.18*stipple+.10*speck;
    vec2 cloth_uv=m*1.24;
    float grain=texture(linen,cloth_uv).r;
    vec2 nap=texture(fibers,cloth_uv).rg*2.-1.;
    float fuzz=texture(linen,m*2.4+vec2(.25,.7)).r;
    float brightness=.96+.73*(wear-.5)+.82*(grain-.77)+.28*(fuzz-.77);
    float h=.00053*(stipple-.5)+.00017*(speck-.5);
    float oil=0.;
    float edge=0.;
    float topstitch=0.;
    vec3 colour=apron?vec3(.176,.124,.082):vec3(.063,.094,.118);
    if(bib){
        // The cloth hangs freely below the belt; gathered creases fan out
        // from the two corners and collect fine ash at the pocket opening.
        float y=m.y;
        float x=m.x-.212;
        float pinch=abs(x+.018*sin(y*16.));
        float pleat=sin(x*101.+1.55*sin(y*14.)+.72*blotch+2.4*soft);
        float pull=sin(139.*(y+.44*pinch)+1.4*sin(x*37.)+soft*4.);
        float fan=smoothstep(.33,.57,y)*smoothstep(.03,.17,pinch);
        float fold=mix(pleat,pull,.79*fan);
        h+=.00153*fold+.0008*sin(52.*x+4.*soft);
        brightness+=.092*fold;
        edge=min(min(m.x,.44-m.x),min(y,.63-y));
        topstitch=seam_thread(edge-.006,m.x+y)+seam_thread(edge-.010,m.x+y)*.53;
        vec2 pocket=vec2(x-.006,y-.274+.003*cos(x*39.)+.023*x);
        vec2 d=abs(pocket)-vec2(.093,.063);
        float seam=min(max(d.x,d.y),0.)+length(max(d,vec2(0.)));
        float inside=1.-smoothstep(-.002,.001,seam);
        float opening=smoothstep(.054,.060,pocket.y)*inside;
        h+=inside*.002+.0019*opening;
        brightness+=.085*inside-.27*rim(seam,.002)+.23*opening;
        topstitch+=seam_thread(seam+.005,pocket.x+pocket.y);
        float rub=length(vec2(x*.65,y-.34));
        float worn=1.-smoothstep(.05,.26,rub);
        float drip=field(vec2(68.*x,41.*y)+3.1*blotch);
        float stain=.29*blotch+.27*soft+.20*drip+.16*stipple+.08*speck;
        oil=smoothstep(.53,.76,stain)*(.31+.69*worn);
        oil+=.42*smoothstep(.74,.86,drip+.18*(speck-.5))*worn;
        float flour=smoothstep(.53,.79,wear+.1*(stipple-.5))*(1.-smoothstep(.04,.14,abs(x+.087+.4*(y-.42))))*worn;
        colour=mix(colour,vec3(.37,.301,.226),flour*.64);
        brightness-=.21*rim(y-.383,.012);
    }else if(apron){
        edge=belt?min(m.y,.029-m.y):min(m.x,.028-m.x);
        topstitch=seam_thread(edge-.0035,m.x+m.y);
        h+=.00046*sin(edge*510.+soft*2.);
        brightness*=.79+.15*sin(edge*376.+blotch*.8);
    }else if(sleeve){
        float angle=UV.x*4.689;
        float y=m.y;
        float elbow=1.-smoothstep(.022,.128,abs(y-.041));
        float cuff=smoothstep(.116,.22,y);
        float taper=smoothstep(.006,.034,.247-y);
        float fold=.68*sin(159.*y+4.6*sin(angle+.7)+2.9*soft)+.32*sin(247.*y-3.*sin(angle*2.)+blotch*1.7);
        float pull=sin(78.*y+sin(angle)*2.+5.*soft);
        float bunch=taper*(.33+.78*elbow+.63*cuff);
        h+=.00205*fold*bunch+.0015*pull;
        brightness+=.113*fold*bunch+.084*pull;
        edge=.247-y;
        float turn=rim(edge-.016,.015);
        topstitch=seam_thread(edge-.006,m.x)+seam_thread(edge-.026,m.x);
        h+=.00145*turn;
        brightness+=.083*turn-.31*rim(edge-.032,.0019);
        oil=smoothstep(.45,.75,wear)*(.23+.59*cuff);
        brightness-=.12*smoothstep(-.072,-.054,-y-.17);
    }else if(garment==0){
        float y=m.y;
        float a=UV.x*1.675516;
        float hem=.24-y;
        float neck=y+.3072;
        float placket=min(m.x,.88875-m.x);
        float gather=1.-smoothstep(.02,.13,abs(y-.057));
        float fold=.68*sin(140.*y+3.*sin(a*3.+.3)+4.*soft)+.32*cos(97.*y-3.8*blotch+sin(a)*6.);
        h+=fold*(.0013+.001*gather)+.00081*sin(13.*a+2.*soft);
        brightness+=.11*fold+.07*sin(13.*a+2.*soft);
        edge=min(neck,hem);
        float facing=rim(placket,.029);
        float collar=1.-smoothstep(.037,.04,neck);
        h+=.00184*facing+.00135*collar;
        brightness+=.075*facing-.15*collar-.27*rim(neck-.04,.002);
        topstitch=seam_thread(edge-.007,m.x)+seam_thread(placket-.024,y);
        // Slightly chalky dark buttons, dim under the chin.
        float idx=clamp(round((neck-.059)/.066),0.,1.);
        vec2 b=vec2(placket*.58,neck-.059-.066*idx);
        float button=rim(length(b),.0056);
        h+=.002*button;
        colour=mix(colour,vec3(.026,.029,.026),button);
        brightness+=.45*rim(length(b)-.0043,.0007);
        brightness-=.16*rim(y-.04,.019);
    }else{
        edge=.025;
        brightness*=.56;
    }
    float binding=rim(edge-.003,.003);
    brightness+=.45*topstitch+.11*binding-.23*rim(edge-.008,.0012);
    h+=.00021*topstitch+.00075*binding;
    vec3 n=emboss(NORMAL,VERTEX,h);
    NORMAL=normalize(n+.79*(TANGENT*nap.x+BINORMAL*nap.y));
    ALBEDO=colour*clamp(brightness,.32,1.72)*mix(vec3(1.),vec3(.34,.29,.245),clamp(oil,0.,1.));
    ROUGHNESS=clamp(.88+.12*(soft-.5)-.17*oil,.64,.98);
    SPECULAR=.19;
}
"""

static func fit(actor: Node3D) -> void:
	var apron := actor.find_child('Work apron',true,false) as MeshInstance3D
	if not apron or apron.has_meta('workcloth'):return
	var shader := Shader.new()
	shader.code=CLOTH
	var materials:Array[ShaderMaterial]=[]
	for index in 4:
		var cloth := ShaderMaterial.new()
		cloth.shader=shader
		cloth.set_shader_parameter('garment',index)
		cloth.set_shader_parameter('linen',preload('res://remake28b/assets/homestead_rough_linen_arm_2k.jpg'))
		cloth.set_shader_parameter('fibers',preload('res://remake28b/assets/homestead_rough_linen_nor_gl_2k.jpg'))
		materials.append(cloth)
	for piece in actor.find_children('*','MeshInstance3D',true,false):
		var label:=String(piece.name)
		if piece==apron:piece.material_override=materials[2]
		elif label=='Cotton jacket':piece.material_override=materials[0]
		elif label.begins_with('Quilted sleeve'):
			_shape_sleeve(piece)
			piece.material_override=materials[1]
		elif label.begins_with('Sleeve lining'):piece.material_override=materials[3]
	apron.set_meta('workcloth',true)


# Rebuild only the exterior of each original sleeve. The open wrist ring is
# pinned to the lining. Use the source UVs as indices (import order varies).
static func _shape_sleeve(piece:MeshInstance3D) -> void:
	var a:=piece.mesh.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	if p.size()!=41*62:return
	var rings:=PackedInt32Array()
	rings.resize(p.size())
	rings.fill(-1)
	for i in p.size():
		var k:=roundi(uv[i].x*40./1.34)
		var row:=roundi((1.-uv[i].y)*61./1.64)
		if k<0 or k>40 or row<0 or row>61:return
		rings[row*41+k]=i
	if rings.has(-1):return
	var side:=signf(p[0].x)
	for j in range(1,60):
		var r:=float(j)
		var shoulder:=smoothstep(43.,57.,r)*(1.-smoothstep(57.,60.,r))
		var elbow:=1.-smoothstep(3.,16.,absf(30.-r))
		var cuff:=smoothstep(0.,1.,r)*(1.-smoothstep(4.,5.,r))
		for k in 41:
			var i:=rings[j*41+k]
			var phase:=float(k)*TAU/40.
			var out:=Vector3(cos(phase),0.,-sin(phase))
			var swell:=.0027*cuff-.00125*(1.-smoothstep(0.,1.8,absf(5.-r)))
			var crease:=sin(.88*r+2.75*sin(phase)+.8*side)*.0018+.0008*cos(5.*phase+.49*r)
			var outer:=maxf(out.x*side,0.)
			# Bring the armhole up toward the shoulder instead of exposing a
			# hard step where the jacket and upper arm meet in the bind pose.
			p[i]+=out*(swell+crease*elbow+.0035*shoulder*outer)
			p[i].y+=.009*outer*shoulder+.0013*sin(3.*phase+side)*cuff
	for j in range(1,61):
		for k in 41:
			var i:=rings[j*41+k]
			var du:=p[rings[j*41+(k+1)%40]]-p[rings[j*41+(k+39)%40]]
			var dv:=p[rings[(j+1)*41+k]]-p[rings[(j-1)*41+k]]
			var n:=du.cross(dv).normalized()
			if n.dot(normals[i])<0.:n=-n
			normals[i]=normals[i].lerp(n,.84).normalized()
	a[Mesh.ARRAY_VERTEX]=p
	a[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,piece.mesh.surface_get_material(0))
	piece.mesh=mesh
