extends SceneTree

const Observer = preload("res://horror_director/grandmother.gd")
const Cast = preload("res://grandma.gd")
const Sound = preload("res://sound.gd")
const Home = preload("res://main.gd")
const DT := 1.0 / 60.0
# Host contact is offset from its spatial sound emitter. Pin the resting
# blade marker and gaze speed from grandma.gd independently of the modifier.
const REST_EDGE := Cast.BOARD + Vector3(0.023, 0.0023, 0.026)
const MAX_GAZE_SPEED := 1.48
var observer := Observer.new()
var cast := Cast.new()
var sound := Sound.new()
var cam := Camera3D.new()
var frame := {"stage":"1", "room":"yard", "position":Vector3(-0.83,1.61,3.25),
	"busy":[], "visible":{"grandma":true}, "focus":"grandma", "paused":false}
var rows := []
var errors := []
var results := []
var chops := 0
var board_cues := 0
var voice_cues := 0
var voice_left := 0.0
var speech := 0
var contact_error := 0.0
var wood: MeshInstance3D
var blade_gaps: Array[float] = []
var max_movement := 0.0
var max_gaze_step := 0.0
var modified_head := Quaternion.IDENTITY
var pose_frames := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)
		print("FAIL ", label)

func record(id: int, pre: String, steps: String, actual: String, ok: bool, partial := false) -> void:
	check(ok, str(id))
	var status := ("待验证" if partial else "通过") if ok else "未通过"
	print("%03d %s %s" % [id, status, actual])
	rows.append({"id":id, "scene":"Godot 物理试验台" if id in [49,77] else "首章灶房 · Godot 原班演员试验场",
		"pre":pre, "steps":steps, "actual":actual, "evidence":"game/horror_director/verification/grandma.log #%03d" % id, "status":status})

func _contact() -> void:
	chops += 1
	# The spatial mixer reuses the same players. Only a replacement of a
	# slot's spec counts as a new cue, even if its previous tail is audible.
	var old := []
	for slot in sound.slots:
		old.append(slot.spec)
	sound.chop()
	var count := 0
	for i in sound.slots.size():
		var slot: Dictionary = sound.slots[i]
		var spec: Dictionary = slot.spec
		if is_same(spec,old[i]) or spec.get("id","") != "chop":
			continue
		var source := Vector3(spec.x,spec.y,spec.z)
		var route := sound.route(cam.global_position,source)
		var player := slot.player as AudioStreamPlayer3D
		var clip := sound.load_clip(spec.id, spec.index)
		print("contact=",chops," slot=",i," wav=",sound.bank.chop[spec.index],
			" source=",source," via=",route.ids," active=",player.playing)
		if source.is_equal_approx(Cast.BOARD) and player.global_position.is_equal_approx(route.pos) \
				and player.playing and clip and clip.get_length() > 0 and player.stream == clip \
				and spec.group == "fx" and not spec.loop and not spec.local:
			count += 1
	check(count == 1, "exactly one board cue per contact")
	board_cues += count

func _speak() -> void:
	speech += 1
	cast.set_speaking(true)
	var voice := sound.play("grandma",0,Home.FACE)
	voice_left = sound.length("grandma")
	for slot in sound.slots:
		if slot.player == voice and slot.spec.get("event","") == "c1.grandma" and slot.spec.group == "voice" \
				and voice.playing and voice.stream and is_equal_approx(voice.stream.get_length(),voice_left) \
				and voice.global_position.is_equal_approx(sound.route(cam.global_position,Home.FACE).pos):
			voice_cues += 1
	print("speak turn=",cast.turn," clip=",sound.aliases.grandma," duration=",voice_left," voice_cues=",voice_cues)

# Measure the actual mesh at the instant of impact, not the audio anchor
# or the knife's authored pivot. A missing board intersection fails the check.
func measure_gap() -> float:
	var knife := cast.knife as MeshInstance3D
	if not wood or not knife: return INF
	var bottom := Vector3(0,INF,0)
	for vertex in knife.mesh.get_faces():
		var p := knife.global_transform * vertex
		if p.y < bottom.y: bottom = p
	var faces := wood.mesh.get_faces()
	var top := -INF
	for i in range(0,faces.size(),3):
		var hit = Geometry3D.ray_intersects_triangle(bottom+Vector3.UP,Vector3.DOWN,
			wood.global_transform*faces[i],wood.global_transform*faces[i+1],wood.global_transform*faces[i+2])
		if hit != null: top=maxf(top,hit.y)
	return bottom.y-top

