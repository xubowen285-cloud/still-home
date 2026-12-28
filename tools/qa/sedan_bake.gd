extends SceneTree
# Bake the shapes once. Distances in metres, car local axes +Z rear, +X passenger.

const DARK='121518'
const TRIM='333537'
const STEEL='beb5a1'
const FAB='6b6054'
const VINYL=.1
const CLOTH=.3
const WOOD=.5
const METAL=.7
const BULB=.9
var parts={}
var tag='cabin'
var shapes={}
func batch():
	if not parts.has(tag):parts[tag]=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
	return parts[tag]
func emit(mesh:PrimitiveMesh,at:Vector3,key:String,kind:float,rot:Vector3,sz=Vector3.ONE,r=0.):
	var data=mesh.get_mesh_arrays();var b=batch();var start=b[0].size();var basis=Basis.from_euler(rot)
	var c=Color(key);c.a=kind
	for i in data[Mesh.ARRAY_VERTEX].size():
		var p:Vector3=data[Mesh.ARRAY_VERTEX][i];var n:Vector3=data[Mesh.ARRAY_NORMAL][i]
		if r>0.:
			var core=p.clamp(-Vector3.ONE*.125,Vector3.ONE*.125)
			n=(p-core).normalized();p=core*4.*(sz-Vector3.ONE*2.*r)+n*r
		else:p*=sz;n=(n/sz).normalized()
		b[0].append(at+basis*p);b[1].append(basis*n);b[2].append(c)
	for j in data[Mesh.ARRAY_INDEX]:b[3].append(start+j)
func box(at:Vector3,sz:Vector3,key:String,r=.0,kind=VINYL,rot=Vector3.ZERO):
	var segments=7 if r>0. else 0
	if not shapes.has(segments):
		var m=BoxMesh.new();m.size=Vector3.ONE;m.subdivide_width=segments;m.subdivide_height=segments;m.subdivide_depth=segments;shapes[segments]=m
	emit(shapes[segments],at,key,kind,rot,sz,minf(r,sz[sz.min_axis_index()]*.499))
func bar(a:Vector3,b:Vector3,r:float,key:String,kind=VINYL,tip=1.):
	var m=CylinderMesh.new();m.radial_segments=24 if r>.012 else 10;m.rings=1;m.height=a.distance_to(b);m.bottom_radius=r;m.top_radius=r*tip
	emit(m,(a+b)*.5,key,kind,Quaternion(Vector3.UP,a.direction_to(b)).get_euler())
func ring(pos,r,t,key,kind=METAL,rot=Vector3(PI*.5,0,0),scale_=Vector3.ONE):
	var m=TorusMesh.new();m.outer_radius=r+t;m.inner_radius=r-t;m.rings=48;m.ring_segments=10;emit(m,pos,key,kind,rot,scale_)
func oval(at,sz,key,kind=VINYL,rot=Vector3.ZERO):
	var m=SphereMesh.new();m.radial_segments=32;m.rings=16;emit(m,at,key,kind,rot,sz)
func face(a,b,c,d,key,kind=VINYL):
	var color=Color(key);color.a=kind;var e=batch();var i=e[0].size();var n=(c-a).cross(b-a).normalized()
	for v in [a,b,c,d]:e[0].append(v);e[1].append(n);e[2].append(color)
	for j in [0,1,2,0,2,3]:e[3].append(j+i)
func vents(x,y,z,w):
	box(Vector3(x,y,z),Vector3(w+.016,.089,.039),'595855',.015,METAL)
	box(Vector3(x,y,z+.004),Vector3(w+.012,.084,.039),'151719',.014)
	for j in 6:box(Vector3(x,y-.028+j*.011,z+.021),Vector3(w-.003,.0035,.017),'4b4c4b',0.,VINYL,Vector3(-.23,0,0))
	for j in [-1,0,1]:box(Vector3(x+j*w*.32,y,z+.02),Vector3(.003,.071,.007),TRIM)
	box(Vector3(x-.012,y+.001,z+.03),Vector3(.026,.009,.012),'736e65',.004)
func digit(p:Vector3,s:String):
	for i in 7:
		if s[i]=='0':continue
		var y=[1.,.5,-.5,-1.,-.5,.5,0.][i];var x=[0,1,1,0,-1,-1,0][i]
		box(p+Vector3(.004*x,.007*y,0),Vector3(.006,.00135,.001),'ed9c4d',0.,BULB,Vector3(0,0,PI*.5 if x else 0.))
