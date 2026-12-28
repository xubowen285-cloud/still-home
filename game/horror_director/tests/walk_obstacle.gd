extends "res://horror_director/tests/route.gd"
## --headless --fixed-fps 60 --script res://horror_director/tests/walk_obstacle.gd -- --director-seed=9
## The player enters Home normally. Only the test capsule receives future chapter routes.

const Controller = preload("res://horror_director/grandmother.gd")
const DT := 1.0 / 60
const FOOT := 0.003
const RADIUS := 0.23
var rows := []
var actor: CharacterBody3D
var logic: Controller
var signals := []
var frame := {}
var rec := {}
var csv: FileAccess
var original_root: Transform3D

func point(p: Vector3) -> Array:
	return [snappedf(p.x,0.00001),snappedf(p.y,0.00001),snappedf(p.z,0.00001)]

func setup(label: String, start: Vector3, path: PackedVector3Array, speed := 0.8):
	actor = CharacterBody3D.new()
	actor.name = "FutureWalkProbe"
	var shell := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.60
	cap.radius = RADIUS
	shell.shape = cap
	shell.position.y = cap.height * 0.5
	actor.add_child(shell)
	actor.position = start
	g.world.add_child(actor)
	await physics_frame
	logic = Controller.new()
	signals = []
	logic.walk_finished.connect(func(result): signals.append(result))
	frame = {"stage":"1","position":g.body.global_position,"room":"yard","paused":false,"busy":[]}
	logic.tick(DT,frame)
	check(not logic.request_walk(actor,path,speed), label+" chapter one lock")
	frame.stage = "2"
	logic.tick(DT,frame)
	check(logic.request_walk(actor,path,speed),label+" request")
	check(not logic.request_walk(actor,path,speed),label+" double request")
	var points := []
	for p in path: points.append(point(p))
	rec = {"case":label,"origin":point(start),"path":points,"speed_request":speed,
		"start_player":point(g.body.global_position),"steps":0,"elapsed_s":0.0,"pause_s":0.0,
		"blocked_s":0.0,"blocked_ticks":0,"travel_m":0.0,"max_step_m":0.0,"max_speed":0.0,
		"min_player_distance_m":999.0,"sample_count":0}

func advance(dt: float):
	var prev := actor.global_position
	var player: Vector3 = g.body.global_position
	frame.position = player
	logic.tick(dt,frame)
	var pos := actor.global_position
	var d := prev.distance_to(pos)
	var separation := Vector2(pos.x,pos.z).distance_to(Vector2(player.x,player.z))
	var blocked := logic.state=="blocked" or signals==["blocked"]
	rec.elapsed_s += dt
	rec.steps += 1
	rec.travel_m += d
	rec.min_player_distance_m = minf(separation,rec.min_player_distance_m)
	rec.max_step_m = maxf(d,rec.max_step_m)
	rec.max_speed = maxf(d/dt,rec.max_speed)
	if frame.paused:
		rec.pause_s += dt
	elif blocked:
		rec.blocked_s += dt
		rec.blocked_ticks += 1
		if rec.blocked_ticks == 1:
			rec.block_point = point(pos)
			rec.block_player = point(player)
			rec.block_time_s = rec.elapsed_s
	check(not frame.paused or pos==prev,rec.case+" paused displacement")
	check(not blocked or pos==prev,rec.case+" blocked displacement")
	check(d <= minf(dt,0.1)*minf(rec.speed_request,0.96)+0.00001,rec.case+" speed cap")
	check(g.body.global_position == player,rec.case+" displaced player")
	check(separation >= RADIUS+0.23-0.001,rec.case+" player overlap")
	check(g.cast.global_transform == original_root,rec.case+" chapter one actor moved")
	check(g.cast.actor.global_position.is_equal_approx(g.cast.BASE),rec.case+" kitchen anchor")
	csv.store_csv_line(PackedStringArray([rec.case,str(rec.steps),"%.6f"%rec.elapsed_s,"%.6f"%dt,
		str(frame.stage),str(frame.paused),logic.state,str(signals.back() if signals else ""),
		"%.6f"%pos.x,"%.6f"%pos.y,"%.6f"%pos.z,"%.6f"%d,"%.6f"%player.x,"%.6f"%player.z]))
	rec.sample_count += 1

