extends SceneTree
## Run via tools/launch.ps1 '村路碰撞/routes' '--headless --fixed-fps 60 --script ../tools/qa/cover_routes.gd'
var physics := preload("res://collision.gd").new()
var house: Node3D
var player := CharacterBody3D.new()
var checks := 0
var failures := 0
var elapsed := PackedFloat64Array()

class TestSound:
	var last := ""
	func play(id:String,_level:float,_at:Vector3):
		last=id

func _initialize():
	_run.call_deferred()

func check(ok:bool, label:String):
	checks+=1
	if not ok:failures+=1
	print('OK ' if ok else 'FAIL ',label)

func walk(x:float,z:float,blocked:=false):
	var target:=Vector3(x,0,z)
	var stalls:=0
	for i in 600:
		await physics_frame
		var last:=player.position
		var delta:Vector3=target-last
		delta.y=0.
		if delta.length()<.037:break
		player.velocity=delta.normalized()*2.4+Vector3.DOWN
		player.move_and_slide()
		stalls=stalls+1 if player.position.distance_to(last)<.002 else 0
		if stalls>=8:break
	var dist:=Vector2(x-player.position.x,z-player.position.z).length()
	check((dist>.08 and stalls>=8) if blocked else dist<.06 and absf(player.position.y)<.24,'capsule %s to %.2f,%.2f actual %s'%['blocked' if blocked else 'walk',x,z,player.position])

func route(a:Vector3,b:Vector3,label:String):
	var t:=Time.get_ticks_usec()
	var path:=physics.stalk_route(a,b)
	var ms:=(Time.get_ticks_usec()-t)*.001
	elapsed.append(ms)
	var clear:=true
	var prev:=a
	var length:=0.
	for p in path:
		if not physics._stalk_map._clear(Vector2(prev.x,prev.z),Vector2(p.x,p.z)):clear=false
		length+=prev.distance_to(p)
		prev=p
	check(prev.distance_to(b)<.05 and clear,'%s %.2f m %.3f ms grid %s path %s'%[label,length,ms,physics._stalk_map.grid.region.size,path])

