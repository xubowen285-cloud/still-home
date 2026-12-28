extends Node3D
## Bus shelter at the end of the village. Finish details only, in world metres.
const P := Vector3(-3.42,0,53.)
const WALL := -4.24
const PAPER := preload('res://assets/homestead_paper.jpg')
const INK := '344b40'
const OXIDE := '823d2c'
const BOLT := '594938'
var _v
var _rng:=RandomNumberGenerator.new()
var _bolts:=[]

func _bar(a:Vector3,b:Vector3,gauge:float,key:String):
	var d:=b-a
	var pose:=Basis.looking_at(d,Vector3.UP if absf(d.normalized().y)<.99 else Vector3.RIGHT)
	_v._piece((a+b)*.5,Vector3(gauge,gauge,d.length()),key,pose.get_euler())

func _stud(p:Vector3,r:=.011,h:=.009,axis:=Vector3.RIGHT):
	_bolts.append(Transform3D(Basis(Quaternion(Vector3.UP,axis)).scaled_local(Vector3(r,h,r)),p))

func _stud_batch():
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var mesh:=CylinderMesh.new()
	mesh.height=1.
	mesh.top_radius=.90
	mesh.bottom_radius=1.
	mesh.radial_segments=8
	mesh.rings=0
	mesh.material=_v._material('rust')
	mm.mesh=mesh
	mm.instance_count=_bolts.size()
	for i in _bolts.size():mm.set_instance_transform(i,_bolts[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.name='ShelterFasteners'
	add_child(node)
	_bolts.clear()

func _roof():
	# The old roof slopes up to the street. Angle braces and laps follow that pitch.
	for d in [-1.,1.]:
		var edge:=P+Vector3(1.19*d,2.779+.073*d,0)
		_v._piece(edge,Vector3(.034,.157,5.135),'rust')
		_v._piece(edge+Vector3(.008*d,-.074,0),Vector3(.062,.014,5.14),'iron')
		for z in [-2.29,-1.16,0.,1.16,2.29]:
			_stud(edge+Vector3(.019*d,-.021,z),.012,.012,Vector3.RIGHT*d)
		var x:float=.88*d
		_v._piece(P+Vector3(x,2.674+x*.061,0),Vector3(.066,.095,4.54),'iron')
		for e in [-1.,1.]:
			var base:=P+Vector3(x,0,2.2*e)
			_v._piece(base+Vector3.UP*.112,Vector3(.121,.224,.121),'rust')
			_v._piece(base+Vector3.UP*.027,Vector3(.189,.054,.186),'iron')
			_bar(base+Vector3.UP*2.21,base+Vector3(0,2.66+x*.061,-.42*e),.046,'iron')
			_bar(base+Vector3.UP*2.225,base+Vector3(-.432*d,2.64+.03*d,0),.038,'rust')
			_stud(base+Vector3(.048,2.24,0),.018,.016)
	for z in [-2.2,0.,2.2]:
		_v._piece(P+Vector3(0,2.665,z),Vector3(2.31,.103,.087),'iron',Vector3(0,0,.061))
	# A short split drain and a clamp along the rear post.
	_stud(P+Vector3(-1.021,1.51,-2.2),.048,2.29,Vector3.UP)
	for h in [.54,1.96,2.54]:
		_v._piece(P+Vector3(-.958,h,-2.2),Vector3(.181,.034,.112),'iron')
	_bar(P+Vector3(-1.021,.37,-2.2),P+Vector3(-1.182,.20,-2.2),.079,'rust')

func _bench():
	var wood:=StandardMaterial3D.new()
	wood.albedo_texture=preload('res://assets/homestead_wood_table_worn_diff_2k.jpg')
	wood.normal_enabled=true
	wood.normal_texture=preload('res://assets/homestead_wood_table_worn_nor_gl_2k.jpg')
	wood.normal_scale=.64
	wood.roughness=.78
	wood.uv1_triplanar=true
	wood.uv1_world_triplanar=true
	wood.uv1_scale=Vector3(.88,.61,.54)
	_v.materials['bus_worn_plank']=wood
	for i in 5:
		var seat:=P+Vector3(-.617+i*.128,.476,0)
		_v._piece(seat,Vector3(.12,.032,3.441-.008*(i%2)),'bus_worn_plank')
		for z in [-1.585,-.04,1.585]:_stud(seat+Vector3(0,.016,z),.008,.005,Vector3.UP)
	for z in [-1.58,-.04,1.58]:
		_v._piece(P+Vector3(-.758,.68,z),Vector3(.044,.734,.061),'iron',Vector3(0,0,.087))
		_v._piece(P+Vector3(-.69,.391,z),Vector3(.196,.038,.063),'rust')
		_v._piece(P+Vector3(-.033,.24,z),Vector3(.029,.431,.059),'rust')
		for y in [.092,.364]:_stud(P+Vector3(-.016,y,z),.013,.011)
	for i in 3:
		var plank:=P+Vector3(-.698-i*.014,.647+i*.151,0)
		_v._piece(plank,Vector3(.044,.137,3.416),'bus_worn_plank',Vector3(0,0,.087))
		for z in [-1.58,-.04,1.58]:_stud(plank+Vector3(.023,0,z))
	for i in 11:
		var at:=P+Vector3(-.035,.4924,_rng.randf_range(-1.53,1.53))
		_v._piece(at,Vector3(.003,.001,_rng.randf_range(.021,.086)),'916d47',Vector3(0,_rng.randf_range(-.19,.19),0))

func _paper(center:Vector3,w:float,h:float,tint:Color,torn:float,tilt:float):
	# Ragged fibres and curled corners are real surface geometry, on a local 2K paper scan.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=PAPER
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.97
	st.set_material(mat)
	const COLS:=48
	const ROWS:=10
	var rip:=0.
	for i in COLS+1:
		var u:=i/float(COLS)
		rip=clampf(rip+_rng.randf_range(-.25,.25),.01,.9)
		var cut:float=torn*(.1+rip*.7+_rng.randf_range(.02,.13))
		for j in ROWS+1:
			var v:=j/float(ROWS)
			var xy:=Vector2(w*(.5-u),h*(.5-v+v*cut)).rotated(tilt)
			var curl:=.0007*sin(42.*u)+torn*.048*pow(v,6.)*pow(u,2.)
			var wear:=.98-.2*pow(v,4.)-.13*pow(absf(u*2.-1.),5.)+_rng.randf_range(-.035,.035)
			st.set_color(Color(tint.r*wear,tint.g*wear,tint.b*wear))
			st.set_normal(Vector3.RIGHT)
			st.set_uv(Vector2(u,v*(1.-cut)))
			st.add_vertex(center+Vector3(curl,xy.y,xy.x))
			if i>0 and j>0:
				var k:=i*(ROWS+1)+j
				for id in [k-ROWS-2,k-1,k,k-ROWS-2,k,k-ROWS-1]:st.add_index(id)
	var n:=MeshInstance3D.new()
	n.mesh=st.commit()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _board():
	var p:=Vector3(WALL+.023,1.737,53.19)
	_v._piece(p,Vector3(.044,1.026,1.988),'wood')
	_paper(p+Vector3.RIGHT*.026,1.922,.965,Color('efe9da'),.031,.004)
	for d in [-1.,1.]:
		_v._piece(p+Vector3(.031,.489*d,0),Vector3(.032,.046,1.981),INK)
		_v._piece(p+Vector3(.031,0,.969*d),Vector3(.032,1.021,.051),INK)
		for e in [-1.,1.]:_stud(p+Vector3(.047,.492*d,.969*e),.013,.009)
	_v._letters('乡 村 班 车 线 路 图',p+Vector3(.032,.314,0),.106,INK,PI/2)
	for y in [.193,.175,-.32]:_v._piece(p+Vector3(.029,y,0),Vector3(.003,.006,1.774),OXIDE)
	var stops:=[Vector2(.76,.062),Vector2(.5,.062),Vector2(.309,.062),Vector2(.149,-.065),Vector2(-.082,-.065),Vector2(-.267,.062),Vector2(-.518,.062),Vector2(-.763,.062)]
	var prev:=Vector3.ZERO
	for i in stops.size():
		var at:=p+Vector3(.03,stops[i].y,stops[i].x)
		if i>0:_bar(prev,at,.014,INK)
		prev=at
		_stud(at+Vector3.RIGHT*.008,.037 if i in [0,7] else .025,.006)
		_v._piece(at+Vector3(.012,0,0),Vector3(.004,.032,.032),OXIDE if i==7 else INK,Vector3(.785,0,0))
	_v._letters('始发站',p+Vector3(.032,-.084,.751),.062,INK,PI/2)
	_v._letters('终点站',p+Vector3(.032,-.084,-.751),.062,OXIDE,PI/2)
	_v._letters('上 车 买 票    请 自 备 零 钱',p+Vector3(.032,-.219,0),.048,INK,PI/2)
	_v._letters('请 按 顺 序 候 车',p+Vector3(.032,-.376,.487),.036,OXIDE,PI/2)

func _scraps():
	var p:=Vector3(WALL+.004,1.664,51.685)
	_paper(p,.574,.716,Color('bfa78d'),.78,-.07)
	_paper(p+Vector3(.006,.014,.031),.465,.552,Color('efe4c8'),.41,.035)
	_v._letters('修 车 补 胎',p+Vector3(.015,.197,.033),.066,OXIDE,PI/2)
	for j in 4:
		_v._piece(p+Vector3(.013,.118-j*.035,.06),Vector3(.002,.007,.31-.027*(j%3)),BOLT,Vector3(-.035,0,0))
	for j in 6:
		if j in [1,2,5]:continue
		_paper(p+Vector3(.009,-.132,-.162+j*.074),.066,.236,Color('eadfbe'),.48,.02*j)
	var q:=Vector3(WALL+.006,1.596,54.57)
	_paper(q,.53,.53,Color('bf6b5b'),.78,-.053)
	_paper(q+Vector3(.004,.035,.075),.301,.383,Color('dfd3b6'),.82,.16)
	for i in 8:
		var a:=q+Vector3(.012,_rng.randf_range(-.305,.297),_rng.randf_range(-.41,.349))
		_v._piece(a,Vector3(.002,.034,.071),'896b4a',Vector3(_rng.randf_range(-.6,.6),0,0))

func _sign():
	# Leave the authored lettering and exact timetable untouched.
	var at:Vector3=_v.NOTICE
	for d in [-1.,1.]:
		_v._piece(at+Vector3(.048,0,d*.391),Vector3(.018,1.431,.019),'807758')
		_v._piece(at+Vector3(.048,d*.706,0),Vector3(.018,.019,.791),'807758')
		for e in [-1.,1.]:_stud(at+Vector3(.051,d*.656,e*.342),.019,.009)
		_v._piece(at+Vector3(-.056,d*.467,0),Vector3(.037,.06,.747),'rust')
		for e in [-1.,1.]:
			var drop:=_rng.randf_range(.047,.153)
			_v._piece(at+Vector3(.046,d*.655-drop*.5,e*.342),Vector3(.002,.001+drop,.008),BOLT,Vector3(-.019,0,0))
	_v._piece(at+Vector3(0,-1.192,0),Vector3(.079,.613,.078),'rust')
	_v._piece(at+Vector3(0,-1.454,0),Vector3(.187,.076,.186),'cement')

func build(v):
	_v=v
	_rng.seed=23819
	_roof()
	_bench()
	_board()
	_scraps()
	_sign()
	_stud_batch()
	_v=null
