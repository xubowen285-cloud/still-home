extends "res://horror_director/tests/route.gd"
## Chapter-one A/B fixture. Run once with --control and once without it.
## The route helper drives test_motion, aim and Home._input. No teleport,
## hero/scene progress assignment, direct prop rotation or collision edits.

var control := false
var checks := 0
var actions := []
var nodes := []
var probes := {}
var branch := ""
var checkpoints := {}
var baseline := {}
var persistent := {}


func verify(condition: bool, label: String) -> void:
	checks += 1
	check(condition,label)


func point(name: String, x: float, z: float, reverse := false) -> void:
	await walk(x,z,reverse)
	var pos: Vector3 = g.body.position
	var distance := Vector2(pos.x-x,pos.z-z).length()
	verify(distance<0.20 and g.body.is_on_floor(),name+" capsule reached requested location")
	nodes.append({"id":name,"x":pos.x,"y":pos.y,"z":pos.z,"time":snappedf(b.core.now,0.01),"error_m":distance})
	print("STEP ",name," ",pos," offset=",snappedf(distance,0.001)," m")


func interact(id: String) -> void:
	var ok: bool = g.action==id and not g.hud.hint.is_empty()
	print("INPUT E ",id," actual=",g.action," hint=",g.hud.hint," room=",b.frame.room," at=",g.body.position)
	verify(ok,"expected E offer "+id)
	if not ok:
		return
	key(KEY_E)
	actions.append(id)
	await wait(0.16)
	if g.MEMORIES.has(id):
		verify(g.visited.has(id) and g.hud.sub==g.MEMORIES[id][2],"host memory and subtitle "+id)
		var event := "kitchen_window" if id=="window" else id
		verify(b.frame.interactions.get(event,0)==1,"sensor history "+event)
		print("MEMORY ",id," ",g.hud.sub)


func actor_probe(label: String, direction: Vector3) -> void:
	# Query the same capsule used by Home without displacing it. The mesh can
	# rotate, but it must still stop us and leave the tested path alongside.
	var hit := KinematicCollision3D.new()
	var start: Transform3D = g.body.global_transform
	start.origin.y+=0.04
	var blocked: bool = g.body.test_move(start,direction,hit)
	var shape: Object = hit.get_collider_shape() if blocked else null
	probes[label]={"blocked":blocked,"travel_m":hit.get_travel().length() if blocked else -1.0,
		"body":str(hit.get_collider().name) if blocked else "",
		"chair":shape==b.chair_body}
	verify(blocked and hit.get_travel().length()>0.05,"solid projected capsule contact "+label)
	if label=="chair":
		verify(shape==b.chair_body,"actual bamboo chair collider")
	if label=="cotton_frame":
		verify(shape==g.physics.get_node("Homestead/T023_Cotton"),"actual cotton divider collider")
	print("PROBE ",label," ",probes[label])


func pose() -> Dictionary:
	return {"chair":b.chair.transform,"collision":b.chair_body.transform,"pane":b.pane.transform}


func intact(label: String) -> void:
	var current := pose()
	for k in current:
		verify(current[k].is_equal_approx(persistent[k]),"persistent "+k+" at "+label)
	if control:
		verify(b.core.world.is_empty(),"baseline still unchanged at "+label)
	else:
		verify(b.core.world.has("window") and b.core.world.has("chair"),"both fields still recorded at "+label)
	checkpoints[label]={"time":b.core.now,"state":b.core.world.duplicate()}