func finish(expected: String):
	rec.result = signals.duplicate()
	rec.final = point(actor.global_position)
	rec.end_player = point(g.body.global_position)
	rec.residual_m = actor.global_position.distance_to(Vector3(rec.path[-1][0],rec.path[-1][1],rec.path[-1][2]))
	check(signals == [expected] and not logic.dump().walking,rec.case+" expected "+expected)
	if expected=="arrived": check(rec.residual_m <= 0.04001,rec.case+" arrival tolerance")
	var stopped := actor.global_position
	for n in 5: logic.tick(DT,frame)
	check(actor.global_position==stopped and signals == [expected],rec.case+" continued after stop")
	print("%s %s dt=%.3f paused=%.3f blocked=%.3f distance=%.4f max_step=%.4f final=%s" %
		[rec.case,signals,rec.elapsed_s,rec.pause_s,rec.blocked_s,rec.travel_m,rec.max_step_m,rec.final])
	rows.append(rec)
	actor.free()

func player_block(label: String, release: bool, dt := DT):
	var player: Vector3 = g.body.global_position
	var start := Vector3(player.x,FOOT,player.z-1.2)
	await setup(label,start,PackedVector3Array([start+Vector3.BACK*2.1]))
	for n in 400:
		if not signals.is_empty(): break
		if release and rec.blocked_s >= 0.45 and g.body.position.x < player.x+0.80:
			var v: Vector3 = g.body.basis.inverse()*Vector3.RIGHT
			g.test_motion = Vector2(v.x,v.z)
		else:
			g.test_motion = Vector2.ZERO
		if rec.pause_s == 0.0 and ((release and rec.steps == 15) or (not release and rec.blocked_ticks == 5)):
			key(KEY_ESCAPE)
			frame.paused = paused
			check(paused,label+" Home pause")
			for i in 36:
				await physics_frame
				advance(DT)
			key(KEY_ESCAPE)
			frame.paused = paused
			check(not paused,label+" Home resume")
		for substep in roundi(dt/DT): await physics_frame
		advance(dt)
		if rec.blocked_ticks == 1 and not rec.has("hit_player"):
			var hit := KinematicCollision3D.new()
			rec.hit_player = actor.test_move(actor.global_transform,Vector3.BACK*minf(dt,0.1)*0.8,hit) and hit.get_collider() == g.body
			check(rec.hit_player,label+" player collider")
	g.test_motion = Vector2.ZERO
	check(rec.blocked_ticks>0,label+" did not block")
	if release:
		check(rec.blocked_s<2.0 and g.body.position.x>player.x+0.6,label+" short block")
	else:
		check(g.body.global_position.distance_to(player)<0.001,label+" player shift")
		check(absf(rec.blocked_s-2.0)<0.00001,label+" timeout")
	finish("arrived" if release else "blocked")

func obstacle(label: String, start: Vector3, dest: Vector3):
	await setup(label,start,PackedVector3Array([dest]))
	for i in 500:
		if not signals.is_empty(): break
		advance(DT)
	var step := actor.global_position.direction_to(dest)*DT*0.8
	var hit := KinematicCollision3D.new()
	var front := actor.test_move(actor.global_transform,step,hit)
	rec.front_collision = front
	if front:
		rec.collider = hit.get_collider().name
		rec.collision_normal = point(hit.get_normal())
		rec.collision_point = point(hit.get_position())
		if label=="yard_wall":
			check(absf(hit.get_position().z-7.98)<0.01 and hit.get_normal().z < -0.99,"wall face")
	var foot := KinematicCollision3D.new()
	rec.next_support = actor.test_move(actor.global_transform.translated(step),Vector3.DOWN*0.055,foot)
	if rec.next_support: rec.support_normal = point(foot.get_normal())
	check(rec.travel_m>0.05 and rec.blocked_s>=2.0-0.00001,label+" approach")
	if label=="drop":
		check(not front and not rec.next_support,label+" missing floor")
	else:
		check(front and rec.collider=="Homestead",label+" geometry")
	finish("blocked")

