extends "res://horror_director/tests/route.gd"
## Run in a real rendered window at --fixed-fps 12. Inherit only the input
## harness. No writes to story, actor, chair, director state or world facts.
const SEAT := Vector3(3.17, 0.64, -2.26)
const TV := Vector3(-3.1, 1.18, -2.2)
const MODES := [[66.0,1.0,8],[39.0,1.0,8],[66.0,0.55,7],[39.0,0.55,7]]

class Probe extends Node:
	var bench
	func _process(_dt):
		if bench.lens > 0.0:
			bench.g.cam.fov = bench.lens
	func _physics_process(_dt):
		bench.observe_tick()

var lens := 0.0
var phase := "approach"
var turn := 0
var tick_rows := []
var render_rows := []
var endpoints := []
var pictures := []
var changes := []
var grab := ""
var previous_chair := Transform3D.IDENTITY
var spin_start := 0.0
var spin_end := 0.0
var fast_ticks := 0
var visible_ticks := 0
var safe_ticks := 0
var moved_ticks := 0
var forced := false
var prior_render := Vector3.ZERO

func observe_tick():
	if phase == "approach" or b.frame.is_empty():
		return
	var f: Dictionary = b.frame
	var moving: bool = not previous_chair.is_equal_approx(b.chair.transform)
	var visible: bool = f.visible.chair
	var safe: bool = f.safe.chair
	var angle: float = rad_to_deg(b.core.world.get("chair",0.0))
	var spin: float = f.angular_speed
	var why: String = ",".join(f.blocked.chair)
	var item := [snappedf(b.core.now,0.0001),phase,turn,g.cam.fov,root.scaling_3d_scale,
		snappedf(spin,0.001),f.focus,visible,safe,why,snappedf(angle,0.001),moving,
		"turned" in f.flags,"repeated_turn" in f.flags,b.core.active.get("id",""),
		snappedf(f.coverage.chair,0.00001),b.core.reason("HD04")]
	tick_rows.append(item)
	if moving:
		changes.append(item)
		print("CHANGE ",item)
		check(not visible and safe and spin <= 1.55 and f.coverage.chair == 0.0,"unsafe chair commit")
	previous_chair = b.chair.transform
	if phase != "spin":
		return
	if spin > 1.55:
		fast_ticks += 1
		check("unstable" in f.blocked.chair,"fast guard missing")
	if visible: visible_ticks += 1
	if safe: safe_ticks += 1
	if moving: moved_ticks += 1

func after_draw():
	if phase == "approach" or not is_instance_valid(g):
		return
	var facing: Vector3 = -g.cam.global_basis.z
	var step := rad_to_deg(facing.angle_to(prior_render)) if not prior_render.is_zero_approx() else 0.0
	prior_render = facing
	var actor_position: Vector3 = g.cast.actor.global_position
	var angle: float = rad_to_deg(b.core.world.get("chair",0.0))
	var actual: float = rad_to_deg(b.chair.basis.get_rotation_quaternion().angle_to(b.original.chair.basis.get_rotation_quaternion()))
	var collision: float = rad_to_deg(b.chair_body.basis.get_rotation_quaternion().angle_to(b.original.collider.basis.get_rotation_quaternion()))
	render_rows.append([Engine.get_frames_drawn(),snappedf(b.core.now,0.0001),phase,turn,g.cam.fov,
		root.scaling_3d_scale,snappedf(step,0.01),snappedf(actual,0.001),snappedf(collision,0.001),
		b.chair.is_visible_in_tree(),g.cast.actor.is_visible_in_tree(),str(actor_position),grab])
	check(absf(actual-angle)<0.07 and absf(collision-angle)<0.07,"collider mismatch")
	check(b.chair.is_visible_in_tree() and g.cast.actor.is_visible_in_tree(),"node hidden")
	check(actor_position.is_equal_approx(g.cast.BASE),"actor root displacement")
	if not grab.is_empty():
		var img := root.get_texture().get_image()
		check(img != null and not img.is_empty(),"empty render")
		if img:
			var file := "turns_"+grab+".jpg"
			check(img.save_jpg(folder+file,0.94)==OK,"write "+file)
			pictures.append(file)
		grab = ""

func shot_frame(tag: String):
	grab = tag
	await RenderingServer.frame_post_draw

