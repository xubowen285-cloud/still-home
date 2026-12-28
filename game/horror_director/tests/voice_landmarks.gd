extends SceneTree
func _initialize(): probe.call_deferred()
func probe():
	var c=load("res://grandma.gd").new()
	root.add_child(c)
	await process_frame
	print(c.actor.global_transform.affine_inverse()*c.sk.global_transform," scale ",c.face.global_transform.affine_inverse()*c.sk.global_transform," bind ",c.face.skin.get_bind_count()," head ",c.joints.head)
	var a=c.face.mesh.surface_get_arrays(0)
	var p=a[Mesh.ARRAY_VERTEX]
	var b=a[Mesh.ARRAY_BONES]
	var w=a[Mesh.ARRAY_WEIGHTS]
	var uv=a[Mesh.ARRAY_TEX_UV]
	var cnt=0
	var avg=Vector3.ZERO
	var wc=w.size()/p.size()
	for i in p.size():
		if absf(p[i].x)<.013 and absf(p[i].y-1.364)<.006 and p[i].z>.155:
			cnt+=1
			avg+=p[i]
			if cnt<8: print(i," ",p[i]," uv ",uv[i]," bones ",b.slice(wc*i,wc*(i+1))," ",w.slice(wc*i,wc*(i+1))," ",c.face.skin.get_bind_name(b[wc*i])," ",c.face.skin.get_bind_bone(b[wc*i]))
	print("average ",avg/maxi(1,cnt)," n ",cnt)
	quit()