func clock_case(label: String, intervals: Array, speed: float):
	var start := Vector3(-1.0,FOOT,4.2)
	await setup(label,start,PackedVector3Array([Vector3(0.5,FOOT,4.2),Vector3(0.5,FOOT,2.7)]),speed)
	rec.intervals = intervals
	var budget := 0.0
	for i in 600:
		if not signals.is_empty(): break
		var dt: float = intervals[i%intervals.size()]
		budget += minf(dt,0.1)*minf(speed,0.96)
		advance(dt)
	rec.capped_budget_m = budget
	check(rec.travel_m >= 2.92 and rec.travel_m <= 3.001 and budget-rec.travel_m<0.193,label+" path budget")
	finish("arrived")

func interrupt(kind: String):
	await setup(kind,Vector3(-1.0,FOOT,4.2),PackedVector3Array([Vector3(0.5,FOOT,4.2)]))
	for i in 20: advance(DT)
	var prev := actor.global_position
	var expected := kind
	match kind:
		"stage_changed": frame.stage = "3"
		"busy":
			frame.busy = ["story"]
			expected = "preempted"
		"cue":
			frame.grandma_state = "washing"
			expected = "preempted"
		"reload": logic.restore(JSON.parse_string(JSON.stringify(logic.dump())))
		"cancelled": logic.end()
		"unbound": logic.bind(null)
		"missing_body":
			g.world.remove_child(actor)
			logic.tick(DT,frame)
			g.world.add_child(actor)
	advance(DT)
	check(actor.global_position==prev,kind+" interrupted position")
	finish(expected)

func run():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	g.testing = true
	original_root = g.cast.global_transform
	var player_shape: CapsuleShape3D = g.body.get_child(0).shape
	check(g.body is CharacterBody3D and is_equal_approx(player_shape.radius,0.23),"real Home player")
	await wait(1.45)
	key(KEY_ENTER)
	await wait(1.2)
	key(KEY_E)
	await walk(0,9.46)
	await aim(g.GATE,0.45)
	check(g.action=="gate","gate")
	key(KEY_E)
	await wait(1.8)
	await walk(0,5.46)
	check(g.gate_open and g.in_yard and g.body.is_on_floor(),"walked into yard")
	csv = FileAccess.open(folder+"walk_obstacle.csv",FileAccess.WRITE)
	csv.store_csv_line(PackedStringArray(["case","tick","time_s","dt_s","stage","paused","state","result","x_m","y_m","z_m","step_m","player_x_m","player_z_m"]))
	await player_block("long",false)
	await player_block("long_hitch",false,0.2)
	await player_block("short",true)
	await obstacle("yard_wall",Vector3(1.76,FOOT,7.26),Vector3(1.76,FOOT,8.7))
	await obstacle("well_step",Vector3(1.0,FOOT,2.7),Vector3(2.70,FOOT,2.7))
	await obstacle("hall_ramp",Vector3(0,FOOT,2.5),Vector3(0,FOOT,0.7))
	await obstacle("drop",Vector3(2.70,0.35+FOOT,3.0),Vector3(1.0,0.35+FOOT,3.0))
	await clock_case("steady_60",[DT],0.8)
	await clock_case("steady_30",[1.0/30.0],0.8)
	await clock_case("steady_120",[1.0/120.0],0.8)
	await clock_case("irregular",[0.008,0.066,0.013,0.031,0.097],0.8)
	await clock_case("speed_limit_hitch",[DT,0.21,0.012,0.055],3.0)
	for kind in ["stage_changed","busy","cue","reload","cancelled","unbound","missing_body"]:
		await interrupt(kind)
	csv.close()
	check(not g.greeted and g.cast.global_transform==original_root,"kitchen actor unchanged")
	var file := FileAccess.open(folder+"walk_obstacle.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"scene":g.scene_file_path,"version":Engine.get_version_info().string,
		"player":str(g.body.get_path()),"player_radius":player_shape.radius,"probe_radius":RADIUS,
		"cast_start":str(original_root),"cast_end":str(g.cast.global_transform),"greeted":g.greeted,
		"actor_anchor":point(g.cast.BASE),"actor_end":point(g.cast.actor.global_position),
		"physics_hz":Engine.physics_ticks_per_second,"clock":"Home physics for player. Controller receives explicit test dt. Static paths tick within physics frame.",
		"cases":rows,"errors":errors},"\t"))
	file.close()
	print("CASES ",rows.size()," ERRORS ",errors)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)
