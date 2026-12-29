# Runtime wardrobe for the first chapter. All measurements are in bind-space metres.
# Mesh resources in the imported scene remain untouched, including the portrait rig.
extends RefCounted

const TRIMMINGS := ["Braid ","Interlocked bight","Cloth knot","Lower binding","Shoulder piping","Collar ","Linen undercollar","Quilt hem","Slant fastening","Hand-rolled placket","Slanted inset pocket","Narrow welt","Sleeve seam","Rolled cuff","Cuff "]

static func fit(actor: Node3D) -> void:
	if actor.find_child("Work apron",true,false): return
	var base := actor.find_child("Cotton jacket",true,false) as MeshInstance3D
	if not base or base.mesh.surface_get_array_len(0)!=6570:
		push_warning("Costume topology changed; keeping the imported wardrobe.")
		return
	var cotton := _fabric(false)
	var linen := _fabric(true)
	var sk := actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	for item in actor.find_children("*", "MeshInstance3D", true, false):
		var piece := item as MeshInstance3D
		var label := String(piece.name)
		for trim in TRIMMINGS:
			if label.begins_with(trim):
				piece.visible = false
				break
		if label == "Cotton jacket":
			var a := piece.mesh.surface_get_arrays(0)
			var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var rings := PackedInt32Array()
			rings.resize(90 * 72)
			for i in pts.size():
				var row := clampi(roundi((1.0-uv[i].y)*89.0/2.28),0,89)
				var col := posmod(roundi(uv[i].x*72.0/3.75),72)
				rings[row*72+col] = i
				var p := pts[i]
				var chest := smoothstep(0.86,1.1,p.y)*(1.0-smoothstep(1.22,1.29,p.y))
				var side := smoothstep(.035,.142,absf(p.x))
				p.x *= 1.0-.083*chest-.037*smoothstep(.83,.95,p.y)
				p.z -= .125*chest*(p.z-.038)
				p.y -= .012*side*smoothstep(1.149,1.245,p.y)
				# Roll down the tall collar and taper it into the existing neck.
				var neck := smoothstep(79.0,89.0,float(row))
				p.y -= neck*(.011+.005*cos(TAU*col/72.0))
				p.x *= 1.0-.17*neck
				p.z = lerpf(p.z,.095+(p.z-.095)*.77,neck)
				pts[i]=p
			a[Mesh.ARRAY_VERTEX] = pts
			_install(piece,a,cotton)
			_apron(piece,a,rings,linen)
		elif label.begins_with("Quilted sleeve") or label.begins_with("Sleeve lining"):
			var suffix := ".R" if label.ends_with("_R") else ".L"
			var wrist := sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
			var elbow := sk.get_bone_global_rest(sk.find_bone("forearm"+suffix)).origin
			var top := sk.get_bone_global_rest(sk.find_bone("arm"+suffix)).origin
			var a := piece.mesh.surface_get_arrays(0)
			var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var lining := label.begins_with("Sleeve lining")
			var seam := PackedVector3Array()
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			if lining:
				# Match the lining edge to the sleeve, replacing the rim formerly
				# concealed by rolled cuffs. Both meshes use forty angular segments.
				var sleeve := actor.find_child(label.replace("Sleeve lining","Quilted sleeve"),true,false) as MeshInstance3D
				if sleeve:
					var outer := sleeve.mesh.surface_get_arrays(0)
					var tex: PackedVector2Array = outer[Mesh.ARRAY_TEX_UV]
					seam.resize(41)
					for j in tex.size():
						if tex[j].y>.999:
							seam[clampi(roundi(tex[j].x*40./1.34),0,40)] = outer[0][j]
			for i in pts.size():
				var p := pts[i]
				var center := wrist.lerp(elbow,(p.y-wrist.y)/(elbow.y-wrist.y)) if p.y<elbow.y else elbow.lerp(top,(p.y-elbow.y)/(top.y-elbow.y))
				var shoulder := smoothstep(1.081,1.236,p.y)
				var roll := 1.0-smoothstep(wrist.y+.035,wrist.y+.115,p.y)
				var factor := .898-.013*roll
				if lining: factor = .847
				p = center+(p-center)*factor
				p.x -= signf(wrist.x)*shoulder*.014
				p.y -= shoulder*.012
				if lining and uv[i].y < .001 and not seam.is_empty():
					var edge := seam[clampi(roundi(uv[i].x*40.),0,40)]
					if p.distance_to(edge)<.009: p=edge
				pts[i] = p
			a[Mesh.ARRAY_VERTEX] = pts
			_install(piece,a,cotton)
	preload('res://remake28b/workcloth.gd').fit(actor)

static func _install(part: MeshInstance3D, arrays: Array, cloth: Material) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,cloth)
	part.mesh = mesh
	part.material_override = cloth