func advance(count: int) -> void:
	for i in count:
		var before := cast.actor.global_position
		var previous := cast.gaze
		var hits := chops
		cast._update(DT)
		if voice_left > 0:
			voice_left -= DT
			if voice_left <= 0.0:
				cast.set_speaking(false)
		observer.tick(DT, frame)
		max_movement = maxf(max_movement, before.distance_to(cast.actor.global_position))
		max_gaze_step = maxf(max_gaze_step, absf(previous - cast.gaze))
		if hits < chops:
			var edge := cast.knife.global_transform * Vector3(0, 0.071, 0.014)
			contact_error = maxf(contact_error, edge.distance_to(REST_EDGE))
			blade_gaps.append(measure_gap()*1000.0)

func _run() -> void:
	print("Godot ", Engine.get_version_info().string, " / ", ProjectSettings.get_setting("application/config/version"),
		" / ", DisplayServer.get_name(), " / 60 Hz actor. Game assets + additive modifier, independent test harness.")
	var house := (load("res://assets/homestead.glb") as PackedScene).instantiate()
	root.add_child(house)
	wood = house.find_child("F_榆木砧板",true,false) as MeshInstance3D
	root.add_child(sound)
	root.add_child(cam)
	cam.position = frame.position
	cam.look_at(Cast.BASE + Vector3.UP * 1.4)
	sound.rng.seed = 724
	sound.space(cam.position,false,0.0)
	check(sound.loaded and sound.bank.has("chop") and sound.fire != null and sound.yard != null, "chapter mixer")
	print("mixer loaded=",sound.loaded," slots=",sound.slots.size()," dog=",sound.bank.has("dog"),
		" wind=",sound.yard!=null," fire=",sound.fire!=null)
	root.add_child(cast)
	cast.bind_kitchen(house)
	cast.set_process(false)
	cast.chop.connect(_contact)
	cast.speak.connect(_speak)
	observer.bind(cast)
	frame.grandma_heard = true
	observer.tick(DT, frame)
	for idx in [0, 0, 1, 1]:
		var previous_period := cast.period
		check(observer.begin("grandma_pause", 1.6, idx), "variant accepted")
		var expected := 0.44 if idx == 0 else 0.62
		check(is_equal_approx(previous_period - cast.period, expected), "replay variant %d" % idx)
		observer.end()
		check(is_equal_approx(cast.period, previous_period), "release beat")
	print("HD08 variant 0,0,1,1 replayed; expected holds 0.44,0.44,0.62,0.62; cancellation returns to original plateau.")
	frame.erase("grandma_heard")
	observer.bind(cast)
	observer._pose.modification_processed.connect(func():
		modified_head = cast.sk.get_bone_pose_rotation(cast.joints.head)
		pose_frames += 1)
	advance(90)
	record(41, "载入首章原宅、演员、菜刀和声源，未下达问候", "看向案板，按 60 Hz 驱动原演员 1.50 秒",
		"状态 %s，落刀 %d 次，开口 %d 次。" % [observer.state, chops, speech],
		observer.state == "cooking" and chops > 0 and speech == 0)
	check(not observer.begin("grandma_listen", 2.4), "idle must not cue listening")
	for i in 42:
		frame.position.x -= 0.02
		cam.position = frame.position
		advance(1)
	frame.visible.grandma = false
	frame.focus = ""
	cam.look_at(cam.position + Vector3.DOWN + Vector3.BACK * 0.1)
	var accepted := observer.begin("grandma_listen", 2.4, 1)
	advance(69)
	var base := cast.sk.get_bone_pose_rotation(cast.joints.head)
	await process_frame
	await process_frame
	var angle := rad_to_deg(base.angle_to(modified_head))
	record(42, "院内可闻半径内，无剧情占用", "先原地停留，再向门口走 0.84 m，检查侧耳叠加",
		"静止时拒绝，走近后接收 %s，骨骼修改器执行 %d 帧，头骨偏转 %.2f°。" % [accepted, pose_frames, angle],
		accepted and pose_frames > 0 and angle > 1 and angle < 15)
	record(47, "玩家已见过正常切菜且有接近脚步", "低头错开镜头，等待落刀后侧耳",
		"视线外进入 %s，身体未离开灶台，未触发问候。" % observer.state,
		observer.state == "listening" and cast.actor.position == Cast.BASE and not cast.requested)
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(observer.dump()))
	frame.paused = true
	observer.tick(600.0, frame)
	check(is_equal_approx(observer.dump().elapsed, snapshot.elapsed), "pause clock")
	frame.paused = false
	observer.restore(snapshot)
	advance(90)
	check(observer.effect.is_empty() and observer._pose.lean == 0, "restore and settle")
	frame.busy = ["phone"]
	advance(1)
	check(not observer.begin("grandma_pause", 1.6), "story wins")
	frame.busy = []
	advance(1)
	for i in 120:
		if Cast.BEATS[cast.beat] - cast.period < 0.25:
			break
		advance(1)
	frame.facts = ["heard_step"]
	advance(1)
	var initial := chops
	check(observer.begin("grandma_pause", 1.6), "pause accepted")
	frame.facts = []
	for i in 30:
		if chops > initial:
			break
		advance(1)
	var landed := chops
	var held := cast.knife.global_transform
	advance(24)
	var still := held.is_equal_approx(cast.knife.global_transform)
	record(43, "菜刀在空中，问候未开始", "申请停顿，等下一次落刀后连续观察 0.40 秒",
		"落板 %d 次，停顿中额外落刀 %d 次，刀具位姿保持 %s。" % [landed-initial, chops-landed, still],
		landed == initial + 1 and still and chops == landed)
	frame.visible.grandma = true
	frame.focus = "grandma"
	frame.room = "kitchen"
	cam.position = Vector3(-2.47, 1.61, 3.38)
	cam.look_at(Cast.BASE + Vector3.UP * 1.4)
	frame.position = cam.position
	var to_call := cast.gaze
	cast.greet()
	frame.busy = ["C104"]
	advance(300)
	var after_turn := chops
	var view_delta := cam.global_position-cast.actor.to_global(Vector3(0,1.412,0.147))
	var expected_yaw := clampf(wrapf(atan2(view_delta.x,view_delta.z)-Cast.END_YAW,-PI,PI),-0.86,0.86)
	var aim_error := absf(cast.gaze-expected_yaw)
	record(44, "主线在停顿中发出唯一问候指令", "观察端碗转身后 5 秒的注视变化",
		"开口 %d 次，朝向 %.2f rad，视线单帧最大 %.4f rad，落点角误差 %.5f rad。自然度待真人观察。" % [speech, cast.actor.rotation.y, max_gaze_step,aim_error],
		speech == 1 and is_equal_approx(cast.actor.rotation.y, Cast.END_YAW) and max_gaze_step <= MAX_GAZE_SPEED*DT+0.000001 and aim_error < 0.001, true)
	record(46, "连续观察原演员", "记录切菜、停顿、侧耳和转身期间各帧根节点位移",
		"最大位移 %.2f mm/帧，含端碗转身。" % (max_movement * 1000.0), max_movement < 0.005)
	advance(55)
	cam.position.x -= 0.32
	frame.position = cam.position
	advance(12)
	var correction := observer._pose.glance.length()
	record(45, "正常切菜和问候后看向玩家", "核对问候前视线，再横移 0.32 m 记录回望保持",
		"问候前跟随量 %.3f rad，问候后横移时短暂视线补偿 %.3f rad。" % [to_call,correction],
		is_zero_approx(to_call) and correction > 0.01)
	observer.restore(snapshot)
	advance(120)
	frame.busy = []
	advance(1)
	var suppressed := sound.play("chop2",-2.0,Sound.BOARD,.79) == null
	print("Blade vertex above board surface, mm: ", blade_gaps)
	var mesh_ok: bool = blade_gaps.size()==chops and not blade_gaps.is_empty() and blade_gaps.min() >= -0.1 and blade_gaps.max() < 1.0
	record(48, "绑定原演员、首章空间混音器和 WAV", "逐帧比对刀刃、混音槽、门洞传声、问候和停刀后的低调敲击请求",
		"落刀 %d 次，案板声源 %d 次。刀刃最低点距砧板表面最大 %.3f mm，动作目标误差 %.3f mm，问候 %d 次，额外敲击拦截 %s。未测声卡输出延迟。" % [chops,board_cues,blade_gaps.max() if blade_gaps else INF,contact_error*1000.0,voice_cues,suppressed],
		chops == board_cues and chops == after_turn and mesh_ok and contact_error < 0.001 and voice_cues == 1 and suppressed, true)
	var denied := 0
	for key in ["grandma_pause","grandma_listen","sleep.final","greet","dawn.answer"]:
		if not observer.begin(key, 2.0):
			denied += 1
	record(50, "问候已完成", "重读早期侧耳快照，尝试停刀、侧耳、问候及后章指令",
		"%d/5 个越界请求被拒绝，开口累计 %d 次。其余章节待实景核查。" % [denied,speech],
		denied == 5 and speech == 1 and cast.spoken and observer.effect.is_empty(), true)
	observer.bind(null)
	await _path_test()
	var folder := ProjectSettings.globalize_path("res://horror_director/verification")
	DirAccess.make_dir_recursive_absolute(folder)
	var out := FileAccess.open(folder.path_join("grandma_rows.json"), FileAccess.WRITE)
	out.store_string(JSON.stringify(rows, "\t", false))
	out.close()
	print("rows=", rows.size(), " errors=", errors)
	quit(0 if errors.is_empty() and rows.size()==11 else 1)

