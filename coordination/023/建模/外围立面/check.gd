extends SceneTree
var base := ProjectSettings.globalize_path("res://").path_join("../../../../game").simplify_path()
var fail := 0
var total := 0
var host
var houses: Array
func _init():call_deferred("test")
func check(ok:bool,what:String):
	total+=1
	if not ok:fail+=1; print("FAIL ",what)
func test():
	var path:=base.path_join("village_facades.gd")
	var packed:=base.path_join("facades/outer_houses.res")
	var village:=FileAccess.get_file_as_string(base.path_join("village.gd"))
	var src:=GDScript.new()
	src.source_code=FileAccess.get_file_as_string("res://stub.txt")+"\nfunc _home("+village.get_slice("func _home(",1).get_slice("\nfunc ",0)+"\n"
	if src.reload()!=OK:quit(3);return
	host=src.new();root.add_child(host)
	houses=JSON.parse_string(FileAccess.get_file_as_string("res://coordinates.json"))
	for row in houses:host.callv("_home",row)
	var overlays=load(path).new();host.add_child(overlays)
	var count_before:int=host.blocks.size()
	var start:=Time.get_ticks_usec();overlays.build(host);overlays.build(host)
	print("Script SHA256 ",FileAccess.get_sha256(path)," resource ",FileAccess.get_sha256(packed))
	print("12-house instantiation, including repeat guard, warm ms=",(Time.get_ticks_usec()-start)/1000.)
	check(overlays.get_child_count()==1,"idempotent")
	check(host.blocks.size()==count_before and overlays.find_children("*","CollisionObject3D",true,false).is_empty() and overlays.find_children("*","Light3D",true,false).is_empty(),"collision and light count unchanged")
	check(ResourceLoader.get_dependencies(packed).is_empty(),"no external resources")
	var meshes=overlays.find_children("*","MeshInstance3D",true,false)
	check(meshes.size()==12,"twelve houses")
	var mats:={};var triangles:=0;var specs:Array=[]
	for house:MeshInstance3D in meshes:
		var i:=int(str(house.name).get_slice("_",1))-1
		var data:Array=houses[i]
		var aabb:=house.get_aabb()
		check(house.visible and house.is_visible_in_tree() and house.position.distance_to(Vector3(data[0],0,data[1]))<.001,"anchor "+str(i))
		check(house.mesh.get_surface_count()==1 and house.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"one surface, receive shadows")
		var mat:=house.mesh.surface_get_material(0) as StandardMaterial3D
		mats[mat.get_instance_id()]=true
		check(mat.vertex_color_use_as_albedo and mat.normal_enabled and mat.normal_texture.get_width()==4096 and mat.albedo_texture.get_height()==2048,"shared PBR maps")
		var arr:=house.mesh.surface_get_arrays(0)
		var bad:=0
		for p:Vector3 in arr[Mesh.ARRAY_VERTEX]:
			if not p.is_finite():bad+=1
		var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var hits:=0
		var opening:=AABB(Vector3(-.7699,0.,2.4),Vector3(1.5398,2.26,.54))
		for j in range(0,indices.size(),3):
			var a:=vertices[indices[j]];var b:=vertices[indices[j+1]];var c:=vertices[indices[j+2]]
			if (b-a).cross(c-a).length_squared()<1e-15:bad+=1
			var bounds:=AABB(a,Vector3.ZERO).expand(b).expand(c)
			if data[5] and bounds.intersects(opening):hits+=1
		check(bad==0 and arr[Mesh.ARRAY_TANGENT]!=null,"finite vertices and triangle area "+str(i))
		check(hits==0,"clear shop passage "+str(i))
		var tris:=indices.size()/3;triangles+=tris
		print(house.name," ",house.position," visible=",house.visible," tris=",tris," open=",data[5]," opening_hits=",hits," top=",aabb.end.y)
		check(aabb.end.y>float(data[3])+1.57 and aabb.size.x<float(data[2])+1.07,"roof height and footprint")
	check(mats.size()==1,"all houses share material")
	var f:=FileAccess.open("res://original.json",FileAccess.WRITE);f.store_string(JSON.stringify(host.parts));f.close()
	print("RESULT checks=",total," failed=",fail," triangles=",triangles," materials=",mats.size()," original_colliders=",count_before)
	quit(1 if fail else 0)

