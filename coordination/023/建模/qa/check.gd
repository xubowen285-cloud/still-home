extends SceneTree
# Load the owning gameplay GDScripts read-only. Resolve their original resource names
# in this isolated process, without scanning or importing the game's project.
var base := ProjectSettings.globalize_path("res://").get_base_dir().path_join("..").simplify_path()
var game := base.path_join("../../../game").simplify_path()
var failures := 0
var checks := 0
var physics
var house: Node3D
var cover
var secret
var scripts: Array[Script] = []
var body := CharacterBody3D.new()
var testing := false
var calling := true
var answered := false
var camera_shape := CapsuleShape3D.new()
var cast_total := 0
const H := Vector3(2.44,.18,-.67)
const H_OBS := Vector3(.05,.18,-1.14)
const H_SIDE := Vector3(1.97,.18,-2.55)
const W := Vector3(-2.93,0,6.83)
const W_OBS := Vector3(.05,0,5.27)
const W_SIDE := Vector3(-.44,0,6.97)
const HOME := Vector3(-3.12,.081,2.035)

func _init():
	call_deferred("run")

func check(test: bool, text: String):
	checks += 1
	if not test: failures += 1
	print("PASS " if test else "FAIL ",text)

func real_script(filename: String) -> GDScript:
	var path := "res://"+filename
	var code := load("res://"+filename) as GDScript
	
	
	var result := OK if code and code.can_instantiate() else FAILED
	check(result==OK,filename+"  "+FileAccess.get_sha256(path))
	scripts.append(code)
	return code

func eye(a: Vector3, b: Vector3, low: bool, expected: bool, label: String):
	secret.feet=a
	secret.facing=Vector3(b.x-a.x,0,b.z-a.z).normalized()
	secret.crouch=low
	body.position=b
	var actual: bool = secret.visible_player()
	var origin:=a+Vector3.UP*1.395
	var target:=b+Vector3.UP*(.78 if low else 1.52)
	var top:bool=physics.stalk_clear(origin,target)
	var lower:bool=physics.stalk_clear(origin,target-Vector3.UP*(.23 if low else .46))
	check(actual==expected and (top or lower)==expected, label+"  visible=%s, head=%s, torso=%s"%[actual,top,lower])

func route(a: Vector3, b: Vector3, label: String, extra:=0.):
	var path: PackedVector3Array=physics.stalk_route(a,b)
	var dist:=0.
	var prev:=a
	for p in path:
		dist+=prev.distance_to(p)
		prev=p
	check(not path.is_empty() and prev.distance_to(b)<.025 and dist>=a.distance_to(b)+extra-.001,label+"  %.3f m  %s"%[dist,path])

func sweep(points: Array, label: String, expected:=true):
	var ok:=true
	var where:=Vector3.ZERO
	var space:=root.world_3d.direct_space_state
	for i in range(1,points.size()):
		var a:Vector3=points[i-1]
		var b:Vector3=points[i]
		var q:=PhysicsShapeQueryParameters3D.new()
		q.shape=camera_shape
		q.collision_mask=1
		q.exclude=[body.get_rid()]
		q.transform=Transform3D(Basis.IDENTITY,a+Vector3.UP*.859)
		q.motion=b-a
		var pair:=space.cast_motion(q)
		cast_total+=1
		if pair[0]<.99999:
			ok=false
			where=a.lerp(b,pair[0])
			break
	check(ok==expected,label+"  capsule_clear="+str(ok)+(" hit="+str(where) if not ok else ""))

