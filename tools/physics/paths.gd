extends SceneTree
## godot --headless --path game --fixed-fps 60 --script ../tools/physics/paths.gd

var world := preload("res://collision.gd").new()
var physics := world
var house: Node3D
var player := CharacterBody3D.new()
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child(world)
	var split_door := false
	if "--stub" in OS.get_cmdline_user_args():
		house = Node3D.new()
	else:
		var model := load("res://assets/homestead.glb") as PackedScene
		if model == null:
			player.free()
			quit(1)
			return
		house = model.instantiate() as Node3D
		split_door = house.find_child("B02_KitchenFrame", true, false) != null
		if split_door:
			var door := house.find_child("B02_KitchenDoor", true, false) as MeshInstance3D
			_check(door and door.position.distance_to(Vector3(-2.187, 0.097, 3.787)) < 0.01, "kitchen hinge")
		for side in [-1, 1]:
			var hinge := house.find_child("C03_Gate%d" % side, true, false) as Node3D
			_check(hinge != null and hinge.position.distance_to(Vector3(side * 1.04, 0, 8.112)) < 0.01, "gate anchor")
	root.add_child(house)
	world.build(house)
	if "--stub" in OS.get_cmdline_user_args():
		world.add_village_box(Vector3(0,-.22,28.5),Vector3(84,.44,67))
		world.add_village_box(Vector3(0,1.1,62.),Vector3(84,2.32,.25))
		world.rebuild_stalk()
	else:
		var village := preload("res://village.gd").new()
		root.add_child(village)
		village.build(self)
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.70
	capsule.radius = 0.23
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.85
	player.add_child(shape)
	player.floor_snap_length = 0.25
	player.floor_constant_speed = true
	root.add_child(player)
	player.position = Vector3(0, 0.04, 11.8)
	await physics_frame
	await _walk(0, 7, 0, "closed gate", true)
	_check(player.position.z > 8.35 and player.position.z < 8.5, "closed gate plane")
	world.set_gate_open(true)
	await _walk(0, 4.8, 0, "phone")
	await _walk(2.8, 4.8, 0, "vegetable fence", true)
	await _walk(0, 4.8, 0, "clear fence")
	await _walk(0, -3.4, 0.18, "hall")
	await _walk(0, -4.4, 0.18, "altar", true)
	await _walk(0, -2.9, 0.18, "clear altar")
	await _walk(2.0, -2.9, 0.18, "coffin approach")
	await _walk(2.0, -3.9, 0.18, "coffin", true)
	await _walk(0, -3.0, 0.18, "clear coffin")
	await _walk(-2.90, -3.5, 0.18, "radio")
	await _walk(-2.90, -4.5, 0.18, "sideboard", true)
	await _walk(-1.6, -3.0, 0.18, "leave radio")
	await _walk(0, -1.0, 0.18, "threshold")
	await _walk(0, 3.25, 0, "descend porch")
	await _walk(-2.45, 3.25, 0.08, "kitchen")
	await _walk(-2.45, 2.7, 0.08, "turn past bellows")
	await _walk(-3.05, 2.7, 0.08, "stove")
	await _walk(-3.12, 2.03, 0.08, "grandma", true)
	var blocker := world.get_node("Grandmother") as StaticBody3D
	var figure := blocker.get_child(0) as CollisionShape3D
	var hit := KinematicCollision3D.new()
	var probe := player.transform.translated(Vector3.UP*.05)
	var toward := blocker.position-player.position
	toward.y=0.
	var touching := player.test_move(probe,toward.normalized()*.06,hit) and hit.get_collider()==blocker
	var gap := Vector2(player.position.x-blocker.position.x,player.position.z-blocker.position.z).length()
	var radii: float = capsule.radius+figure.shape.radius
	_check(touching and gap>=radii-.001 and gap<radii+.004 and radii>=.4599, "grandmother capsule contact")
	print("Grandmother contact distance %.5f m, combined radius %.5f m" % [gap, radii])
	await _walk(-2.45, 2.8, 0.08, "leave stove")
	await _walk(-2.45, 3.25, 0.08, "leave kitchen")
	if split_door:
		await _walk(-2.45, 3.50, 0.08, "door jamb")
		await _walk(-2.58, 3.69, 0.08, "clear bellows")
		await _walk(-2.94, 4.08, 0.08, "beside open leaf")
		await _walk(-2.10, 4.08, 0.08, "open door stops capsule", true)
		_check(player.position.x < -2.52, "door clearance")
		await _walk(-2.58, 3.69, 0.08, "back to jamb")
		await _walk(-2.45, 3.50, 0.08, "clear hinge")
		await _walk(-2.42, 3.24, 0.08, "dialogue mark")
	await _walk(0, 3.25, 0, "courtyard")
	await _walk(0, 11.8, 0, "return to road")
	await _walk(0, 13, 0, "street to village")
	await _walk(0, 9.75, 0, "street before trough")
	await _walk(-6, 9.75, 0, "western street")
	await _walk(6, 9.75, 0, "eastern street")
	world.set_gate_open(false)
	await _walk(5.91, 1.25, 0, "village lane")
	await _walk(4.21, 1.25, 0, "east passage")
	await _walk(4.21, 3.86, 0, "clear persimmon")
	await _walk(0, 3.86, 0, "yard behind closed gate")
	await _walk(0, 9.75, 0, "closed gate inside", true)
	world.set_gate_open(true)
	await _walk(0, 9.75, 0, "reopen to street")
	for z in [20.,31.,42.,53.,60.]:
		await _walk(0, z, 0, "village road %.1f" % z)
	await _walk(0, 63, 0, "village limit", true)
	_check(player.position.z > 61.5 and player.position.z < 61.8, "southern boundary")
	print("Homestead: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _walk(x: float, z: float, elevation: float, label: String, blocked := false) -> void:
	var target := Vector3(x, elevation, z)
	var stuck := 0
	for i in 420:
		await physics_frame
		var before := player.position
		var delta := target - before
		delta.y = 0
		if delta.length() < 0.035:
			break
		player.velocity = delta.normalized() * 2.4
		player.velocity.y = -1.0
		player.move_and_slide()
		stuck = stuck + 1 if player.position.distance_to(before) < 0.002 else 0
		if stuck >= 8:
			break
	var reached := player.position.distance_to(target) < 0.06
	_check((not reached and stuck >= 8) if blocked else reached, label)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label, " at ", player.position)