func prepare() -> void:
	baseline=pose()
	await point("storefront",0,39.8)
	await point("old_locust",0,33.9)
	await point("village_road",0,19.1)
	await point("road",0,9.48)
	await aim(g.GATE,0.48)
	await interact("gate")
	await wait(1.6)
	verify(g.gate_open and not g.opening,"real gate reached open pose")
	await point("hall_first",0,-1.92)
	await aim(g.PHOTO)
	await wait(4.3)
	verify(g.seen and not g.prayed,"portrait recognized, offering still available")
	await aim(Vector3(3.178,0.57,-2.25))
	await wait(0.8)
	await point("window_side",2.22,-1.98)
	await aim(Vector3(1.8,1.65,0.1))
	await wait(0.8)
	await aim(g.PHOTO)
	await wait(0.75)
	await aim(Vector3(1.8,1.65,0.1))
	await wait(0.8)
	verify(b.frame.seen.get("chair",0)>=1 and b.frame.seen.get("window",0)>=2,"chair memory and second east-window view")
	print("PRE HD09 seen=",b.frame.seen," focus=",b.frame.focus," safety=",b.core.reason("HD09",true))
	if not control:
		verify(b.core.force_event("HD09"),"fixture asks director for HD09")
	await wait(3.7)
	await point("window_clear",0,-1.98)
	await point("porch",0,1.24)
	await point("hall_again",0,-1.86)
	await point("tv_side",-1.72,-1.82)
	await aim(g.MEMORIES.tv[0])
	await wait(1.2)
	# The longer village approach can put a spoken hint here. Wait for the real
	# dialogue lock to clear before requesting a cue in the changed branch.
	if g.hud.sub_left>0.:await wait(g.hud.sub_left+.25)
	print("PRE HD04 visits=",b.frame.visits," safety=",b.core.reason("HD04",true)," blocked=",b.frame.blocked.chair)
	verify(b.frame.safe.get("chair",false) and b.frame.visits.hall>=2,"hidden swept area on revisit")
	if not control:
		verify(b.core.force_event("HD04"),"fixture asks director for HD04")
	await wait(1.6)
	persistent=pose()
	for k in persistent:
		verify(baseline[k].is_equal_approx(persistent[k])==control,"A/B precondition "+k)
	if not control:
		verify(is_equal_approx(b.core.world.get("window",-1.0),deg_to_rad(4.0)) and
			b.core.world.get("chair",0.0)>=deg_to_rad(12.0),"both real event endpoints reached")
	verify(b.core.active.is_empty(),"nothing active at reachability start")
	intact("after_setup")
	print("SETUP ",branch," world=",b.core.world," chair_deg=",rad_to_deg(b.core.world.get("chair",0.0)),
		" window_deg=",rad_to_deg(b.core.world.get("window",0.0)))


func examine_hall() -> void:
	await interact("tv")
	await point("radio",-2.10,-3.35)
	await aim(g.MEMORIES.radio[0])
	await interact("radio")
	await point("incense",0,-3.32)
	await aim(g.PHOTO)
	await interact("altar")
	await wait(4.2)
	verify(g.prayed and g.incense._offered and g.bow<0.001 and b.core.story_seen.has("H102"),"offering and recovery completed")
	verify(b.frame.interactions.get("altar",0)==1,"one incense interaction")
	await point("table_clear",0,-2.59)
	await point("coffin_by_chair",2.22,-2.65)
	await aim(g.MEMORIES.coffin[0])
	await interact("coffin")
	await point("chair_aisle",2.22,-2.24)
	actor_probe("chair",Vector3(1.28,0,0))
	await point("east_window",2.22,-0.64)
	await aim(Vector3(1.80,1.64,0.10))
	actor_probe("wall_below_east_pane",Vector3(0,0,1.18))
	verify(b.frame.focus=="window","original east window sight target remains observable")
	actor_probe("cotton_frame",Vector3(-1.2,0,0))
	await point("east_exit",2.15,-1.92)
	await point("curtain_end",1.20,-1.92)
	await point("hall_exit",0,-1.42)
	await point("yard",0,3.27)
	verify(b.frame.room=="yard","left hall through central doorway")
	intact("yard")


func finish_chapter() -> void:
	await point("well",1.95,3.34)
	await aim(g.MEMORIES.well[0])
	await interact("well")
	await point("yard_center",0,3.30)
	await point("kitchen_window",-1.15,2.73)
	await aim(g.MEMORIES.window[0])
	await interact("window")
	await point("kitchen_door",-1.27,3.25)
	await point("kitchen",-2.42,3.25)
	await aim(g.FACE)
	verify(g.greeted and b.frame.room=="kitchen","physical kitchen entry and greeting")
	for i in 160:
		if g.can_call:
			break
		await wait(0.1)
	verify(g.can_call and g.cast.spoken and voices==1,"one live greeting finished and unlocked phone")
	intact("kitchen")
	await point("back_out",0,3.25,true)
	verify(g.secret!=null and not g.answered,"secret phone enabled")
	await point("gate_approach",0,6.32)
	await point("gate_exit",0,9.38)
	await point("wall_cover",1.98,9.38)
	verify(not g.in_yard and not g.calling and g.can_call,"cover outside gate")
	key(KEY_F)
	actions.append("dial_F")
	verify(g.calling and g.dialing and g.attempt==1,"first and only F call accepted")
	for i in 180:
		if g.answered or not g.calling:break
		await wait(0.25)
	await wait(2.6)
	verify(g.answered and not g.calling and not g.changing and not g.secret.exposure,"unexposed call complete outside yard")
	verify(g.sound.seen.has("c1.father") and g.sound.seen.has("c1.father2"),"both father lines")
	await point("gate_return",0,9.38,true)
	await point("yard_return",0,5.25,true)
	verify(g.answered and g.in_yard and not g.changing and not g.supper_called,"awaiting kitchen gaze")
	await aim(Vector3(-2.04,1.6,2.0),0.31)
	for i in 20:
		if g.supper_called:break
		await wait(0.05)
	verify(g.supper_called and not g.calling and not g.changing and g.chapter_id==1,"kitchen gaze invites the player to walk into the hall")
	await point("porch_return",0,1.04)
	verify(g.supper_called and not g.changing and g.chapter_id==1,"chapter one remains active on the porch")
	for id in ["C101","C103","H102","C104","C105","C106","C107","C108"]:
		verify(b.core.story_seen.has(id),"host notification "+id)
	for id in g.MEMORIES:
		verify(g.visited.has(id),"retained memory "+id)
	verify(actions==["gate","tv","radio","altar","coffin","well","window","dial_F"],"full ordered E and F history")
	verify(b.core.active.is_empty() and b.modulation.is_empty(),"no stuck cue")
	intact("end")