func box(body: PhysicsBody3D, size: Vector3, at: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	root.add_child(body)

func _path_test() -> void:
	var actor := CharacterBody3D.new()
	var player := CharacterBody3D.new()
	box(StaticBody3D.new(), Vector3(8,0.2,3), Vector3(12,-0.1,0))
	box(actor, Vector3(0.5,1.6,0.5), Vector3(10,0.803,0))
	box(player, Vector3(0.5,1.6,0.5), Vector3(12,0.803,0))
	await physics_frame
	observer.walk_finished.connect(func(result): results.append(result))
	var route := PackedVector3Array([Vector3(11,0.803,0)])
	observer.tick(DT, frame)
	check(not observer.request_walk(actor, route, 0.5), "no walking in kitchen performance")
	frame.stage = "2"
	observer.tick(DT, frame)
	check(not observer.request_walk(actor, PackedVector3Array([Vector3(11,3,0)]), 0.5), "vertical jump")
	check(not observer.request_walk(actor, route, INF), "non-finite speed")
	check(observer.request_walk(actor, route, 0.5), "approved route")
	var start := actor.global_position
	frame.paused = true
	observer.tick(600.0, frame)
	check(actor.global_position == start, "pause freezes motion")
	frame.paused = false
	var steps := 0
	while results.is_empty() and steps < 150:
		observer.tick(DT, frame)
		steps += 1
	record(49, "真实 CharacterBody3D 和水平地面，目标距离 1 m", "指定 0.5 m/s，按 60 Hz 扫掠至终点容差 4 cm",
		"走过 %.3f m，用时 %.3f s，结果 %s。待换后章正式角色和路线验证。" % [actor.position.x-10,steps*DT,results],
		results == ["arrived"] and steps*DT >= 1.9 and actor.position.x <= 11, true)
	route[0].x = 13.0
	check(observer.request_walk(actor, route, 0.8), "blocked route requested")
	for i in 220:
		observer.tick(DT, frame)
	var gap := player.position.x - actor.position.x
	record(77, "两个实体各宽 0.50 m，玩家堵住短廊", "尝试穿过玩家，保持阻挡超过 2 秒",
		"中心相隔 %.3f m，回调 %s，未移动玩家。待后章接入门口等候演出。" % [gap, results],
		results == ["arrived", "blocked"] and gap >= 0.5 and player.position.x == 12, true)
	check(observer.request_walk(actor, route, 0.8), "replan")
	frame.busy = ["story"]
	observer.tick(DT, frame)
	check(results.back() == "preempted", "story interrupts path")

