extends SceneTree
# Convert the modeling script's intermediate data to native mesh resources.
func arrays(part, streams, indexed):
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedFloat32Array(streams[0]).to_byte_array().to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=PackedFloat32Array(streams[1]).to_byte_array().to_vector3_array()
	if indexed:
		a[Mesh.ARRAY_INDEX]=PackedInt32Array(part.indices)
		if 'uv' in part:a[Mesh.ARRAY_TEX_UV]=PackedFloat32Array(part.uv).to_byte_array().to_vector2_array()
	return a
func _initialize():
	var data=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment('TEMP').path_join('huijia_child_mesh.json')))
	for group in [['face','hair'],['hand'],['shirt','binding'],['quilt','hem','pillow','cot']]:
		var mesh:=ArrayMesh.new()
		for id in group:
			var part=data[id]
			var shapes:Array[Array]=[]
			if 'morph' in part:
				mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
				mesh.add_blend_shape('fingers')
				shapes.append(arrays(part,part.morph,false))
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays(part,part.v,true),shapes)
			mesh.surface_set_name(mesh.get_surface_count()-1,id)
		var path='res://assets/child_'+group[0]+'.res'
		var err=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
		print(path,' ',mesh.get_aabb(),' ',error_string(err))
		if err!=OK:quit(2);return
	quit()