func run() -> void:
	if "--routes-023" in OS.get_cmdline_user_args():
		folder=ProjectSettings.globalize_path("res://../qa/村路碰撞/")
		DirAccess.make_dir_recursive_absolute(folder)
	control="--control" in OS.get_cmdline_user_args()
	branch="control" if control else "changed"
	output=folder+"reachability_"+branch
	print("060 ",branch," ",Engine.get_version_info().string," ",DisplayServer.get_name())
	print("真实 Home，自动脚本通过 test_motion 驱动移动，模拟视角、E 和 F。未写入坐标、章节、访问记录、道具或碰撞。")
	print("两轮均关闭自然抽签。仅变化轮用调试命令申请 HD09、HD04，由真实感知、导演、门槛和执行器处理。")
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.testing=true
	g.book=load("res://night_book.gd").new()
	g.book.open(true)
	g.hud.sel=g.title_choices().find("推门回家")
	b=g.get_node("HorrorDirector")
	b.core.tuning.chance.fill(0.0)
	b.performance.connect(timeline)
	g.cast.speak.connect(func():voices+=1)
	await wait(1.5)
	key(KEY_ENTER)
	await wait(0.9)
	key(KEY_E)
	await prepare()
	if errors.is_empty():
		await examine_hall()
	if errors.is_empty():
		await finish_chapter()
	var data := {"branch":branch,"version":Engine.get_version_info().string,"renderer":DisplayServer.get_name(),
		"seed":str(b.core.rng.seed),"forced":[] if control else ["HD09","HD04"],"mode":g.mode,
		"checks":checks,"errors":errors,"route":nodes,"interaction_order":actions,"probes":probes,
		"persistent":checkpoints,"events":observed,"voices":voices,"visited":g.visited,"history":b.frame.get("history",[])}
	var final_world:Dictionary=b.core.world.duplicate(true)
	if errors.is_empty():
		await walk(0,-.82)
		await wait(1.35)
		verify(g.chapter_id==2 and not is_instance_valid(b) and not g.save_error and g.body.position.z<-.65,"walk to chapter 2 and cleanup")
		verify(not g.physics._covers.visible and g.physics.get_node("Homestead/T023_Cotton").disabled,"chapter two clears the first chapter divider")
	data.chapter=g.chapter_id
	data.checks=checks
	if not control and FileAccess.file_exists(folder+"reachability_control.json"):
		var base: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder+"reachability_control.json"))
		var aligns: bool=base.get("chapter",0)==2 and base.errors.is_empty() and base.interaction_order==actions and base.route.size()==nodes.size()
		var max_distance := 0.0
		if aligns:
			for j in nodes.size():
				var p: Dictionary=nodes[j]
				var q: Dictionary=base.route[j]
				aligns=aligns and p.id==q.id
				max_distance=maxf(max_distance,Vector3(p.x,p.y,p.z).distance_to(Vector3(q.x,q.y,q.z)))
		verify(aligns and max_distance<0.20,"matched control route and interactions")
		data.comparison={"matched":aligns,"max_waypoint_difference_m":max_distance}
		data.checks=checks
		print("AB ",data.comparison)
	var file := FileAccess.open(output+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"\t"))
	file.close()
	print("RESULT ",branch," checks=",checks," errors=",errors," mode=",g.mode," actions=",actions," nodes=",nodes.size()," world=",final_world)
	quit(1 if errors.size()>0 else 0)
