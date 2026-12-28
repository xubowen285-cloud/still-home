extends SceneTree

const Perception := preload("res://horror_director/perception.gd")
const GRANDMA := AABB(Vector3(-3.49,0.08,1.67),Vector3(0.74,1.58,0.74))
const FACE := Vector3(-3.08,1.49,2.12)
var sensor := Perception.new()
var cam := Camera3D.new()
var ctx := {"indirect_checked":true, "stage":"home", "active":["kitchen"], "activity":"inspect"}
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)


func sample(n := 1, dt := 0.05) -> Dictionary:
	var value := {}
	for i in n:
		value = sensor.sample(cam,dt,ctx)
	return value


func _run() -> void:
	var world := preload("res://collision.gd").new()
	root.add_child(world)
	var house := Node3D.new()
	world.build(house)
	house.free()
	root.add_child(cam)
	cam.current = true
	cam.fov = 66.0
	cam.near = 0.031
	sensor.bind_target("grandma",GRANDMA)
	await physics_frame
	await physics_frame
	cam.position = Vector3(-1.84,1.65,3.2)
	cam.look_at(FACE)
	ctx.busy = ["phone"]
	var obscured := sample(15)
	check(obscured.focus.is_empty() and obscured.seen.is_empty() and not obscured.safe.grandma,"phone overlay prevents memory")
	ctx.erase("busy")
	var s := sample(5)
	check(s.room == "yard" and s.visible.grandma and s.focus == "grandma","yard side of kitchen")
	check(s.dwell < 0.4 and not s.seen.has("grandma"),"a glance cannot establish a memory")
	s = sample(20)
	check(s.seen.get("grandma") == 1 and not s.safe.grandma,"held gaze is one look")
	check(s.activity == "inspect" and s.active == ["kitchen"] and s.stage == "home","host context")
	for fov in [39,66,104]:
		cam.fov = fov
		s = sample(10)
		check(s.visible.grandma and not s.safe.grandma,"focus at FOV %d" % fov)
	cam.fov = 66.0
	cam.position = Vector3(-0.9,1.61,1.93)
	cam.look_at(FACE)
	s = sample(20)
	check(not s.visible.grandma and s.focus == "" and not s.safe.grandma,"west wall blocks observation, never grants a permit")
	cam.position = Vector3(-1.84,1.65,3.2)
	cam.look_at(FACE)
	s = sample(10)
	check(s.seen.get("grandma") == 2 and "recheck" in s.flags,"deliberate return")
	cam.rotate_y(PI)
	s = sample()
	check("turned" in s.flags and not s.safe.grandma,"turn guard")
	s = sample(10)
	check(s.safe.grandma,"offscreen and settled")
	cam.rotate_y(-PI)
	s = sample()
	check("repeated_turn" in s.flags and not s.safe.grandma,"second turn")
	cam.rotate_y(PI)
	s = sample(10,0.2)
	check(not s.safe.grandma,"stalled frames")
	for path in ["mirror","glass","tv","shadow"]:
		ctx.indirect = {"grandma":[path]}
		s = sample(12)
		check(not s.safe.grandma,"blocked by " + path)
	ctx.erase("indirect")
	ctx.erase("indirect_checked")
	check(not sample(15).safe.grandma,"unknown indirect channels")
	ctx.indirect_checked = true
	ctx.flashlight = true
	check(not sample(15).safe.grandma,"unknown flashlight cone")
	ctx.flash_dir = cam.position.direction_to(FACE)
	ctx.flash_angle = 15.0
	check(not sample(15).safe.grandma,"off-axis flashlight sees target")
	ctx.flashlight = false
	check(sample(15).safe.grandma,"light off")
	ctx.sweep = {"grandma":AABB(cam.position-cam.basis.z,Vector3.ONE)}
	check(not sample(15).safe.grandma,"endpoint or path in view")
	ctx.erase("sweep")
	s = sample(15)
	var saved := sensor.dump()
	ctx.paused = true
	check(not sample(5).safe.grandma and sensor.dump() == saved,"pause freezes counters, withdraws permits")
	ctx.paused = false
	sensor = Perception.new()
	sensor.bind_target("grandma",GRANDMA)
	check(sensor.restore(JSON.parse_string(JSON.stringify(saved))),"valid perception snapshot")
	var before := sensor.dump()
	for key in ["history","last_seen","visits","doors"]:
		var malformed := before.duplicate(true)
		malformed[key] = [42] if key=="history" else {"grandma":"bad"}
		check(not sensor.restore(malformed) and sensor.dump()==before,"reject corrupt "+key)
	s = sample()
	check(not s.safe.grandma and s.seen.get("grandma") == 2 and s.visits.yard == 1,"fresh safety check on load")
	cam.position = Vector3(-2.2,1.67,3.2)
	s = sample(95)
	check("hesitant" in s.flags and s.room == "kitchen","threshold wait")
	cam.position = Vector3(-1.8,1.61,3.2)
	s = sample(9)
	check("revisit" in s.flags and s.visits.yard == 2,"second visit")
	ctx.door_id = "gate"
	ctx.door_open = false
	s = sample()
	ctx.door_open = true
	s = sample()
	check("door_opened" in s.flags and s.door_counts.gate == 1,"door edge only")
	s = sample(20)
	check("door_opened" not in s.flags and s.door_counts.gate == 1,"door variable held")
	ctx.door_open = false
	s = sample()
	check("door_closed" in s.flags and s.door_counts.gate == 2,"door closed")
	cam.look_at(FACE)
	s = sample()
	cam.position += cam.basis.z * 0.05
	s = sample()
	check("backward" in s.flags and "slow" in s.flags and "retreat" in s.flags,"reverse walking")
	cam.position -= cam.basis.z * 0.13
	s = sample()
	check("fast" in s.flags and "approach" in s.flags,"approach")
	cam.rotation.x = -1.0
	check("looking_down" in sample().flags,"down")
	cam.rotation.x = 1.0
	check("looking_up" in sample().flags,"up")
	cam.position = Vector3(-3.12,1.6,2.62)
	cam.look_at(FACE)
	check(not sample(10).safe.grandma,"very close")
	s = sample(6000,0.1)
	check("idle" in s.flags and "lingering" in s.flags and s.room_time >= 600.0,"ten minutes stationary")
	print("Perception: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