func dash():
	box(Vector3(0,.266,0),Vector3(1.9,.18,3.1),'39332b',.08,CLOTH)
	box(Vector3(0,.696,-.95),Vector3(1.89,.486,.654),'3d3832',.147)
	box(Vector3(0,.859,-.923),Vector3(1.86,.218,.714),'323437',.099,VINYL,Vector3(.076,0,0))
	box(Vector3(0,.81,-.603),Vector3(1.75,.06,.088),'201b17',.016)
	box(Vector3(0,.811,-.596),Vector3(1.74,.047,.087),'794733',.016,WOOD)
	box(Vector3(0,.786,-.567),Vector3(1.71,.004,.021),'9b8e75',.0018,METAL)
	for side in [-1.,1.]:
		for j in 6:box(Vector3(side*.49,.973+.0012*j,-1.101-.014*j),Vector3(.423,.004,.007),DARK)
		vents(.731*side,.874,-.571,.115)
	box(Vector3(.435,.67,-.638),Vector3(.488,.22,.115),DARK,.05)
	box(Vector3(.435,.672,-.632),Vector3(.48,.211,.12),'534d43',.046)
	box(Vector3(.433,.73,-.567),Vector3(.131,.045,.021),'27231f',.01)
	box(Vector3(.436,.74,-.558),Vector3(.108,.017,.012),'877969',.006,METAL)
	# Center stack, wood bezel around the vents, cassette deck and heater.
	box(Vector3(0,.715,-.641),Vector3(.372,.49,.29),TRIM,.079)
	box(Vector3(0,.724,-.537),Vector3(.342,.42,.106),'70442e',.049,WOOD)
	box(Vector3(0,.722,-.518),Vector3(.313,.395,.08),'1c1b1a',.038)
	for x in [-.083,.083]:vents(x,.859,-.489,.118)
	box(Vector3(0,.854,-.469),Vector3(.033,.051,.011),'852a1b',.005)
	for i in 3:
		var a=i*TAU/3.;box(Vector3(.006*sin(a),.854-.006*cos(a),-.462),Vector3(.02,.001,.001),'f29e76',0.,BULB,Vector3(0,0,a))
	box(Vector3(0,.737,-.471),Vector3(.286,.115,.023),'3e3c37',.01)
	box(Vector3(0,.737,-.466),Vector3(.28,.11,.02),'191b1c',.009)
	box(Vector3(0,.769,-.456),Vector3(.158,.009,.008),'080806')
	box(Vector3(0,.734,-.455),Vector3(.157,.036,.009),'522d14',.004)
	for i in 8:box(Vector3(.033+i*.004,.725+.001*(i%4),-.449),Vector3(.002,.003+.002*(i%4),.001),'d68237',0.,BULB)
	digit(Vector3(-.041,.734,-.449),'1111011');digit(Vector3(-.026,.734,-.449),'1111111');digit(Vector3(-.005,.734,-.449),'1011111')
	box(Vector3(-.016,.727,-.449),Vector3(.002,.002,.001),'ed9c4d',0.,BULB)
	for j in 6:
		var p=Vector3(-.065+.026*j,.701,-.454);box(p,Vector3(.024,.015,.011),'484541',.003)
		box(p+Vector3(0,0,.006),Vector3(.005,.001,.001),'ba9261',0.,BULB)
	for i in [-1,1]:
		var p=Vector3(i*.108,.736,-.457);bar(p,p+Vector3.BACK*.034,.021,'282825');ring(p+Vector3.BACK*.032,.02,.0014,'968575')
		box(p+Vector3(0,.016,.035),Vector3(.002,.007,.001),'e0aa79',0.,BULB)
	for i in [-1,0,1]:
		var p=Vector3(i*.094,.616,-.479);bar(p,p+Vector3.BACK*.041,.031,'393736');ring(p+Vector3.BACK*.038,.031,.002,STEEL)
		for j in 17:
			var a=3.8-j*.278;var col='d59e67' if i!=1 else ('668999' if j<8 else 'cd553b')
			box(p+Vector3(.039*cos(a),.039*sin(a),.003),Vector3(.005,.002,.002),col,0.,BULB,Vector3(0,0,a))
		box(p+Vector3(0,0,.042),Vector3(.054,.013,.013),'555049',.006,VINYL,Vector3(0,0,1.4+i*.66))
	# Instrument binnacle and steering column.
	box(Vector3(-.37,.944,-.789),Vector3(.503,.269,.401),'26282b',.128)
	box(Vector3(-.37,.941,-.668),Vector3(.44,.22,.176),DARK,.087)
	for i in [-1,1]:
		var c=Vector3(-.367+i*.088,.951,-.587)
		bar(c,c+Vector3.BACK*.024,.083,'090f12');ring(c+Vector3.BACK*.026,.079,.0025,'a39c87')
		for j in 51:
			var a=3.96-j*.095;var wide=j%5==0
			box(c+Vector3(.067*cos(a),.067*sin(a),.025),Vector3(.011 if wide else .005,.0026 if wide else .001,.001),'d16a39' if j>42 else 'e2ce99',0.,BULB,Vector3(0,0,a))
		bar(c,c+Vector3.BACK*.034,.011,'4d4a45')
		tag='dial'+str(i);box(Vector3(.029,0,0),Vector3(.067,.003,.002),'f16732',0.,BULB);tag='cabin'
	bar(Vector3(-.363,.913,-.42),Vector3(-.363,.84,-.66),.051,DARK,VINYL,1.27)
	for x in [-1.,1.]:
		var tip=Vector3(-.363+x*.196,.921,-.472);bar(Vector3(-.363,.912,-.494),tip,.008,TRIM);bar(tip,tip+Vector3(x*.051,.005,0),.015,DARK)
	tag='wheel';ring(Vector3.ZERO,.174,.017,'241f1b',VINYL)
	for i in [-1.,1.]:
		box(Vector3(i*.105,.016,-.004),Vector3(.134,.048,.04),'2e2c2b',.018,VINYL,Vector3(0,0,i*.17))
		box(Vector3(i*.058,-.099,-.007),Vector3(.04,.125,.03),'292828',.014,VINYL,Vector3(0,0,i*.41))
		for j in 8:
			var a=j*.054-.18;box(Vector3(i*.158*cos(a),.158*sin(a),.006),Vector3(.003,.005,.003),'846e55',0.,VINYL,Vector3(0,0,a*i))
	box(Vector3.ZERO,Vector3(.168,.146,.076),'353431',.037);ring(Vector3(0,.007,.039),.019,.002,STEEL,METAL,Vector3(PI*.5,0,0),Vector3(1,1,.68))
	tag='cabin';box(Vector3(0,.449,-.031),Vector3(.213,.162,.824),'3d3a33',.063)
	box(Vector3(0,.516,-.28),Vector3(.19,.045,.238),'834b2a',.022,WOOD);ring(Vector3(0,.54,-.28),.074,.005,STEEL,METAL,Vector3.ZERO)
	for j in 7:bar(Vector3(0,.534+j*.009,-.28),Vector3(0,.551+j*.009,-.28),.075-j*.008,DARK,VINYL,.64)
	bar(Vector3(0,.574,-.28),Vector3(0,.667,-.28),.012,STEEL,METAL);oval(Vector3(0,.667,-.28),Vector3(.062,.074,.066),'2d2a28');oval(Vector3(0,.697,-.28),Vector3(.038,.009,.044),'968b73',METAL)
