extends SceneTree
const C = preload("supper_clues.gd")
var total := 0
var failed := 0
func check(ok: bool, label: String):
	total += 1
	if not ok: failed += 1
	print("PASS " if ok else "FAIL ", label)

func _initialize():
	var clean := C.begin({})
	var phone := {"phone_seen":true,"phone_escapes":1,"phone_retries":2,"suspicion":2,"visited":{"window":true}}
	var alert := C.begin(phone)
	var retry := C.begin({"phone_retries":1})
	check(clean.opening == "rice" and clean.window == 4.4 and not clean.retry_help, "old checkpoint defaults")
	check(alert.opening == "wrist" and is_equal_approx(alert.window,3.4) and alert.retry_help, "seen + escape shortens window; retry gives help")
	check(retry.opening == "rice" and retry.window == clean.window and retry.retry_help, "retry erased exposure; no invented knowledge")
	check(C.begin({"phone_escapes":1}).opening == "door", "escape without seeing phone is not phone exposure")
	var s := C.advance(alert,0,"screen",true)
	var tv := C.advance(s,1.4,"drop",true,1.0)
	print("TV ",s," -> ",tv)
	check(tv.route == "tv" and tv.phase == "done" and tv.event == "pickup_tv", "A: face turned; pick up")
	check(C.advance(tv,0,"drop",true).event == "" and tv.event == "pickup_tv", "edge event, input immutable")
	var blind := C.advance(s,0.1,"drop",true,0.16)
	check(blind.phase == "blocked" and blind.event == "wrist_stop", "switch alone cannot grant safety")
	var expiry := C.advance(s,4.0)
	check(expiry.phase == "ready" and expiry.event == "look_back" and expiry.misses == 0, "missed window costs opportunity only")
	check(C.advance(expiry,0,"drop",true,1.0).phase == "blocked", "stale head sample cannot bypass timeout")
	check(C.advance(s,1.1,"screen",true).seconds < s.seconds, "spamming switch cannot extend distraction")
	check(C.advance(clean,600.0).phase == "ready", "ten minutes of staring never auto-advances")
	check(C.advance(clean,0,"drop",true,0.0,false,false).route == "occluded", "no wrist interception without sight")
	var eyes := Vector3(-1.38,1.265,-2.49)
	var viewer := Vector3(-1.344,1.72,-1.32)
	var gaze := Transform3D(Basis.IDENTITY,viewer).looking_at(eyes)
	var bowl := C.raised_pose(gaze)
	var guard := C.bowl_blocks(eyes,viewer,bowl)
	var off := C.bowl_blocks(eyes,viewer,bowl.translated(Vector3.RIGHT * 0.1))
	check(guard and not off, "B: on-axis rice bowl blocks gaze; 10 cm sideways exposes it")
	check(not C.bowl_blocks(eyes,viewer,bowl.translated(Vector3.UP * 0.3)), "too high")
	check(not C.bowl_blocks(eyes,viewer,bowl.translated(viewer-eyes)), "behind viewer")
	check(C.bowl_blocks(Vector3(-1,.04,0),Vector3(1,.04,0),Transform3D.IDENTITY), "horizontal segment")
	check(C.bowl_blocks(Vector3(0,1,0),Vector3(0,-1,0),Transform3D.IDENTITY), "vertical segment")
	var points := {"mine":Vector3(-1.333,.933,-1.896), "face":eyes,"drop":Vector3(-1.11,.196,-1.61),"screen":Vector3(-2.935,1.25,-2.2)}
	for id in ["mine","face","drop"]:
		check(C.aimed(gaze.looking_at(points[id]),points) == id,"unambiguous target from table: "+id)
	check(C.aimed(gaze.looking_at(points.screen),points) == "", "screen unreachable from far side")
	var near_tv := Transform3D(Basis.IDENTITY,Vector3(-2.514,1.72,-1.413)).looking_at(points.screen)
	check(C.aimed(near_tv,points) == "screen" and C.aimed(near_tv,{}) == "", "near switch vs blocked switch")
	var lift := C.advance(clean,0,"mine",true)
	var rim := C.advance(lift,0,"face",true)
	var success := C.advance(rim,10,"drop",true,0,guard)
	print("BOWL ",rim," -> ",success)
	check(success.route == "bowl" and success.event == "pickup_bowl", "B: stable bowl has no timer")
	check(C.advance(rim,0,"mine",true).phase == "ready", "voluntary lower")
	var miss := C.advance(rim,0,"drop",true,0,off)
	check(miss.phase == "blocked" and miss.misses == 1 and miss.pressure == 1,"offset rim -> caught at wrist")
	for i in 100: miss = C.advance(miss,.1,"drop",true)
	check(miss.phase == "blocked" and miss.misses == 1, "100 repeated grabs cannot pass or stack suspicion")
	check(C.commit(miss,phone) == phone,"no early checkpoint")
	check(C.suspend(s).phase == "ready" and C.suspend(rim).phase == "ready" and C.suspend(miss).phase == "blocked", "pause/exit cancels transient poses only")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(C.suspend(miss)))
	var back := C.advance(restored,0,"mine",true)
	var retry_tv := C.advance(back,0,"screen",true)
	var recovered := C.advance(retry_tv,1.5,"drop",true,1.0)
	print("RECOVERY ",miss," -> ",back," -> ",retry_tv," -> ",recovered)
	check(back.event == "hands_back" and retry_tv.seconds < clean.window and recovered.phase == "done", "recover by returning hands and changing strategy")
	var out := C.commit(recovered,phone)
	check(out.suspicion == 3 and out.supper_trial.misses == 1 and out.supper_trial.route == "tv", "one added suspicion after recovery")
	check(C.commit(recovered,out) == out and not out.has("replaced") and not out.has("hooked"), "idempotent, never sets ending or hook")
	out.visited.window = false
	check(phone.visited.window and phone.suspicion == 2 and out.phone_seen and out.phone_retries == 2 and out.phone_escapes == 1, "other investigation and phone facts preserved, no alias")
	for choice in [true,false]:
		var original := {"replaced":choice,"hooked":false,"suspicion":0}
		var after := C.commit(success, original)
		check(after.replaced == choice and not after.hooked and after.suspicion == 0, "leave outcome intact: "+str(choice))
	var ids := {}
	for card in C.CLUES: ids[card.id] = card.chapter
	check(ids.size() == 6 and ids.values() == [1,2,3,4,5,6],"six unique chapter cards")
	for fps in [30,60,120]:
		var sim := C.advance(alert,0,"screen",true)
		var weight := 0.0
		for frame in range(2 * fps):
			weight = move_toward(weight,1.,1.6/fps)
			sim = C.advance(sim,1.0/fps)
		check(C.advance(sim,0,"drop",true,weight).route == "tv","exposed route at 2 s / %d FPS" % fps)
	# 原游戏 head 高 1.61，堂屋地面约 .19。既试直立也试低头的 .08 下沉。
	var upright := Vector3(-1.344,1.8,-1.32)
	var level := Transform3D(Basis.IDENTITY,upright).looking_at(eyes)
	var anchor := C.raised_pose(level)
	check(C.aimed(level.looking_at(points.drop),points) == "drop" and C.bowl_blocks(eyes,upright,anchor), "upright table camera can target drop and cover eyes")
	check(C.bowl_blocks(eyes, viewer, anchor.translated(viewer-upright)), "rim follows head translation during natural bow")
	var tv_too_late := C.advance(C.advance(alert,0,"screen",true),3.7,"drop",true,0.0)
	var tv_same_time := C.advance(C.advance(clean,0,"screen",true),3.7,"drop",true,1.0)
	check(tv_same_time.route == "tv" and tv_too_late.phase == "blocked", "same 3.7 s attempt: phone exposure changes usable opportunity")
	var switched := C.advance(tv_too_late,0,"mine",true)
	for point in ["mine","face","drop"]: switched = C.advance(switched,0,point,true,0,guard)
	check(switched.route == "bowl" and switched.misses == 1, "recovery works from TV to bowl as well")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		var stages := {}
		for entry in catalog: stages[entry.id] = entry.stages
		for card in C.CLUES:
			var matches := true
			for ref in card.refs:
				if not stages.get(ref,[]).has(str(card.chapter)): matches = false
			check(matches,"chapter reference check " + card.id + " " + str(card.refs))
	print("RESULT checks=%d passed=%d failed=%d" % [total,total-failed,failed])
	quit(1 if failed else 0)