# Sample the jacket's original rings to keep the apron bound to exactly the
# same skeleton and joint weights, even while bending over the worktop.
static func _apron(part: MeshInstance3D, a: Array, rings: PackedInt32Array, cloth: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	# Body, waist band and two separate neck tapes.
	for panel in range(4):
		var wide := [44,72,4,4][panel] as int
		var rows := [103,5,64,64][panel] as int
		for j in range(rows+1):
			var t := float(j)/rows
			var r := [-35+j,30+j,68+j,68+j][panel] as int
			var strap_angle := 0.0
			if panel>=2:
				# Walk each tape across the shoulder crest and down to the waistband.
				r = 68+j if j<=13 else 81-(j-13)
				if j<=13:
					strap_angle=5.66+9.34*pow(float(j)/13.0,2.35)
				else:
					strap_angle=15.+12.15*(1.0-exp(-float(j-13)*.18))+1.2*t
			var span := 16.0-9.0*smoothstep(31.0,58.0,float(r))
			for k in range(wide+1):
				var u := float(k)/wide
				var x := 2.0*u-1.0
				var c := x*span
				if panel == 1: c = x*36.0
				if panel >= 2: c = (1.0 if panel==2 else -1.0)*(strap_angle+x*(1.15+.61*smoothstep(74.,82.,r)))
				var q := maxi(0,r)*72
				var i := rings[q+posmod(floori(c),72)]
				var h := rings[q+posmod(floori(c)+1,72)]
				var v := p[i].lerp(p[h],c-floorf(c))
				var drape := clampf(-float(r)/35.0,0.0,1.0)
				var out := Vector3(sin(c*TAU/72.0),0.0,cos(c*TAU/72.0))
				var fold := .004*sin(29.0*x+.42*sin(10.0*t))+.0017*sin(55.0*x+4.6*t)
				var lift := .007+(fold+.004)*(1.0-smoothstep(24.0,36.0,r))
				if panel==1: lift=.003+.009*(1.0-smoothstep(15.8,19.1,absf(c)))
				if panel>=2: lift=.004
				v+=out*lift
				if panel>=2: v.y+=.005*smoothstep(74.,81.,r)
				v.y-=drape*(.213+.008*sin(4.2*x)+.008*cos(7.5*x))
				v.z+=drape*(.037+.011*sin(14.0*x+.33))
				v.x*=1.0+.034*drape
				st.set_uv(Vector2(u,t))
				st.set_color(Color(float(panel)/4.0,0.0,0.0))
				var source := i if c-floorf(c)<.5 else h
				st.set_bones(bones.slice(source*4,source*4+4))
				st.set_weights(weights.slice(source*4,source*4+4))
				st.add_vertex(v)
				if j>0 and k>0:
					var b := first+j*(wide+1)+k
					for index in [b-wide-2,b-1,b,b,b-wide-1,b-wide-2]:st.add_index(index)
		first += (rows+1)*(wide+1)
	st.generate_normals()
	var apron := MeshInstance3D.new()
	apron.name="Work apron"
	apron.mesh=st.commit()
	apron.material_override=cloth
	apron.skin=part.skin
	apron.skeleton=part.skeleton
	part.get_parent().add_child(apron)

static func _fabric(apron: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform bool apron = false;
float hash(vec2 p) {
	vec3 k=fract(vec3(p.x,p.y,p.x)*vec3(.1031,.1030,.0973));
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
float noise(vec2 p) {
	vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),f.x),f.y);
}
void fragment() {
	bool bib=apron && COLOR.r<.08;
	vec2 uv=apron?UV*vec2(2.,3.):UV;
	float q=noise(uv*6.)*.55+noise(uv*19.)*.3+noise(uv*55.)*.15;
	float fiber = noise(uv*vec2(320.,700.))+.48*noise(uv*vec2(90.,640.));
	vec3 dye=apron?vec3(.158,.135,.107):vec3(.055,.077,.091);
	float fade=.78+.35*q+.105*(fiber-.7);
	if (bib) {
		float edge=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)*1.75);
		fade*=.76+.24*smoothstep(.009,.013,edge);
		fade+=.13*(1.-smoothstep(.001,.003,abs(edge-.016)));
		float dust=noise(uv*5.+2.)*.73+noise(uv*23.)*.27;
		fade*=1.-.32*smoothstep(.58,.76,dust)*(1.-smoothstep(.21,.64,UV.y));
		vec2 pocket=abs(UV-vec2(.48,.45))-vec2(.196,.103);
		float seam=max(pocket.x,pocket.y*1.6);
		fade*=1.-.095*(1.-smoothstep(-.003,.002,seam));
		fade*=1.-.26*(1.-smoothstep(.001,.006,abs(seam)));
		fade+=.14*(1.-smoothstep(.001,.003,abs(seam+.012)));
	} else if (apron) {
		fade*=.76;
	} else {
		fade*=.77+.23*smoothstep(.026,.044,1.-UV.y);
		fade*=1.-.21*smoothstep(1.229,1.25,-UV.y);
	}
	ALBEDO=dye*fade;
	ROUGHNESS=.935;
	SPECULAR=.23;
}
"""
	var material := ShaderMaterial.new()
	material.shader=shader
	material.set_shader_parameter("apron",apron)
	return material