func run():
	print("Godot ",Engine.get_version_info().string," ",DisplayServer.get_name(),"  scene=game/assets/homestead.glb")
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var src:=game.path_join("assets/homestead.glb")
	check(doc.append_from_file(src,state)==OK,"GLB "+FileAccess.get_sha256(src))
	house=doc.generate_scene(state) as Node3D
	root.add_child(house)
	check(house.find_child("P03_BambooLadder",true,false)!=null and house.find_child("B02_KitchenFrame",true,false)!=null,"active house props")
	real_script("stalk_map.gd")
	physics=real_script("collision.gd").new()
	root.add_child(physics)
	physics.build(house)
	physics.stalk_enable(false)
	physics.set_gate_open(true)
	root.add_child(body)
	camera_shape.radius=.23
	camera_shape.height=1.70
	secret=real_script("secret_call.gd").new()
	secret.g=self
	cover=load(base.path_join("cover_props.gd"))
	if not cover or not cover.can_instantiate():
		quit(2)
		return
	var layer:StaticBody3D=physics.get_node("Homestead")
	var before:=layer.get_child_count()
	eye(H_OBS,H,false,true,"baseline hall")
	eye(W_OBS,W,true,true,"baseline rick")
	var original_photo:bool=physics.stalk_clear(Vector3(0,1.79,-1.84),Vector3(0,1.53,-4.61))
	var visual:Node3D=cover.build(house,physics)
	check(cover.build(house,physics)==visual and layer.get_child_count()==before+4,"idempotent install")
	check(ResourceLoader.get_dependencies(base.path_join("cover_023.res")).is_empty(),"packed without external dependencies")
	var triangles:=0
	for obj:MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
		var mat:=obj.mesh.surface_get_material(0) as StandardMaterial3D
		var count:int=obj.mesh.surface_get_array_index_len(0)/3
		triangles+=count
		check(mat and mat.normal_enabled and mat.normal_texture.get_width()==2048 and mat.albedo_texture.get_width()==2048 and mat.cull_mode==BaseMaterial3D.CULL_DISABLED and mat.vertex_color_use_as_albedo and obj.mesh.surface_get_arrays(0)[Mesh.ARRAY_TANGENT]!=null,str(obj.name)+" PBR "+str(count)+" tris "+str(obj.get_aabb()))
	check(triangles==23732,"two meshes loaded")
	await physics_frame
	await physics_frame
	eye(H_OBS,H,false,false,"screen upright")
	eye(H_OBS,H,true,false,"screen crouched")
	eye(H_SIDE,H,true,true,"screen flanked")
	eye(W_OBS,W,false,true,"rick upright")
	eye(W_OBS,W,true,false,"rick crouched")
	eye(W_SIDE,W,true,true,"rick flanked")
	for pair in [[H_OBS,H],[W_OBS,W]]:
		eye(pair[0],pair[1],true,false,"occlusion before pursuit loss")
		secret.mode="chase";secret.sight=pair[0];secret.lost=0.;secret.alert=true
		for j in 26:secret._sense(1./60.)
		check(secret.mode=="lost" and secret.lead==pair[0],"26 hidden ticks: chase -> lost, last sight preserved")
		secret.mode="home";secret.lead=HOME;secret.alert=false
		secret.noise(pair[1],5.95,"dial")
		if pair[1]==W:
			check(secret.mode=="home","3.36 m outside occluded dial range")
			secret.feet=Vector3(-.34,0,5.27)
			secret.noise(W,5.95,"dial")
		check(secret.mode=="listen","nearby dial remains audible: "+str(pair[1]))
	check(physics.stalk_clear(Vector3(0,1.79,-1.84),Vector3(0,1.53,-4.61))==original_photo,"unchanged original altar collision at PHOTO, clear="+str(original_photo))
	check(physics.stalk_clear(Vector3(0,1.79,-1.84),Vector3(0,1.53,-4.31)),"portrait line up to existing mourning curtain")
	check(physics.stalk_clear(Vector3(0,1.79,-1.84),Vector3(2.12,1.05,-3.29)),"coffin front")
	check(physics.stalk_clear(Vector3(0,1.79,-1.84),Vector3(-2.86,1.16,-2.20)),"TV front")
	route(H_OBS,H,"pursuer rounds red post",.20)
	route(W_OBS,W,"pursuer rounds stack",.01)
	route(HOME,H,"stove to hall")
	route(HOME,W,"stove to rick")
	route(H,HOME,"return from hall")
	route(W,HOME,"return from rick")
	route(Vector3(0,0,11.84),Vector3(0,.18,-3.48),"gate to altar")
	sweep([Vector3(0,0,11.84),Vector3(0,0,1.94)],"open gate and courtyard")
	sweep([Vector3(0,.18,1.03),Vector3(0,.18,-3.48)],"porch to altar")
	sweep([Vector3(0,.18,-1.84),Vector3(1.1,.18,-1.84),Vector3(1.1,.18,-.44)],"gap at door leaf")
	sweep([H_OBS,Vector3(.18,.18,-1.99),Vector3(2.28,.18,-1.99),H],"walk around curtain")
	sweep([W_OBS,Vector3(-1.62,0,6.89),Vector3(-3.98,0,6.89)],"walk behind rick and bike")
	sweep([H_OBS,H],"no walk through cloth",false)
	sweep([W_OBS,W],"no walk through wood",false)
	var chair: CollisionShape3D
	for node:CollisionShape3D in layer.get_children():
		if node.position.distance_to(Vector3(3.19,.385,-2.245))<.04:chair=node
	if chair:
		var original:=chair.transform
		for angle in [-45.,45.,90.]:
			chair.rotation.y=deg_to_rad(angle)
			route(H_OBS,H,"bamboo chair rotated %.0f deg"%angle,.2)
		chair.transform=original
	else:check(false,"chair available")
	physics.set_gate_open(false)
	check(not physics.stalk_clear(Vector3(0,1.395,6.9),Vector3(0,1.52,9.3)),"closed gate")
	route(H,W,"hall to rick, shut gate")
	physics.set_gate_open(true)
	cover.set_active(house,physics,false)
	await physics_frame
	check(not visual.visible,"later chapter hide")
	eye(H_OBS,H,false,true,"restore hall")
	eye(W_OBS,W,true,true,"restore courtyard")
	sweep([H_OBS,H],"later chapter direct path")
	sweep([W_OBS,W],"later chapter rick direct path")
	cover.set_active(house,physics,true)
	await physics_frame
	eye(H_OBS,H,true,false,"reactivate")
	check(visual.visible and layer.get_child_count()==before+4,"visual and physics reactivated")
	print("RESULT checks=",checks," failed=",failures," capsule_casts=",cast_total)
	quit(1 if failures else 0)




