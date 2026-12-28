extends SceneTree
## godot --path game --fixed-fps 60 --script ../tools/ritual/check.gd
## Pass -- --pictures to write the close-up previews beside this script.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var house := (load("res://assets/homestead.glb") as PackedScene).instantiate()
	var scene := Node3D.new()
	var rite := preload("res://incense.gd").new()
	var camera := Camera3D.new()
	root.add_child(scene)
	scene.add_child(house)
	scene.add_child(preload("res://lighting.gd").new())
	scene.add_child(camera)
	camera.position = Vector3(-0.05, 1.76, -3.39)
	camera.look_at(Vector3(0, 1.51, -4.52))
	camera.fov = 42.0
	scene.add_child(rite)
	rite.build(house)
	var sticks := house.find_children("H_Incense_stick_*", "MeshInstance3D", true, false)
	if sticks.size() != 3 or sticks.any(func(stick): return stick.visible):
		printerr("Expected three hidden sticks")
		quit(1)
		return
	await _shot("before")
	rite.offer()
	for i in 32:
		await process_frame
	await _shot("placing")
	rite.offer()
	for i in 210:
		await process_frame
	await _shot("after")
	for stick in sticks:
		var plume := stick.get_node("Smoke") as MeshInstance3D
		if not stick.visible or not is_equal_approx(stick.position.y, 1.23) or plume.mesh.get_surface_count() != 1 or plume.material_override.get_shader_parameter("age") < 3.0:
			printerr("Failed placement or animation ", stick.name)
			quit(1)
			return
		# Compare against the cap itself. Split normals may duplicate rim vertices.
		var rim := PackedVector3Array()
		var top: float = stick.get_aabb().end.y
		for slot in stick.mesh.get_surface_count():
			var points: PackedVector3Array = stick.mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]
			for point in points:
				if point.y > top - 0.001 and not rim.has(point):
					rim.append(point)
		var center := Vector3.ZERO
		for point in rim:
			center += point / rim.size()
		var offset := center.distance_to(plume.position)
		print(stick.name, " smoke offset (mm): ", snappedf(offset * 1000, 0.01))
		if rim.size() < 3 or offset > 0.0015:
			printerr("Unexpected ash cap or smoke placement ", stick.name)
			quit(1)
			return
	print("Ritual: 3 hidden, 3 settled at ash height, 3 active plumes.")
	quit()


func _shot(label: String) -> void:
	if not "--pictures" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("res://../tools/ritual/%s.jpg" % label)
	root.get_texture().get_image().save_jpg(file, 0.94)