func upholstery():
	box(Vector3(0,1.579,.24),Vector3(1.852,.171,2.),'877e6b',.082,CLOTH)
	for side in [-1.,1.]:
		var x=side*.363
		box(Vector3(x,.852,.327),Vector3(.539,.702,.176),FAB,.087,CLOTH,Vector3(.17,0,0))
		box(Vector3(x,.521,.01),Vector3(.548,.161,.541),FAB,.079,CLOTH,Vector3(.09,0,0))
		for j in 6:
			box(Vector3(x,.693+j*.079,.187+j*.013),Vector3(.33,.094,.082),'776858',.039,CLOTH,Vector3(.17,0,0))
		for f in [-1.,1.]:
			oval(Vector3(x+f*.201,.901,.251),Vector3(.128,.591,.178),'615447',CLOTH,Vector3(.17,0,-.045*f))
			bar(Vector3(x+f*.082,1.123,.362),Vector3(x+f*.082,1.26,.385),.007,STEEL,METAL)
			bar(Vector3(x+f*.178,.7,.15),Vector3(x+f*.178,1.118,.222),.0025,'9d896b',CLOTH)
		box(Vector3(x,1.285,.345),Vector3(.294,.215,.172),'625746',.078,CLOTH,Vector3(-.15,0,0))
		box(Vector3(side*.895,.629,.014),Vector3(.177,.561,2.4),'343735',.074)
		box(Vector3(side*.815,.676,-.071),Vector3(.088,.29,.847),FAB,.042,CLOTH)
		box(Vector3(side*.81,.825,-.064),Vector3(.076,.044,.904),'6f402b',.021,WOOD)
		box(Vector3(side*.797,.668,-.027),Vector3(.147,.084,.656),'433d33',.04)
		box(Vector3(side*.768,.768,-.295),Vector3(.05,.085,.185),DARK,.024)
		box(Vector3(side*.75,.773,-.302),Vector3(.034,.027,.121),STEEL,.013,METAL,Vector3(.1,0,0))
		box(Vector3(side*.833,.911,.04),Vector3(.098,.026,2.18),DARK,.012)
		box(Vector3(side*.863,1.209,.379),Vector3(.161,.675,.166),'696352',.044,CLOTH,Vector3(0,0,side*.1))
		bar(Vector3(side*.9,.881,-1.17),Vector3(side*.794,1.534,-.566),.067,'686454',CLOTH,.85)
		bar(Vector3(side*.89,.881,-1.208),Vector3(side*.764,1.534,-.615),.043,DARK)
		box(Vector3(side*.836,1.48,.184),Vector3(.142,.13,1.612),'7a7464',.06,CLOTH)
		box(Vector3(side*.457,1.469,-.551),Vector3(.558,.165,.049),'635d51',.024,CLOTH,Vector3(.25,0,0))
		box(Vector3(side*.457,1.466,-.546),Vector3(.54,.151,.05),'786f5c',.024,CLOTH,Vector3(.25,0,0))
		box(Vector3(side*.497,1.473,-.549),Vector3(.171,.094,.066),FAB,.022,VINYL,Vector3(.25,0,0))
		bar(Vector3(side*.7,1.465,-.531),Vector3(side*.7,1.519,-.477),.011,'5f574a')
		bar(Vector3(side*.841,.902,-.621),Vector3(side*.989,1.029,-.671),.031,DARK)
		box(Vector3(side*.992,1.045,-.651),Vector3(.231,.137,.119),'222624',.056,VINYL,Vector3(0,-side*.347,0))
		for i in 2:
			var xx=side*.408;var zz=-1.174+i*.028
			bar(Vector3(xx-.321,.973,zz),Vector3(xx+.309,.981,zz),.006,DARK)
		bar(Vector3(side*.736,.964,-1.208),Vector3(side*.42,.989,-1.164),.008,TRIM)
	bar(Vector3(0,1.383,-.721),Vector3(0,1.489,-.719),.014,DARK)
	box(Vector3(0,1.38,-.687),Vector3(.284,.094,.057),DARK,.025,VINYL,Vector3(0,.165,0))
	box(Vector3(.002,1.38,-.67),Vector3(.272,.082,.032),'484a46',.015,VINYL,Vector3(0,.165,0))
	tag='tassel'
	for i in [-1.,1.]:bar(Vector3(.016*i,.041,-.039),Vector3(0,-.102,0),.001,'6a2617',CLOTH)
	for i in 3:oval(Vector3(0,-.101-i*.013,0),Vector3(.013,.015,.013),'a37536' if i==1 else '5c2014',METAL)
	for i in 4:
		var a=i*PI*.5
		ring(Vector3(.021*cos(a),-.157+.021*sin(a),0),.011,.0026,'932716',CLOTH,Vector3(PI*.5,0,a),Vector3(1,.75,.54))
		for j in 3:box(Vector3(0,-.157,.002*(j-1)),Vector3(.042-j*.008,.042-j*.008,.004),'892019' if j!=1 else 'ba8139',.001,CLOTH,Vector3(0,0,.785))
	oval(Vector3(0,-.157,.006),Vector3(.019,.019,.009),'c19049',METAL)
	box(Vector3(0,-.157,.01),Vector3(.005,.005,.001),'542e14')
	oval(Vector3(0,-.197,0),Vector3(.016,.02,.016),'912626',CLOTH)
	ring(Vector3(0,-.205,0),.006,.002,'bb8f4a',METAL,Vector3.ZERO)
	for j in 32:
		var a=j*2.4;bar(Vector3(.005*cos(a),-.205,.005*sin(a)),Vector3(.012*cos(a),-.268+.004*sin(a*6.),.012*sin(a)),.0014,'8d2514' if j%3 else 'b24722',CLOTH)
