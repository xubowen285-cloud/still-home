## Late autumn on the field boundaries. Positions are in metres in the village root.
## Attach once at the world origin, then build(collision) after the map has a solid body.
## All geometry, bark relief, seed pods and colours are local to this script.
extends Node3D

const LANDMARK := Vector3(-3.0, 0.0, 34.0)
const SEED := 23041207
var _rng := RandomNumberGenerator.new()
var _made := false
var _surface: SurfaceTool
var _next := 0
var _bark: StandardMaterial3D
var _dry: StandardMaterial3D
var _old := false
var _distant := false
var _occupied: Array[Vector2] = []

func _f(a: float, b: float) -> float:
	return _rng.randf_range(a, b)

func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))

func _material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .96
	mat.metallic_specular = .13
	return mat

func _wood_material() -> StandardMaterial3D:
	var mat := _material()
	# One tile of vertically stretched ridged bark. Native CPU synthesis only at build.
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = .087
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 4
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 5.0
	noise.domain_warp_frequency = .036
	var image := noise.get_seamless_image(256, 256)
	image.convert(Image.FORMAT_RGB8)
	var relief := image.duplicate() as Image
	relief.bump_map_to_normal_map(2.8)
	relief.generate_mipmaps(true)
	image.adjust_bcs(1.0, .57, 0.0)
	image.adjust_bcs(1.55, 1.0, 0.0)
	image.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.normal_texture = ImageTexture.create_from_image(relief)
	mat.normal_enabled = true
	mat.normal_scale = .72
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func _begin(mat: Material) -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_material(mat)
	_next = 0

func _finish(label: String) -> ArrayMesh:
	_surface.generate_tangents()
	var mesh := _surface.commit()
	mesh.resource_name = label
	_surface = null
	return mesh

func _vertex(p: Vector3, normal: Vector3, uv: Vector2, tint: Color) -> void:
	# Ease only the south-facing limbs of the marker upwards at the road edge.
	if _old and p.z < -1.47:
		var d := -1.47 - p.z
		p.z = -1.47 - .34*d/(.34+d)
		p.y += .42*d
	if _old and p.x < -1.45:
		# Leave the eaves on the west side of the lane clear.
		var d := -1.45 - p.x
		p.x = -1.45 - .65*d/(.65+d)
		p.y += .58*d
	_surface.set_normal(normal)
	_surface.set_uv(uv)
	_surface.set_color(Color(tint.r, tint.g, tint.b, 1.0))
	_surface.add_vertex(p)
	_next += 1

func _face(a: int, b: int, c: int) -> void:
	_surface.add_index(a)
	_surface.add_index(b)
	_surface.add_index(c)

func _limb(points: Array, widths: Array, sides: int, tone: Color, cut := false) -> void:
	# Parallel transported sections keep bark aligned through crooks and forks.
	var first := _next
	var u := Vector3.RIGHT
	var along := 0.0
	var phase := _f(0, TAU)
	var repeat := maxf(1., roundf(float(widths[0])*8.0))
	var axis := Vector3.UP
	var row := sides + 1
	for j in points.size():
		var p: Vector3 = points[j]
		var r: float = widths[j]
		axis = (points[mini(j+1,points.size()-1)] - points[maxi(0,j-1)]).normalized()
		if absf(axis.dot(u)) > .998:
			u = Vector3.FORWARD if absf(axis.z) < .9 else Vector3.UP
		u = (u-axis*axis.dot(u)).normalized()
		var w := axis.cross(u)
		if j > 0: along += p.distance_to(points[j-1]) * .186
		for i in row:
			var a := TAU*i/sides
			var n := u*cos(a)+w*sin(a)
			var furrow := .068*sin(3*a+phase+j*.24)+.042*sin(7*a+phase-j*.08)
			var k := _next
			_vertex(p+n*r*(1.+furrow), n, Vector2(repeat*i/sides,along), tone*(.89+furrow*1.62+.09*sin(2*a-phase)))
			if i > 0 and j > 0:
				_face(k-row-1,k,k-row)
				_face(k-row-1,k-1,k)
	if not cut:
		var last := _next-row
		for i in range(1,sides-1):_face(last,last+i+1,last+i)
	else:
		var end: Vector3 = points[-1]
		var radius: float = widths[-1]
		var c := _next
		_vertex(end,axis,Vector2(.5,.5),Color("967046").srgb_to_linear())
		for i in row:
			var a := TAU*i/sides
			var n := u*cos(a)+axis.cross(u)*sin(a)
			_vertex(end+n*radius*1.025,axis,Vector2(cos(a),sin(a))*.5+Vector2(.5,.5),Color("b59564").srgb_to_linear())
			if i>0:_face(c,c+i+1,c+i)
	assert(_next-first>=row*2)

