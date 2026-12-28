extends Node3D
## Insert once, before Village._flush(). All objects sit on the four rear shelves.
const INK := '252421'
const PAPER := 'dcc798'
const RED := 'a33322'
const GOLD := 'd19d42'
const GREEN := '31524a'
const TIN := 'a8a495'
var _batches := {}
var _v

func _round(p:Vector3,r:float,h:float,key:String,kind:='can',rot:=Vector3.ZERO):
	if not _batches.has(kind):_batches[kind]=[]
	var basis:=Basis.from_euler(rot).scaled_local(Vector3(r,h,r))
	_batches[kind].append([Transform3D(basis,p),Color(key)])

func _flush():
	for kind in _batches:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		if kind in ['rubber','rim']:
			var tire:=TorusMesh.new()
			tire.rings=32
			tire.ring_segments=10
			tire.outer_radius=1.
			tire.inner_radius=.74 if kind=='rubber' else .93
			mm.mesh=tire
		else:
			var mesh:=CylinderMesh.new()
			mesh.bottom_radius=1.
			mesh.top_radius=.46 if kind=='neck' else 1.
			mesh.height=1.
			mesh.radial_segments=16
			mesh.rings=0
			mm.mesh=mesh
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=.29 if kind in ['glass','neck'] else .85 if kind=='rubber' else .54
		mat.metallic=.55 if kind in ['rim','metal'] else 0.
		mm.mesh.material=mat
		mm.instance_count=_batches[kind].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,_batches[kind][i][0])
			mm.set_instance_color(i,_batches[kind][i][1])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.visibility_range_end=21.
		node.visibility_range_end_margin=1.5
		add_child(node)
	_batches.clear()

func _tin(p:Vector3,r:float,h:float,tone:String):
	_round(p+Vector3.UP*h*.5,r,h,tone)
	for y in [.005,h-.005]:_round(p+Vector3.UP*y,r+.003,.011,TIN,'metal')
	_round(p+Vector3.UP*h*.63,r+.001,h*.22,PAPER)
	_round(p+Vector3.UP*h*.31,r+.001,.009,GOLD)

func _bottle(p:Vector3,tone:String,band:String):
	_round(p+Vector3.UP*.096,.048,.192,tone,'glass')
	_round(p+Vector3.UP*.214,.048,.044,tone,'neck')
	_round(p+Vector3.UP*.263,.022,.056,tone,'glass')
	_round(p+Vector3.UP*.298,.025,.026,RED if band==PAPER else GOLD,'metal')
	_round(p+Vector3.UP*.107,.049,.115,band)
	_round(p+Vector3.UP*.144,.0496,.012,GOLD)
	_round(p+Vector3.UP*.062,.0496,.007,RED)

func _boxset(p:Vector3,n:int,tone:String):
	for j in n:
		var a:=p+Vector3(j*.162,0,.009*sin(j*2.))
		_v._piece(a+Vector3.UP*.11,Vector3(.151,.22,.122),tone)
		_v._piece(a+Vector3.UP*.219,Vector3(.156,.014,.127),PAPER)
		_v._piece(a+Vector3(0,.135,.062),Vector3(.12,.07,.004),PAPER)
		_v._piece(a+Vector3(0,.057,.062),Vector3(.149,.014,.004),GOLD)
		_v._piece(a+Vector3(0,.135,.065),Vector3(.05,.044,.003),RED,Vector3(0,0,.785))

func _shelf(c:Vector3,width:float):
	for i in 6:
		var x:float=(width-.65)*(i/5.-.5)
		_v._piece(c+Vector3(x,1.13,-2.44),Vector3(.067,2.26,.088),'wood')
		for j in 4:
			var a:=c+Vector3(x,.36+j*.52,-2.23)
			_v._piece(a,Vector3(.045,.045,.418),'iron')
			_v._piece(a+Vector3(0,-.095,-.052),Vector3(.026,.027,.32),'iron',Vector3(-.64,0,0))

