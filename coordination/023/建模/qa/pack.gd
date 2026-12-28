extends SceneTree
# Convert the small original GLB once. No editor import, no external texture UIDs.
func _init() -> void:
	var base := ProjectSettings.globalize_path("res://").get_base_dir().path_join("..").simplify_path()
	var src := base.path_join("src/cover_023.glb")
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	var err := doc.append_from_file(src, state)
	if err != OK:
		push_error("Cannot read " + src)
		quit(1)
		return
	var model := doc.generate_scene(state) as Node3D
	model.name = "ChapterOneCovers"
	var first: StandardMaterial3D
	var n := 0
	for item: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mat := item.mesh.surface_get_material(0) as StandardMaterial3D
		if not first:
			first = mat
			first.vertex_color_use_as_albedo = true
			first.cull_mode = BaseMaterial3D.CULL_DISABLED
			first.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			for key in [&"albedo_texture", &"normal_texture"]:
				var img: Image = mat.get(key).get_image()
				img.convert(Image.FORMAT_RGB8)
				img.generate_mipmaps(key == &"normal_texture")
				# BPTC compression runs on CPU. Godot loads the mip chain directly on Windows.
				var cr := img.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB if key == &"albedo_texture" else Image.COMPRESS_SOURCE_NORMAL)
				if cr != OK:
					push_error("Cannot compress " + String(key))
					quit(2)
					return
				mat.set(key, ImageTexture.create_from_image(img))
		item.mesh.surface_set_material(0, first)
		item.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		item.owner = model
		n += 1
		print(item.name," ",item.get_aabb()," triangles ",item.mesh.surface_get_array_index_len(0)/3)
	var packed := PackedScene.new()
	err = packed.pack(model)
	if err == OK and n == 2:
		err = ResourceSaver.save(packed, base.path_join("cover_023.res"), ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS)
	model.free()
	print("pack status ",err," meshes ", n)
	quit(0 if err == OK and n == 2 else 3)