func bao():
	tag='bao';var b=batch();var rows=26;var cols=112
	for j in rows+1:
		var u=j*PI/rows;var h=.036*(1.-cos(u));var w=.051*pow(maxf(0.,sin(u)),.75)*(1.+.11*cos(u))
		for i in cols:
			var a=TAU*i/cols;var fold=pow((1.+cos(13.*a-4.*u+.3*sin(5.*a)))*.5,3.)*smoothstep(.99,2.58,u)
			var r=w*(1.-.19*fold+.02*cos(3.*a));var y=h+.006*exp(-pow((u-2.78)*6.,2.))-.004*fold
			b[0].append(Vector3(r*cos(a),maxf(0.,y),r*sin(a)));b[1].append(Vector3.ZERO);b[2].append(Color(.92-.13*fold,.85-.13*fold,.718-.11*fold,.1))
			if j>0:
				var k=j*cols+i;var l=j*cols+(i+1)%cols
				for t in [k-cols,l-cols,k,k,l-cols,l]:b[3].append(t)
	for i in range(0,b[3].size(),3):
		var a=b[3][i];var k=b[3][i+1];var c=b[3][i+2];var n=(b[0][c]-b[0][a]).cross(b[0][k]-b[0][a])
		for s in [a,k,c]:b[1][s]+=n
	for i in b[1].size():b[1][i]=b[1][i].normalized() if b[1][i].length()>1e-9 else Vector3.UP
	# Creased square of greaseproof paper under the bun.
	for i in 32:
		var p=[]
		for j in [i,i+1]:
			var a=TAU*j/32.;var f=Vector3(cos(a),0,sin(a));p.append(f*.033);p.append(f*.054/maxf(absf(f.x),absf(f.z))+Vector3.UP*(.011+.007*sin(9*a)+.004*sin(5*a)))
		face(p[0],p[1],p[3],p[2],'d0ba90' if i%2 else 'decaab',CLOTH)