func run():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	g.testing = true
	b = g.get_node_or_null("HorrorDirector")
	if not is_instance_valid(b) or not is_instance_valid(b.chair) or not is_instance_valid(b.chair_body):
		print("FAIL unavailable scene or collision during import")
		quit(2)
		return
	seed_value = str(b.core.rng.seed)
	b.performance.connect(timeline)
	var probe := Probe.new()
	probe.bench = self
	probe.process_priority = 140
	probe.process_physics_priority = 140
	g.add_child(probe)
	RenderingServer.frame_post_draw.connect(after_draw)
	print("RENDER ",Engine.get_version_info().string," ",RenderingServer.get_video_adapter_name(),
		" ",root.size," seed=",seed_value," Hz=",Engine.physics_ticks_per_second)
	await wait(1.45)
	key(KEY_ENTER)
	await wait(1.2)
	key(KEY_E)
	await walk(0,9.46)
	await aim(g.GATE,0.45)
	check(g.action=="gate","gate")
	key(KEY_E)
	await wait(1.8)
	await walk(0,6.52)
	check(g.gate_open and not g.greeted,"entry")
	await walk(0,-1.92)
	await aim(SEAT)
	await wait(1.24)
	check(b.frame.seen.get("chair",0)>0 and b.frame.focus=="chair","initial memory")
	previous_chair = b.chair.transform
	phase = "memory"
	mark("established")
	await shot_frame("00_memory")
	await walk(0,1.65)
	await walk(0,-1.82)
	await aim(SEAT)
	await walk(-1.65,-1.86,true)
	await aim(SEAT,0.42)
	await wait(0.54)
	check(b.frame.visits.get("hall",0)==2 and b.frame.focus=="chair","revisit")
	check(not b.core.world.has("chair"),"chair already claimed")
	mark("returned")
	await shot_frame("01_baseline")
	spin_start = b.core.now
	phase = "spin"
	for mode in MODES:
		lens = mode[0]
		root.scaling_3d_scale = mode[1]
		for i in int(mode[2]):
			turn += 1
			var aim_at := TV if turn % 2 == 1 else SEAT
			var target := "tv" if turn % 2 == 1 else "chair"
			var old: Vector3 = -g.cam.global_basis.z
			var t: float = b.core.now
			await aim(aim_at,0.17)
			var degrees := rad_to_deg(old.angle_to(-g.cam.global_basis.z))
			var line := [turn,snappedf(t,0.001),snappedf(b.core.now,0.001),snappedf(degrees,0.01),
				g.cam.fov,root.scaling_3d_scale,target,b.frame.focus,b.frame.visible[target],b.frame.safe.chair]
			endpoints.append(line)
			check(degrees>135 and b.frame.focus==target and b.frame.visible[target],"endpoint "+str(line))
			check(is_equal_approx(g.cam.fov,lens) and absf(root.scaling_3d_scale-mode[1])<0.01,"mode")
			if i<2: await shot_frame("%02d_%s" % [turn+1,target])
			else: await RenderingServer.frame_post_draw
		print("MODE ",mode," last=",endpoints[-1])
	spin_end = b.core.now
	phase = "control"
	check(safe_ticks==0 and moved_ticks==0 and visible_ticks>0 and fast_ticks>30 and turn==30,"spin guard")
	print("TURNS 30, elapsed=",spin_end-spin_start," fast=",fast_ticks," visible=",visible_ticks,
		" safe=",safe_ticks," moves=",moved_ticks)
	lens = 66.0
	root.scaling_3d_scale = 1.0
	await wait(0.6)
	await shot_frame("32_after_spin")
	# Positive control: after the thirty turns, let the player look away
	# steadily. If random silence wins, ask through the guarded debug API.
	await aim(TV,0.7)
	await wait(1.45)
	var deadline: float = b.core.now + 38.0
	var offset := 0.10
	while not b.core.world.has("chair") and b.core.now < deadline:
		var why: String = b.core.reason("HD04")
		if why == "idle":
			# Remaining stationary suppresses ambient cues. Resume looking
			# at the screen within its bounds without turning back to the chair.
			await aim(TV+Vector3.UP*offset,0.65)
			offset *= -1.0
			continue
		if why == "" and b.frame.safe.chair:
			forced = b.core.force_event("HD04")
			break
		await wait(0.25)
	await wait(1.5)
	mark("control")
	check(changes.size()==1 and b.core.world.has("chair"),"positive control "+b.core.reason("HD04"))
	await shot_frame("33_control_tv")
	await aim(SEAT,0.7)
	await wait(0.9)
	await shot_frame("34_return")
	check(b.frame.focus=="chair" and b.frame.visible.chair and not b.frame.safe.chair,"return")
	check(pictures.size()==13,"picture count "+str(pictures))
	RenderingServer.frame_post_draw.disconnect(after_draw)
	var report := {
		"version":Engine.get_version_info().string,"game":ProjectSettings.get_setting("application/config/version"),
		"seed":seed_value,"gpu":RenderingServer.get_video_adapter_name(),"window":str(root.size),
		"physics_hz":Engine.physics_ticks_per_second,"fixed_fps":12,"modes":MODES,"visits":b.frame.visits,
		"spin_seconds":spin_end-spin_start,"spin_fast_ticks":fast_ticks,"spin_visible_ticks":visible_ticks,
		"spin_permitted_ticks":safe_ticks,"spin_moved_ticks":moved_ticks,"control_debug_trigger":forced,
		"changes":changes,"events":observed,"errors":errors,"pictures":pictures,
		"endpoint_fields":"turn,start,end,angle_deg,fov,scale,target,focus,visible_target,chair_safe",
		"endpoints":endpoints,
		"physics_fields":"t,phase,turn,fov,scale,rad_s,focus,chair_visible,chair_safe,guards,angle_deg,moved,turned,repeated_turn,active,coverage,reason",
		"physics":tick_rows,
		"render_fields":"frame,t,phase,turn,fov,scale,delta_deg,chair_deg,collider_deg,chair_in_tree,actor_in_tree,actor_base,grab",
		"renders":render_rows}
	var file := FileAccess.open(folder+"turns.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	file.close()
	print("PASS" if errors.is_empty() else "FAIL"," ticks=",tick_rows.size()," draws=",render_rows.size(),
		" pictures=",pictures.size()," control_debug=",forced," errors=",errors.size())
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)