func _blade(a: Vector3, b: Vector3, c: Vector3, cross: Vector3, color: Color, taper := .07) -> void:
	var normal := (c-a).cross(cross).normalized()
	if normal.y < 0.: normal = -normal
	normal = (normal+Vector3.UP*.58).normalized()
	var k := _next
	var steps := 4 if not _old and taper<.2 and cross.length() < .02 else 2
	var control := 2.*b-.5*(a+c)
	for j in (steps+1):
		var v := float(j)/steps
		var p := a.bezier_interpolate(a.lerp(control,.6667),c.lerp(control,.6667),c,v)
		var extent := lerpf(.58,taper,v)+.62*sin(PI*v)
		var value := .48+.52*sqrt(v)
		for s in [-1.,1.]:
			_vertex(p+cross*extent*float(s),normal,Vector2(.5+.5*float(s),v),color*value)
		if j>0:
			_face(k,k+1,k+2)
			_face(k+1,k+3,k+2)
			k+=2

func _sprig(start: Vector3, direction: Vector3, length: float, radius: float, level: int, color: Color) -> void:
	var turn := _dir(_f(0,TAU))
	var mid := start+direction*length*.49+turn*length*.086
	var tip := start+direction*length+Vector3.UP*length*.09
	var sides := 3 if level==0 or _distant else (7 if _old else 5)
	_limb([start,mid,tip],[radius,radius*.62,radius*(.11 if level==0 else .39)],sides,color)
	if level>0:
		var twist := _f(0,TAU)
		var count := 3 if _old or level>1 else 2
		for j in count:
			var d := (direction*.63+_dir(twist+j*2.46)*_f(.53,1.12)+Vector3.UP*_f(-.16,.77)).normalized()
			if d.y < -.16: d.y = -.16
			_sprig(tip if j==0 else mid.lerp(tip,.33*(j-1)), d, length*_f(.45,.74),radius*(.51 if j==0 else .32),level-1,color)
	elif not _distant and _rng.randf()<.49:
		# Late locust seed pods and isolated pairs of ochre leaflets.
		var side := _dir(_f(0,TAU))
		for j in (3 if _old else 2):
			var q := tip.lerp(mid,.13*j)
			var end := q+Vector3.DOWN*_f(.10,.25)+side*_f(-.09,.09)
			_blade(q,(q+end)*.5+side*.026,end,side.rotated(Vector3.UP,1.2)*.015,Color("a27840").srgb_to_linear()*_f(.6,1.3),.27)

