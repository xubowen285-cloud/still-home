extends SceneTree
var errors:Array=[]
var samples:=0
var bodies:Array=[]
var minimum:=INF
func _init():call_deferred('run')
func check(ok:bool,description:String):
	if not ok:errors.append(description)
func sweep(a:Vector3,b:Vector3):
	var distance:=a.distance_to(b)
	var steps:=maxi(1,ceili(distance/.012))
	for i in range(steps+1):
		var p:=a.lerp(b,float(i)/steps)
		samples+=1
		for entry in bodies:
			var local:Vector3=entry[0]*p
			var horizontal:=Vector2(local.x,local.z)
			var gap:=INF
			if entry[1] is Vector2:
				var half:Vector2=entry[1]
				gap=horizontal.distance_to(horizontal.clamp(-half,half))
			else:gap=horizontal.length()-float(entry[1])
			minimum=minf(minimum,gap)
func run():
	var house=load('res://assets/homestead.glb').instantiate()
	root.add_child(house)
	var p=load('res://collision.gd').new()
	root.add_child(p)
	p.build(house)
	var start:=Vector3(-3.12,.081,2.035)
	for gate in [false,true]:
		p.set_gate_open(gate)
		bodies.clear()
		for body in p.get_children():
			if body.name=='Grandmother' or body.collision_layer==0:continue
			for c in body.get_children():
				if c.shape is BoxShape3D:
					var half:Vector3=c.shape.size*.5
					if c.global_position.y+half.y>.181:bodies.append([c.global_transform.affine_inverse(),Vector2(half.x,half.z)])
				elif c.shape is CylinderShape3D:bodies.append([c.global_transform.affine_inverse(),c.shape.radius])
		for target in [Vector3(-.74,0,3.28),Vector3(0,0,11.),Vector3(-2.45,.18,-1.22),Vector3(2.1,.18,-2.9),Vector3(3.2,0,2.55),Vector3(.82,0,.5),Vector3(2.45,0,.2)]:
			var tm=Time.get_ticks_usec()
			var r=p.stalk_route(start,target)
			print('gate=',gate,' to ',target,' us=',Time.get_ticks_usec()-tm,' path=',r)
			check(not r.is_empty(),'missing path')
			if r.is_empty():continue
			if target.z==11. and not gate:check(r[-1].z<7.8 and r[-1].z>7.64,'closed gate')
			elif target.z in [3.28,11.,-1.22,-2.9]:check(r[-1].distance_to(target)<.002,'reachable destination')
			var prev:=start
			for point in r:
				check(point.distance_to(prev)>.00001,'zero path segment')
				sweep(prev,point)
				prev=point
			var back=p.stalk_route(prev,start)
			check(not back.is_empty() and back[-1].distance_to(start)<.002,'return home')
			for point in back:
				sweep(prev,point)
				prev=point
		check(p.stalk_clear(Vector3(0,1.54,7.),Vector3(0,1.6,9.))==gate,'gate visibility')
		check(not p.stalk_clear(Vector3(-3.12,1.54,2.03),Vector3(-1.,1.54,2.03)),'kitchen wall')
		check(not p.stalk_clear(Vector3(1.,.34,2.6),Vector3(4.,.34,2.6)),'well base')
		check(p.stalk_clear(Vector3(1.,1.54,2.6),Vector3(4.,1.54,2.6)),'over well')
		p.stalk_set(Vector3(.4,0.,3.))
		check(p.stalk_clear(Vector3(0.,1.,3.),Vector3(1.,1.,3.)),'self ignored')
		p.stalk_set(start)
	check(minimum>=.23,'collision clearance')
	print('samples=',samples,' min_clearance_m=',minimum,' errors=',errors)
	quit(0 if errors.is_empty() else 1)