func _initialize():
	dash();upholstery();bao();sedan()
	for label in parts:
		var b=parts[label];var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=b[0];arrays[Mesh.ARRAY_NORMAL]=b[1];arrays[Mesh.ARRAY_COLOR]=b[2];arrays[Mesh.ARRAY_INDEX]=b[3]
		var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		print(label,' vertices=',b[0].size(),' save=',ResourceSaver.save(mesh,'res://assets/sedan_'+label+'.res',ResourceSaver.FLAG_COMPRESS))
	quit()
# Superellipse rings describe rolled steel, window gaskets and door skins.
func body_shell(rings,key,kind):
	var b=batch();var base=b[0].size();var color=Color(key);color.a=kind;var count=104
	for j in rings.size():
		var row=rings[j]
		for i in count:
			var a=i*TAU/count;var x=sin(a);var z=-cos(a)
			var vx=row[1]*signf(x)*pow(absf(x),.32);var vz=lerpf(row[2],row[3],.5+.5*signf(z)*pow(absf(z),.32))
			b[0].append(Vector3(vx,row[0],vz));b[1].append(Vector3.ZERO);b[2].append(color)
			if j==0:continue
			var k=base+j*count+i;var l=base+j*count+(i+1)%count
			for ix in [k-count,l-count,k,k,l-count,l]:b[3].append(ix)
	for j in rings.size():
		for i in count:
			var p=base+j*count;var dx=b[0][p+(i+1)%count]-b[0][p+(i+count-1)%count];var dy=b[0][min(j+1,rings.size()-1)*count+base+i]-b[0][max(j-1,0)*count+base+i]
			b[1][p+i]=dy.cross(dx).normalized()