func _landmark_detail() -> void:
	var brown := Color("645040").srgb_to_linear()
	# Storm-broken bough with a sliver left on the lip.
	_limb([Vector3(.08,2.26,0),Vector3(.56,2.52,-.20),Vector3(.84,2.94,-.27)],[.226,.169,.103],11,brown,true)
	_limb([Vector3(.80,2.84,-.34),Vector3(.92,3.16,-.37)],[.051,.008],5,brown)
	# A rag bound to the broken spur. Short strips in the lee, clear of both roads.
	var red := Color("9f3826").srgb_to_linear()
	_limb([Vector3(.612,2.598,-.213),Vector3(.652,2.658,-.223),Vector3(.693,2.718,-.233)],[.174,.166,.156],14,red)
	for j in 3:
		var base := Vector3(.734+j*.02,2.63,-.334)
		_blade(base,base+Vector3(.10,.0,-.08),base+Vector3(.13+.07*j,-.42-.11*j,-.13),Vector3(.025,.003,.014),red*_f(.77,1.08),.68)
	# Long raised lips of a lightning scar, bracket fungi tucked in underneath.
	for s in [-1.,1.]:
		var sign_x:=float(s)
		_limb([Vector3(-.015,.68,-.411),Vector3(.022+sign_x*.115,1.03,-.40),Vector3(-.045+sign_x*.078,1.49,-.349),Vector3(-.042,1.72,-.333)],[.016,.047,.048,.018],7,brown*1.28)
	for j in 6:
		var origin:=Vector3(.135+.045*sin(j*4.2),.57+j*.043,-.394)
		var extent:=_f(.064,.12)
		var base:=_next
		_vertex(origin,Vector3.UP,Vector2(.5,0),brown)
		for i in 9:
			var d:=_dir(-PI*i/8.)
			_vertex(origin+d*extent+Vector3.UP*.012,(Vector3.UP+d*.42).normalized(),Vector2(i/8.,1.),Color("bea476").srgb_to_linear())
			if i>0:_face(base,base+i+1,base+i)

func _tree(kind: int) -> ArrayMesh:
	_old = kind==0
	_distant = kind>=4
	_begin(_dry if _distant else _bark)
	var radius := .432 if _old else (.171 if kind==1 else .208)
	var top := 2.54 if _old else _f(2.33,3.06)
	var end := Vector3(.092,top,.052) if _old else _dir(_f(0,TAU))*.22+Vector3.UP*top
	var color := Color("77604a").srgb_to_linear() if not _distant else Color("4d453c").srgb_to_linear()
	_limb([Vector3(0,-.073,0),Vector3(.016,.38,.012),Vector3(-.028,1.42,.009),end],[radius*1.24,radius,radius*.86,radius*.79],22 if _old else (5 if _distant else 9),color)
	if not _distant:
		for i in (9 if _old else 5):
			var d := _dir(i*2.4+_f(-.16,.16))
			_limb([Vector3.UP*radius*1.48+d*radius*.54,d*radius*1.15+Vector3.UP*radius*.23,d*radius*_f(1.64,2.12)-Vector3.UP*.029],[radius*.37,radius*.255,.017],6 if _old else 4,color*.81)
	var n := 7 if _old else (4 if _distant else 5)
	var spin := _f(0.,TAU)
	var wind := _dir(spin+.41)
	var wide := kind in [0,2,4]
	for i in n:
		var d := _dir(spin+i*TAU/n+_f(-.38,.38))
		var a := end.lerp(Vector3(-.028,1.42,.009),0. if i==0 else _f(0.,.36))
		var arm := .48 if i==0 else _f(.91,1.61)
		if not _old:arm *= .88 if wide else .60
		var height := 2.38 if i==0 else _f(.59,1.82)
		var b := a+d*arm*.47+Vector3.UP*height*.42
		var c := a+d*arm+Vector3.UP*height+wind*.19
		var thickness := radius*(.64 if i==0 else .43)
		_limb([a,b,c],[thickness,thickness*.74,thickness*.44],10 if _old else 5,color)
		var lean := (d*_f(.28,.93)+wind*.27+Vector3.UP*_f(.64,1.4)).normalized()
		_sprig(c,lean,_f(1.13,1.58) if _old else _f(.82,1.27),thickness*.51,3 if _old else (1 if _distant else 2),color)
		if i==0:
			for j in 3:
				var branch := _dir(spin+2.26*j+1.3)
				var q := b.lerp(c,.23+j*.29)
				_sprig(q,(branch+Vector3.UP*.49).normalized(),1.24 if wide else .95,thickness*.31,2 if _old else 1,color)
		if _distant and i!=0:
			var q := b.lerp(c,.43)
			_sprig(q,(d.rotated(Vector3.UP,1.22)+Vector3.UP*.61).normalized(),.97,thickness*.34,1,color)
		if not _distant:
			_sprig(b.lerp(c,.3),(d.rotated(Vector3.UP,1.2)+Vector3.UP*.63).normalized(),1.32 if _old else .81,thickness*.32,2 if _old else 1,color)
			if i%2==0:_limb([b,b+d*.39+Vector3.UP*.16],[thickness*.35,.021],6,color,true)
	if _old:_landmark_detail()
	_old=false
	_distant=false
	return _finish("Locust_%d"%kind)

