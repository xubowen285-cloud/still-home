extends SceneTree
var posts:Array=[]
var shapes:={}
var copies:Array=[]
var errors:Array=[]
var counts:={}
var seen_tris:=0
var base:=ProjectSettings.globalize_path("res://").get_base_dir().path_join("../../../../game").simplify_path()
func add_village_post(x,z,r,h):posts.append([x,z,r,h])
func _init():call_deferred("test")
func check(ok:bool,label:String):
	if not ok:errors.append(label)
func inspect_mesh(m:Mesh):
	var key:=m.resource_name
	if shapes.has(key):return
	var arr:=m.surface_get_arrays(0)
	var coords:=PackedFloat32Array()
	var uv:=PackedFloat32Array()
	var colors:=PackedFloat32Array()
	var tri:=Array(arr[Mesh.ARRAY_INDEX])
	var min_height:=999.
	var max_radius:=0.
	for p:Vector3 in arr[Mesh.ARRAY_VERTEX]:
		check(p.is_finite(),key+" bad vertex")
		coords.append_array(PackedFloat32Array([p.x,p.y,p.z]))
		if p.y>1.85:min_height=minf(min_height,p.y)
		if p.y>.16 and p.y<1.75:max_radius=maxf(max_radius,Vector2(p.x,p.z).length())
	for c:Color in arr[Mesh.ARRAY_COLOR]:colors.append_array(PackedFloat32Array([c.r,c.g,c.b]))
	for t:Vector2 in arr[Mesh.ARRAY_TEX_UV]:uv.append_array(PackedFloat32Array([t.x,t.y]))
	check(arr[Mesh.ARRAY_TANGENT]!=null and arr[Mesh.ARRAY_NORMAL]!=null,key+" normals/tangents")
	var mat:=m.surface_get_material(0) as StandardMaterial3D
	if mat.normal_enabled and not FileAccess.file_exists("res://preview_bark.png"):
		mat.albedo_texture.get_image().save_png("res://preview_bark.png")
		mat.normal_texture.get_image().save_png("res://preview_relief.png")
	shapes[key]={"p":Array(coords),"c":Array(colors),"uv":Array(uv),"idx":tri,"bark":mat.normal_enabled}
	print(key," tris=",tri.size()/3," core_r=",snappedf(max_radius,.001)," ",m.get_aabb())
func inspect_instance(m:Mesh,t:Transform3D,tint:Color,tag:String):
	var key:=m.resource_name
	var b:=t*m.get_aabb()
	var p:=t.origin
	if tag=="Old":
		check(p==Vector3(-3,0,34),"marker")
		print("old world bounds ",b)
	elif tag in ["Grove","Stubble","Foxtail"]:
		check(absf(p.x)>=17. and absf(p.x)<=41. and p.z>=14. and p.z<=58.,"near position "+str(p))
		check(b.position.z>=14. and b.end.z<=58. and ((b.position.x>=17. and b.end.x<=41.) or (b.position.x>=-41. and b.end.x<=-17.)),"near overflow "+str(b))
	else:
		check(b.position.x>43. or b.end.x< -43. or b.position.z>63. or b.end.z< -6.,"far overflow "+str(b))
	check((b.position.z>32. or b.end.z<29.) and (b.position.z>50. or b.end.z<47.),tag+" road "+str(b))
	if tag=="Grove" or tag=="Old":
		var found:=0
		for r in posts:
			if Vector2(p.x-r[0],p.z-r[1]).length()<.0001 and r[2]>.125 and r[3]>2.:found+=1
		check(found==1,"post mismatch "+str(p))
	counts[tag]=counts.get(tag,0)+1
	seen_tris+=shapes[key].idx.size()/3
	var a:Array=[]
	for q:Vector3 in [t.basis.x,t.basis.y,t.basis.z,t.origin]:a.append_array([q.x,q.y,q.z])
	copies.append([key,a,[tint.r,tint.g,tint.b]])
func test():
	var path:=base.path_join("village_trees.gd")
	check(FileAccess.get_sha256(path)==FileAccess.get_sha256("res://village_trees.gd"),"source copy")
	var s=load("res://capture.gd")
	if not s or not s.can_instantiate():quit(1);return
	var host=s.new()
	root.add_child(host)
	var start:=Time.get_ticks_usec()
	host.build(self)
	var ms:=(Time.get_ticks_usec()-start)*.001
	var n:=posts.size()
	host.build(self)
	check(n==posts.size() and n>10,"idempotence")
	for child in host.get_children():
		if child is MeshInstance3D:
			inspect_mesh(child.mesh)
			inspect_instance(child.mesh,child.transform,Color.WHITE,"Old")
		elif child is MultiMeshInstance3D:
			var multi:MultiMesh=child.multimesh
			inspect_mesh(multi.mesh)
			for i in multi.instance_count:inspect_instance(multi.mesh,host.captured[str(child.name)][i],Color.WHITE,str(child.name).get_slice("_",0))
		else:errors.append("unrequested node")
	check(posts.size()==counts.get("Grove",0)+1,"post count")
	print("script ",FileAccess.get_sha256(path))
	print("counts=",counts," posts=",posts.size()," nodes=",host.get_child_count()," tris=",seen_tris," build_ms=",ms)
	print("RESULT errors=",errors.size()," ",errors.slice(0,4))
	var file:=FileAccess.open("res://tree_data.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"shapes":shapes,"placements":copies,"posts":posts}))
	file.close()
	quit(0 if errors.is_empty() else 1)