func sedan():
	tag='sedan';var paint='445359'
	body_shell([[.19,.69,-2.,1.97],[.248,.802,-2.089,2.06],[.338,.843,-2.16,2.13],[.445,.861,-2.171,2.137],[.633,.865,-2.16,2.115],[.708,.862,-2.144,2.107],[.775,.855,-2.041,2.06],[.809,.853,-1.932,2.034],[.858,.84,-1.62,1.99],[.903,.829,-1.325,1.819],[.918,.798,-1.296,1.526],[.925,.035,-.76,1.03]],paint,METAL)
	body_shell([[.886,.832,-1.309,1.523],[.917,.828,-1.293,1.51],[1.07,.799,-1.09,1.347],[1.249,.749,-.842,1.16],[1.376,.71,-.645,.985],[1.415,.689,-.544,.888]],'2d3639',.99)
	body_shell([[1.358,.712,-.667,1.009],[1.391,.716,-.634,.986],[1.435,.702,-.574,.924],[1.46,.669,-.474,.829],[1.483,.592,-.285,.637],[1.496,.03,.15,.21]],paint,METAL)
	for f in [-1.,1.]:
		for z in [-1.366,1.354]:
			var h=Vector3(f*.789,.333,z);ring(h,.246,.087,'181a1b',VINYL,Vector3(0,0,PI*.5))
			bar(h,h+Vector3.RIGHT*.091*f,.197,'757776',METAL);bar(h,h+Vector3.RIGHT*.093*f,.172,'141619')
			ring(h+Vector3.RIGHT*.095*f,.183,.008,STEEL,METAL,Vector3(0,0,PI*.5))
			ring(h+Vector3.RIGHT*.088*f,.241,.003,'3d3c38',VINYL,Vector3(0,0,PI*.5))
			bar(h,h+Vector3.RIGHT*.108*f,.064,'8e8a81',METAL)
			for j in 10:
				var a=j*TAU/10.;box(h+Vector3(f*.096,.112*cos(a),.112*sin(a)),Vector3(.023,.142,.035),'a19f95',.011,METAL,Vector3(a,0,0))
				if j%2==0:bar(h+Vector3(.1*f,.034*cos(a),.034*sin(a)),h+Vector3(.112*f,.034*cos(a),.034*sin(a)),.009,DARK,METAL)
			for j in 26:
				var a=j*PI/26.;var e=(j+1)*PI/26.
				bar(Vector3(.862*f,.332+.337*sin(a),z+.337*cos(a)),Vector3(.862*f,.332+.337*sin(e),z+.337*cos(e)),.012,'212626')
		for u in [[-.964,-.486,.045],[.136,.128,.052],[1.191,.774,.093]]:
			var a=Vector3(.829*f,.9,u[0]);var b=Vector3(.711*f,1.403,u[1]);var width=Vector3.BACK*u[2]
			for j in 4:
				var p=a.lerp(b,j*.25);var q=a.lerp(b,(j+1)*.25);p.x+=f*.019*sin(j*.785);q.x+=f*.019*sin((j+1)*.785)
				face(p-width,p+width,q+width,q-width,'191e20' if abs(u[0])<.2 else paint,METAL)
				bar(p+width,q+width,.009,'303639');bar(p-width,q-width,.009,'34373a')
		for z in [-.924,.14,1.016]:
			var last=Vector3(.84*f,.32,z)
			for pt in [[.869,.478],[.868,.688],[.857,.789],[.834,.898]]:
				var next=Vector3(pt[0]*f,pt[1],z);bar(last,next,.0035,DARK);last=next
		bar(Vector3(.834*f,.907,-1.012),Vector3(.834*f,.907,1.201),.012,'a5a194',METAL)
		box(Vector3(.866*f,.521,0),Vector3(.027,.039,1.983),DARK,.013)
		for z in [-.108,.844]:
			oval(Vector3(.855*f,.789,z),Vector3(.021,.064,.202),'242a29')
			box(Vector3(.88*f,.799,z),Vector3(.032,.023,.176),'989889',.011,METAL)
			for k in [-1,1]:bar(Vector3(.847*f,.794,z+k*.076),Vector3(.88*f,.799,z+k*.076),.012,STEEL,METAL)
		bar(Vector3(.824*f,.911,-.871),Vector3(.946*f,.967,-.89),.035,DARK)
		box(Vector3(.97*f,.995,-.906),Vector3(.217,.118,.138),paint,.055,METAL,Vector3(0,-.23*f,0))
		box(Vector3(.96*f,.995,-.85),Vector3(.167,.087,.033),'4e5e61',.016,.99,Vector3(0,-.23*f,0))
		box(Vector3(.551*f,.69,-2.106),Vector3(.399,.135,.116),'bcbcaf',.047,METAL,Vector3(-.24,-.28*f,0))
		box(Vector3(.731*f,.679,-2.022),Vector3(.091,.113,.102),'a14f19',.036,METAL,Vector3(0,-.43*f,0))
		box(Vector3(.592*f,.71,2.049),Vector3(.371,.141,.118),'802918',.052,METAL,Vector3(0,.38*f,0))
		bar(Vector3(.652*f,.913,-1.309),Vector3(.076*f,.955,-1.26),.009,DARK)
	for j in 6:box(Vector3(0,.588+.028*j,-2.16+j*.005),Vector3(.687,.018,.049),DARK,.008)
	box(Vector3(0,.458,-2.189),Vector3(.448,.139,.013),'2a455b',.006)
	box(Vector3(0,.706,2.124),Vector3(.447,.133,.012),'2a455b',.005)