func _grass(kind: int) -> ArrayMesh:
	_begin(_dry)
	var reed := kind==1
	var far := kind==2
	for j in (21 if far else 14):
		var a := _f(0.,TAU)
		var d := _dir(a)
		var base := _dir(_f(0.,TAU))*_f(.03,.69 if far else .35)+Vector3.DOWN*.066
		var height := _f(.22,.51) if reed else _f(.11,.36)
		var bend := _f(.07,.31)
		var tip := base+d*bend+Vector3.UP*height
		var tone := Color("998052").srgb_to_linear().lerp(Color("6c692e").srgb_to_linear(),_rng.randf())*_f(.71,1.36)
		var width := d.cross(Vector3.UP)*_f(.005,.012)*(3. if far else 1.)
		_blade(base,base+d*bend*.24+Vector3.UP*height*.72,tip,width,tone,.21 if far else .05)
		if reed and j%4==0:
			var q := tip+Vector3.UP*.14
			_blade(base,tip,q,width*.32,tone,.42)
			_blade(q,q+Vector3.UP*.083+d*.027,q+Vector3.UP*.12+d*.093,width*1.08,Color("b6a071").srgb_to_linear(),.31)
		elif not far and j%3==0:
			# Curling fallen leaf, with the tip raised a little above the earth.
			var q:=base+Vector3.UP*.005
			_blade(q,q+d*.06+Vector3.UP*.051,q+d*.14+Vector3.UP*.007,width*2.25,Color("88582c").srgb_to_linear())
	return _finish("LateGrass_%d"%kind)

func _batch(label: String, mesh: ArrayMesh, poses: Array, reach: float, shadow: bool) -> void:
	if poses.is_empty():return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = poses.size()
	for i in poses.size():
		multi.set_instance_transform(i,poses[i])
		var tint:=_f(.74,1.02)
		multi.set_instance_color(i,Color(tint,tint*_f(.93,1.02),tint*_f(.84,1.03)))
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.multimesh = multi
	batch.visibility_range_end = reach
	batch.visibility_range_end_margin = 5. if reach>0. else 0.
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func _pose(x: float, z: float, scale_x: float, scale_y: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,_f(0,TAU)).scaled(Vector3(scale_x,scale_y,scale_x)),Vector3(x,0,z))

func _space(p: Vector2, distance: float) -> bool:
	for q in _occupied:
		if q.distance_squared_to(p)<distance*distance:return false
	return true