func _store(c:Vector3):
	_shelf(c,8.)
	for i in 4:
		var p:=c+Vector3(0,.4505+i*.52,-2.17)
		for j in 5:
			var a:=p+Vector3((j-2)*1.47-.53,0,0)
			var style:int=[[2,1,0,2,1],[1,2,0,0,1],[0,0,1,2,0],[2,1,2,1,2]][i][j]
			var tone:String=[RED,GREEN,'714130','395469','985c2c'][(j+i*2)%5]
			if style==0:
				for k in 9:
					if (k+i+j*3)%8==0:continue
					var at:=a+Vector3(.119*k,0,.023*sin(k+i))
					_bottle(at,'392516' if j%2 else '243729',PAPER if j%2 else RED)
					if k==2 or k==6:_v._letters('醋' if j%2 else '酒',at+Vector3(0,.107,.051),.046,'672515' if j%2 else 'ffe4a9')
			elif style==1:
				for k in 7:
					var at:=a+Vector3(k*.155,0,.012*cos(k*4.))
					_tin(at,.069,.155,tone)
					if k<3 or k+j==7:_tin(at+Vector3.UP*.157,.069,.155,tone)
			else:
				_boxset(a,3+j%3,tone)
				_tin(a+Vector3(1.,0,-.012),.107,.301,'896842')
			if i==2:
				_v._piece(a+Vector3(.46,-.033,.172),Vector3(.26,.079,.009),PAPER)
				_v._letters(['白 酒','米 醋','罐 头','茶 叶','白 酒'][j],a+Vector3(.46,-.032,.178),.048,'542c1f')

func _wheel(at:Vector3,r:float):
	var rot:=Vector3(PI/2,0,0)
	_round(at,r,r*1.25,'242120','rubber',rot)
	_round(at,r*.79,r*1.5,TIN,'rim',rot)
	_round(at,.026,.086,'736c5c','metal',rot)
	for j in 12:
		var angle:=j*PI/12.
		_v._piece(at,Vector3(.005,r*1.5,.005),TIN,Vector3(0,0,angle))
		for sign_x in [-1.,1.]:
			var edge:=Vector3(-sin(angle),cos(angle),0)*r*.985*float(sign_x)
			_v._piece(at+edge,Vector3(.021,.008,.045),'322f29',Vector3(0,.3,angle))

func _garage(c:Vector3):
	_shelf(c,9.)
	for i in 4:
		var p:=c+Vector3(0,.4505+i*.52,-2.2)
		for j in 5:
			var a:=p+Vector3((j-2)*1.66,0,0)
			match (j+2*i)%5:
				0:
					for k in 3:_wheel(a+Vector3((k-1)*.46,.209,0),.209)
				1:
					for k in 4:
						var at:=a+Vector3((k-1.5)*.285,0,0)
						_tin(at,.115,.291,RED if i%2 else GREEN)
						_round(at+Vector3(-.055,.305,0),.029,.029,INK)
						_v._letters('机油',at+Vector3(0,.184,.119),.038,'462319')
				2:
					for k in 5:
						var at:=a+Vector3((k-2)*.217,.226,-.227)
						var length:=.15+k*.025
						_v._piece(at,Vector3(.023,length,.014),TIN)
						_round(at+Vector3.DOWN*length*.5,.041,.066,TIN,'rim',Vector3(PI/2,0,0))
						_v._piece(at+Vector3.UP*length*.5,Vector3(.076,.029,.016),TIN)
						for d in [-1.,1.]:_v._piece(at+Vector3(.033*d,length*.5+.021,0),Vector3(.022,.051,.017),TIN,Vector3(0,0,-.21*d))
						_round(at+Vector3(0,length*.5+.022,-.05),.009,.139,'695746','metal',Vector3(PI/2,0,0))
				3:
					for k in 3:
						var at:=a+Vector3((k-1)*.41,0,0)
						for y in 3:_round(at+Vector3.UP*(.047+.095*y),.182,.34,INK,'rubber')
				_:
					for k in 2:
						var at:=a+Vector3((k-.5)*.6,0,0)
						_v._piece(at+Vector3.UP*.104,Vector3(.495,.208,.27),'64372c')
						_v._piece(at+Vector3.UP*.18,Vector3(.503,.022,.277),'iron')
						_v._piece(at+Vector3.UP*.276,Vector3(.18,.022,.024),INK)
						for d in [-1.,1.]:
							_v._piece(at+Vector3(.083*d,.239,0),Vector3(.017,.071,.017),TIN)
							_v._piece(at+Vector3(.14*d,.157,.141),Vector3(.036,.071,.014),TIN)
	for x in [-1.15,1.15]:_wheel(c+Vector3(x,2.71,-2.39),.318)
	_v._piece(c+Vector3(0,2.71,-2.455),Vector3(1.47,.294,.076),'395259')
	_v._letters('补 胎   换 油',c+Vector3(0,2.71,-2.41),.167,'e4d5b0')

func build(v):
	_v=v
	_store(Vector3(7.5,0,36.))
	_garage(Vector3(-9.,0,17.))
	if v.g.get('shop_shock'):v.g.shop_shock.setup(v,self)
	_flush()
	_v=null