func _run():
	house=load('res://assets/homestead.glb').instantiate()
	root.add_child(house)
	root.add_child(physics)
	physics.build(house)
	var village=load('res://village.gd').new()
	root.add_child(village)
	village.build(self)
	print('Village colliders ',physics.get_node('Village').get_child_count())
	var shape:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.height=1.70
	capsule.radius=.23
	shape.shape=capsule
	shape.position.y=.85
	player.add_child(shape)
	player.floor_snap_length=.25
	player.floor_constant_speed=true
	root.add_child(player)
	await physics_frame
	var mesh:Mesh=house.find_child('C01_Boundary',true,false).mesh
	var cuts:=0
	var sides:=0
	for surface in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(surface)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for i in range(0,ids.size(),3):
			var a:=points[ids[i]]
			var b:=points[ids[i+1]]
			var c:=points[ids[i+2]]
			if minf(a.x,minf(b.x,c.x))<4.9:continue
			if minf(a.z,minf(b.z,c.z))<1.899 and maxf(a.z,maxf(b.z,c.z))>.601:cuts+=1
			if absf(a.z-.6)<.001 or absf(a.z-1.9)<.001:sides+=1
	check(cuts==0 and sides>=4,'visible east wall gap crossing=%d cut triangles=%d'%[cuts,sides])
	for prop in ['F023_SplitFuel','H023_CottonDivider','P03_BambooLadder','D04_Persimmon']:
		var item:=house.find_child(prop,true,false) as MeshInstance3D
		check(item!=null and item.visible,'%s %s'%[prop,(item.global_transform*item.get_aabb()) if item else 'missing'])
	var secret=load('res://secret_call.gd').new()
	secret.g={'physics':physics,'body':player,'calling':false,'answered':false,'testing':false,'sound':TestSound.new()}
	for test in [[Vector3(.05,.18,-1.14),Vector3(2.44,.18,-.67),Vector3(1.97,.18,-2.55),'curtain'],[Vector3(.05,0,5.27),Vector3(-2.93,0,6.83),Vector3(-.44,0,6.97),'fuel']]:
		player.position=test[1]
		secret.feet=test[0]
		secret.facing=secret._flat(player.position-secret.feet).normalized()
		secret.crouch=false
		check(secret.visible_player()==(test[3]=='fuel'),test[3]+' standing')
		secret.crouch=true
		check(not secret.visible_player(),test[3]+' crouched hidden')
		physics.set_cover_active(false)
		check(secret.visible_player() and not physics._covers.visible,test[3]+' other chapter')
		physics.set_cover_active(true)
		check(not secret.visible_player() and physics._covers.visible,test[3]+' restored')
		secret.mode='chase'
		secret.alert=true
		secret.lost=0.
		secret.sight=secret.feet+Vector3.BACK*.3
		for i in 26:secret._sense(1./60.)
		check(secret.mode=='lost' and secret.sight==secret.lead and secret.lead!=player.position,test[3]+' lost at previous sight')
		secret.mode='home'
		secret.alert=false
		secret.feet=test[2]
		secret.facing=secret._flat(player.position-secret.feet).normalized()
		check(secret.visible_player(),test[3]+' side reveal')
		route(test[0],test[1],test[3]+' detour')
	check(physics.stalk_clear(Vector3(4.3,1.4,1.25),Vector3(6.3,1.4,1.25)),'east gap LOS')
	for z in [.44,2.51]:check(not physics.stalk_clear(Vector3(4.34,1.4,z),Vector3(6.3,1.4,z)),'adjacent wall LOS '+str(z))
	var court:=Vector3(0,0,3.25)
	var lane:=Vector3(6.08,0,1.25)
	route(court,lane,'east closed main gate exit')
	route(lane,court,'east closed main gate entry')
	route(Vector3(-3.12,.08,2.03),Vector3(0,0,9.5),'kitchen around gate')
	route(Vector3(0,0,55),Vector3(-3.12,.08,2.03),'station to kitchen via east')
	physics.set_gate_open(true)
	route(Vector3(-3.12,.08,2.03),Vector3(0,0,9.5),'kitchen open gate')
	route(Vector3(0,0,55),Vector3(-3.12,.08,2.03),'station to kitchen')
	route(Vector3(-35,0,2),Vector3(33,0,55),'cross village')
	route(Vector3(-6.2,0,2.9),Vector3(-6.2,0,3.6),'west lane stays level')
	route(Vector3(0,0,39.8),Vector3(7.5,0,36.5),'inside shop')
	check(not physics.stalk_clear(Vector3(-18.,1.,8.89),Vector3(-17.,1.,8.89)),'post blocks LOS')
	check(physics.stalk_clear(Vector3(-18.,1.,9.12),Vector3(-17.,1.,9.12)),'post offset clear')
	player.position=Vector3(-2.88,0,11.69)
	secret.feet=Vector3(-2.88,0,9.32)
	secret.facing=Vector3.BACK
	secret.crouch=false
	check(secret.visible_player(),'trough standing')
	secret.crouch=true
	check(not secret.visible_player(),'trough crouched')
	secret.feet=Vector3(-.95,0,11.63)
	secret.facing=Vector3.LEFT
	check(secret.visible_player(),'trough side reveal')
	physics.set_gate_open(false)
	player.position=Vector3(1.,.20,-.77)
	await walk(2.2,-.77,true)
	player.position=Vector3(-1.45,.03,6.)
	await walk(-2.4,6.,true)
	player.position=Vector3(-2.88,.03,9.32)
	await walk(-2.88,11.69,true)
	player.position=Vector3(0,.03,3.86)
	await walk(4.20,3.86)
	await walk(4.20,1.25)
	await walk(6.08,1.25)
	await walk(4.20,1.25)
	await walk(4.20,3.86)
	await walk(0,3.86)
	player.position=Vector3(0,.03,9.75)
	await walk(0,7.1,true)
	await walk(0,13.03)
	await walk(0,9.75)
	await walk(-6.5,9.75)
	await walk(6.5,9.75)
	player.position=Vector3(0,.03,60.1)
	await walk(0,63,true)
	elapsed.sort()
	print('Nav median %.3f ms max %.3f ms'%[elapsed[elapsed.size()>>1],elapsed[-1]])
	print('Cover routes: %d checks, %d failures'%[checks,failures])
	quit(1 if failures else 0)
