extends Node3D
# Shallow roadside details stay below the player's step, outside the solid door frames.
var rng:=RandomNumberGenerator.new()
var v
func wire(a:Vector3,b:Vector3,sag:float,r:float):
	var prev=a
	for i in range(1,17):
		var t=i/16.
		var p=a.lerp(b,t)-Vector3.UP*4.*t*(1.-t)*sag
		var vec=p-prev
		v._piece((prev+p)*.5,Vector3(r,r,vec.length()+.008),'1b1a15',Basis.looking_at(vec).get_euler())
		prev=p
func supply():
	var prev=[]
	for a in [Vector3(2.53,5.24,52.),Vector3(-2.47,5.24,39.6),Vector3(2.53,5.24,28.),Vector3(-2.71,5.24,15.5),Vector3(7.51,5.24,7.94)]:
		v._piece(a,Vector3(1.14,.07,.09),'rust')
		var ends=[]
		for i in 2:
			var top=a+Vector3(-.465+.93*i,.135,0.)
			ends.append(top)
			v._piece(top-Vector3.UP*.069,Vector3(.066,.186,.066),'39332e')
			for dy in [.011,.057]:v._piece(top-Vector3.UP*dy,Vector3(.103,.024,.103),'8f8a78')
			if prev:wire(prev[i],top,.57+.17*i,.019)
		var near=Vector3(5.,3.1,a.z-.8) if a.x>0 else Vector3(-5.,3.08,a.z+1.)
		if a.z==52.:near=Vector3(6.24,3.02,52.3)
		if a.z==39.6:near=Vector3(-5.4,3.,37.)
		if a.z==28.:near=Vector3(6.48,3.29,26.7)
		if a.z<9.:near=Vector3(10.,3.,4.4)
		wire(ends[1 if a.x>0 else 0],near,.38,.024)
		prev=ends
func drain(x:float,z:float,sign_x:float,length:int):
	var c=Vector3(x,-.024,z)
	v._piece(c,Vector3(.292,.013,length*.54),'1c211e')
	for d in [-1.,1.]:
		for i in length:
			var p=c+Vector3(.16*d,.02,(i+.5-length*.5)*.54)
			v._piece(p,Vector3(.072,.049,.53),'cement' if (i+length)%4 else 'slate',Vector3(0,rng.randf_range(-.035,.035),0))
	for i in range(-1,2):
		var p=c+Vector3(0,.036,i*.327)
		if i==0:
			for j in 8:v._piece(p+Vector3(0,0,j*.041-.144),Vector3(.34,.024,.018),'rust')
		else:v._piece(p,Vector3(.38,.053,.32),'slate')
	for n in 6:
		var p=c+Vector3(sign_x*(.37+.41*n),.017,rng.randf_range(-.043,.043))
		v._piece(p,Vector3(.394,.052,rng.randf_range(.71,.82)),'cement' if n%3 else 'slate',Vector3(.012,rng.randf_range(-.04,.04),.007))
func build(host):
	v=host;rng.seed=398105
	supply()
	drain(2.96,39.84,1.,15);drain(-3.25,20.62,-1.,12)
	# Chipped stone thresholds, short leading paths and darker damp seams.
	for row in v.addresses:
		var c=Vector3(row[0],0,row[1]+2.95)
		var n=5 if row[4] else 2
		for i in n:
			var s=c+Vector3(rng.randf_range(-.032,.032),-.007,i*.395)
			v._piece(s,Vector3(1.58 if i==0 else rng.randf_range(.9,1.21),.061,.382),'slate' if (i==0 or i==3) else 'cement',Vector3(0,rng.randf_range(-.024,.024),0))
	var stones=[]
	for count in 338:
		var center=Vector3(rng.randf_range(.5,2.95)*(-1 if count%2 else 1),0,rng.randf_range(12.8,57.3))
		for k in rng.randi_range(3,10):
			var p=center+Vector3(rng.randfn(0.,.12),0.,rng.randfn(0.,.21))
			var radius=rng.randf_range(.012,.055) * (.63 if absf(p.x)<1.5 else 1.)
			p.y=-.011 if absf(p.x)<2.15 else (-.02 if minf(absf(p.z-30.5),absf(p.z-48.5))<1.47 else -.039)
			stones.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.23,.23),rng.randf_range(-PI,PI),0.)).scaled_local(Vector3(radius,radius*.44,radius*.73)),p))
	var batch=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D;batch.use_colors=true
	var pebble=SphereMesh.new();pebble.radial_segments=6;pebble.rings=2;pebble.radius=1.;pebble.height=2.
	var mat=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.96;pebble.material=mat
	batch.mesh=pebble;batch.instance_count=stones.size()
	for i in stones.size():
		batch.set_instance_transform(i,stones[i]);batch.set_instance_color(i,Color(['60584d','776a53','42392f','39362e','7b796a'][rng.randi_range(0,4)]))
	var node=MultiMeshInstance3D.new();node.multimesh=batch;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node)