func build(collision) -> void:
	if _made:return
	if not is_instance_valid(collision) or not collision.has_method(&"add_village_post"):
		push_error("village_trees.build requires collision.add_village_post(x,z,radius,height)")
		return
	_made=true
	_rng.seed=SEED
	_dry=_material()
	_bark=_wood_material()
	var old:=MeshInstance3D.new()
	old.name="OldLocust_RedRag"
	old.mesh=_tree(0)
	old.position=LANDMARK
	add_child(old)
	collision.add_village_post(-3.,34.,.512,2.64)
	var trees: Array[ArrayMesh]=[_tree(1),_tree(2),_tree(3)]
	var distant: Array[ArrayMesh]=[_tree(4),_tree(5)]
	var grass: Array[ArrayMesh]=[_grass(0),_grass(1),_grass(2)]
	# Keep both road cuts empty, including crowns. Separate clumps by side for culling.
	for side in [-1,1]:
		var near_poses := [[],[],[]]
		for j in 128:
			var x := float(side)*_f(19.83,38.17)
			var z := _f(16.94,55.06)
			if (z>26. and z<35.) or (z>44. and z<53.) or not _space(Vector2(x,z),3.96):continue
			var kind := _rng.randi_range(0,2)
			var sx := _f(.72,.97)
			var sy := _f(.96,1.25)
			var t := _pose(x,z,sx,sy)
			var bounds: AABB=t*trees[kind].get_aabb()
			if bounds.position.z<14. or bounds.end.z>58. or absf(bounds.position.x)<17. or absf(bounds.end.x)>41. or absf(bounds.end.x)<17. or absf(bounds.position.x)>41.:continue
			if not _clear_roads(bounds):continue
			near_poses[kind].append(t)
			_occupied.append(Vector2(x,z))
			collision.add_village_post(x,z,(.213 if kind==0 else .251)*sx,2.23*sy)
		for k in 3:_batch("Grove_%s_%d"%[side,k],trees[k],near_poses[k],0.,true)
		for band in 3:
			var plots := [Vector2(15.2,27.75),Vector2(33.22,45.7),Vector2(51.24,56.75)]
			var area: Vector2=plots[band]
			var tufts: Array=[]
			var seeds: Array=[]
			for j in (12 if band==2 else 24):
				var center := Vector2(_f(18.3,39.7),_f(area.x,area.y))
				for i in _rng.randi_range(6,11):
					var x := float(side)*clampf(center.x+_f(-1.85,1.85),18.24,39.76)
					var z := clampf(center.y+_f(-1.36,1.36),area.x,area.y)
					var bucket: Array=seeds if i%4==0 else tufts
					bucket.append(_pose(x,z,_f(.58,1.13),_f(.61,1.19)))
			_batch("Stubble_%s_%d"%[side,band],grass[0],tufts,50.,false)
			_batch("Foxtail_%s_%d"%[side,band],grass[1],seeds,60.,false)
	# Low-cost broken horizon, all outside the walkable rectangle; no collision here.
	for edge in 4:
		var rows := [[],[]]
		var margins: Array=[]
		for i in 55:
			var x := _f(-68.,68.) if edge>1 else _f(47.,71.)*(-1. if edge==0 else 1.)
			var z := _f(-29.,85.) if edge<2 else (_f(-30.,-10.) if edge==2 else _f(67.,86.))
			if not _space(Vector2(x,z),3.34):continue
			var k:=i%2
			var t:=_pose(x,z,_f(.8,1.34),_f(.95,1.76))
			var b:AABB=t*distant[k].get_aabb()
			if not _clear_roads(b) or not (b.position.x>43. or b.end.x< -43. or b.position.z>63. or b.end.z< -6.):continue
			rows[k].append(t)
			_occupied.append(Vector2(x,z))
			for j in 3:
				var stalk := _pose(x+_f(-1.,1.),z+_f(-1.,1.),1.42,_f(1.,1.8))
				var patch: AABB=stalk*grass[2].get_aabb()
				if _clear_roads(patch) and (patch.position.x>43. or patch.end.x< -43. or patch.position.z>63. or patch.end.z< -6.):
					margins.append(stalk)
		for k in 2:_batch("Horizon_%d_%d"%[edge,k],distant[k],rows[k],0.,false)
		_batch("FieldEdge_%d"%edge,grass[2],margins,85.,false)
	_occupied.clear()

func _clear_roads(b: AABB) -> bool:
	return (b.end.z<29. or b.position.z>32.) and (b.end.z<47. or b.position.z>50.)
