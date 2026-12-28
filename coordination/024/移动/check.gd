extends SceneTree

const Book = preload("res://night_book.gd")
const HZ := 60
var g
var patched := false
var by_distance := false
var failures := 0
var checks := 0
var results: FileAccess

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",label)

func key(code: int):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func wait_ticks(count: int):
	for i in count:
		await physics_frame

func stop():
	g.test_motion = Vector2.ZERO
	g.test_sprint = false

func locate(at: Vector3):
	stop()
	g.place(at,at+Vector3(0,1.61,-1))
	await wait_ticks(3)

func xz() -> Vector2:
	return Vector2(g.body.position.x,g.body.position.z)

# Measure first crossing from rest. Sample the final horizontal movement, not the requested pace.
func leg(label: String, at: Vector3, direction: Vector2, length: float, expected: float, sprint:=false):
	await locate(at)
	var origin := xz()
	var before: float = g.stride.stamina
	check(origin.distance_to(Vector2(at.x,at.z))<.01 and not g.locked,label+" start")
	g.test_motion = direction
	g.test_sprint = sprint
	var n := 0
	var travel := 0.0
	var speed := 0.0
	var peak := 0.0
	var prev := origin
	var run_ticks := 0
	while travel < length-.0001 and n<360:
		await physics_frame
		n += 1
		if g.stride.sprint:run_ticks += 1
		var pos := xz()
		travel = (pos-origin).dot(direction)
		speed = (pos-prev).dot(direction)*HZ
		peak = maxf(speed,peak)
		prev = pos
	stop()
	var after: float = g.stride.stamina
	print("LEG %s ch=%d pos=%s -> %s n=%d sec=%.4f v=%.4f peak=%.4f stamina=%.3f -> %.3f run=%d" % [label,g.chapter_id,origin,prev,n,n/60.0,speed,peak,before,after,run_ticks])
	results.store_csv_line(PackedStringArray([label,str(g.chapter_id),str(origin),str(prev),str(length),str(n),"%.4f"%(n/60.0),"%.4f"%speed,"%.4f"%peak,"%.3f"%before,"%.3f"%after,str(run_ticks)]))
	check(n<360 and absf(speed-expected)<.006,label+" speed or collision")
	if sprint:
		var cost := travel*100./31.5 if by_distance else n*100./420.
		check(run_ticks==n and absf(after-before+cost)<.002,label+" drain")
	else:
		check(run_ticks==0 and after>=before,label+" walk recovery")
	return peak

func lane():
	await leg("lane",Vector3(0,.03,55),Vector2.UP,10.,2.2)
	await locate(Vector3(0,.03,55))
	g.test_motion = Vector2.UP
	g.test_sprint = true
	await wait_ticks(60)
	var before: float = g.stride.stamina
	var at := xz()
	key(KEY_ESCAPE)
	await wait_ticks(60)
	check(g.mode=="pause" and g.stride.stamina==before and at==xz(),"pause freeze")
	key(KEY_ESCAPE)
	await wait_ticks(360)
	print("LANE stamina@1=%.3f paused=60t stamina@7=%.3f distance=%.4f" % [before,g.stride.stamina,55.-xz().y])
	if by_distance:
		check(absf(g.stride.stamina-(100.-(55.-xz().y)*100./31.5))<.005,"lane cost at 7 s")
		var count := 420
		while not g.stride.tired and count<450:
			await physics_frame
			count+=1
		var distance := 55.-xz().y
		print("EXHAUST ticks=%d sec=%.4f distance=%.4f" % [count,count/60.,distance])
		check(distance>=31.499 and distance<31.576,"31.5 m exhaustion within one tick")
	check(g.stride.tired and g.stride.stamina==0. and not g.stride.sprint,"lane exhaustion")
	stop()
	await wait_ticks(90)
	check(g.stride.stamina<.0001,"1.5 s delay")
	await wait_ticks(150)
	check(not g.stride.tired and is_equal_approx(g.stride.stamina,25.),"25% unlock")
	await wait_ticks(450)
	check(g.stride.stamina==100.,"full recovery")
	print("RECOVERY after 1.5/4/11.5s checked; current=%.3f"%g.stride.stamina)

func stores():
	var tested := {}
	for lot in g.village.addresses:
		if not lot[4]:continue
		var tag := "shop" if lot[0]>0 else "repair"
		tested[tag]=true
		var center := Vector3(lot[0],.02,lot[1])
		var inside := 1.8 if patched else 2.2
		await leg(tag+"_inside",center+Vector3.BACK*2.5,Vector2.UP,2.,inside)
		var peak: float = await leg(tag+"_enter",center+Vector3.BACK*4.,Vector2.UP,3.5,inside)
		check(absf(peak-2.2)<.006,tag+" outside approach")
		await leg(tag+"_leave",center+Vector3.BACK*.5,Vector2.DOWN,3.5,2.2)
		await leg(tag+"_run",center+Vector3.BACK*2.5,Vector2.UP,2.,4.5,true)
		g.test_motion = Vector2.UP
		g.test_sprint = true
		await wait_ticks(30)
		var at := xz()
		var before: float = g.stride.stamina
		await wait_ticks(120)
		check(at.distance_to(xz())<.001 and not g.stride.sprint and g.stride.stamina>before,tag+" counter")
		print("COUNTER ",tag," at=",at," 120t ",before," -> ",g.stride.stamina)
		stop()
		await wait_ticks(90)
	check(tested.has("shop") and tested.has("repair"),"both shop fixtures")

func verify_retry(label: String, expected: Vector3, wait: int):
	var before: float = g.stride.stamina
	await wait_ticks(wait)
	check(before<100. and before==g.stride.stamina,label+" freeze")
	key(KEY_R)
	await wait_ticks(45)
	print("RETRY %s %.3f -> %.3f pos=%s locked=%s" % [label,before,g.stride.stamina,g.body.position,g.locked])
	check(g.stride.stamina==100. and not g.stride.tired and not g.stride.sprint and not g.locked,label+" reset")
	check(xz().distance_to(Vector2(expected.x,expected.z))<.01,label+" checkpoint")

func home():
	g._gate_opened()
	g.leaf_l.rotation.y = PI*.495
	g.leaf_r.rotation.y = -PI*.495
	await leg("gate_in",Vector3(0,.02,10.1),Vector2.UP,4.,2.2)
	await leg("gate_out_run",Vector3(0,.02,6.1),Vector2.DOWN,4.,4.5,true)
	await leg("east_lane",Vector3(4.42,.02,1.22),Vector2.RIGHT,2.,2.2 if patched else 1.8)
	await leg("porch",Vector3(0,.19,.55),Vector2.UP,.36,2.2 if patched else 1.8)
	await leg("kitchen",Vector3(-2.65,.09,3.72),Vector2.DOWN,.60,1.8)
	await leg("hall",Vector3(0,.19,-.5),Vector2.UP,2.,1.8)
	await leg("yard_run",Vector3(0,.02,3.),Vector2.DOWN,2.,4.5,true)
	g.secret=preload("res://secret_call.gd").new()
	g.secret.begin(g)
	g.secret._caught()
	await verify_retry("call",Vector3(-.71,.015,3.24),40)
	check(g.secret.retries==1 and g.secret.mode=="home","call retry input")

func seams():
	await leg("pre_seam",Vector3(0,.02,5.5),Vector2.UP,2.,4.5,true)
	var before: float = g.stride.stamina
	for ch in [2,3]:
		g.next_chapter()
		await wait_ticks(2)
		print("SEAM check ch=",g.chapter_id," stamina=",g.stride.stamina," sprint=",g.stride.sprint)
		check(g.chapter_id==ch and g.stride.stamina==before and not g.stride.sprint,"seam "+str(ch))

func crouch_step(label: String, expected: float):
	key(KEY_C)
	var before: float = g.stride.stamina
	g.test_motion = Vector2.DOWN
	g.test_sprint = true
	await wait_ticks(12)
	var a := xz()
	await wait_ticks(6)
	var measured := (xz()-a).length()*10.
	print("LOW %s v=%.4f stamina=%.3f -> %.3f" % [label,measured,before,g.stride.stamina])
	check(absf(measured-expected)<.005 and not g.stride.sprint and g.stride.stamina>=before,label+" crouch")
	stop()
	key(KEY_C)

func vigil():
	g.start_from(3,{})
	check(g.stride.stamina==100.,"fresh chapter reset")
	await wait_ticks(5)
	var spawn: Vector3 = g.body.position
	await leg("vigil",spawn,Vector2.UP,1.1,1.8)
	await leg("vigil_run",spawn,Vector2.UP,1.4,4.5,true)
	var cp := Vector3(2.21,.19,-2.81)
	g.place(cp,g.part.corpse.mark.global_position)
	g.part.step=5
	g.part.start_action()
	var w=g.part.escape
	g.body.rotation.y=0.
	await crouch_step("wake",.54)
	w._caught()
	await verify_retry("wake",cp,70)
	check(w.retries==1 and w.phase=="scar","wake retry input")

func tape():
	g.start_from(4,{})
	await wait_ticks(5)
	var p=g.part
	var spawn: Vector3=g.body.position
	check(p.state=="bedroom" and spawn.z>1.3,"bedroom spawn")
	await leg("bedroom_door",spawn,Vector2.RIGHT,1.1,1.8 if patched else 2.2)
	await leg("bedroom",spawn,Vector2.UP,1.5,1.8)
	await leg("bedroom_run",spawn,Vector2.UP,1.9,4.5,true)
	var before: float = g.stride.stamina
	p.found.tape=true
	g.place(Vector3(24,.01,.79),p.POINTS.door)
	key(KEY_E)
	check(p.state=="hall" and g.stride.stamina==before,"bedroom to hall carry")
	await leg("tape_hall",Vector3(0,.19,-.5),Vector2.UP,2.,1.8)
	await leg("tape_run",Vector3(0,.19,-.5),Vector2.UP,2.,4.5,true)
	g.place(Vector3(-1.83,.19,-2.2),p.TV)
	key(KEY_E)
	check(p.state=="film","film input")
	await wait_ticks(4)
	key(KEY_Q)
	var q=p.puzzle
	q._state("listen",q.DECK)
	g.body.rotation.y=0.
	await crouch_step("tape",.73)
	q.feet=g.body.position+Vector3(.55,0,0)
	q.facing=Vector3.LEFT
	q._state("chase",g.body.position)
	q.age=.6
	q._sense(1./HZ)
	check(q.mode=="caught" and g.locked,"tape caught")
	await verify_retry("tape",Vector3(-1.83,.19,-2.2),40)
	check(q.retries==1 and q.mode=="still","tape retry input")

func run():
	var args := OS.get_cmdline_user_args()
	if args.size()!=4 or args[0]!="--night-test" or DisplayServer.get_name()!="headless":
		quit(2)
		return
	var tag := args[2]
	var out := args[3].replace("\\","/")
	patched = tag in ["patch","live"]
	by_distance = tag=="live"
	Book.test_path = out.path_join(tag+".cfg")
	if FileAccess.file_exists(Book.test_path):
		quit(2)
		return
	results = FileAccess.open(out.path_join(tag+".csv"),FileAccess.WRITE)
	results.store_line("leg,chapter,from_xz,to_xz,target_m,ticks,s,final_mps,peak_mps,start_pct,end_pct,sprint_ticks")
	var script: Script
	if tag=="patch":
		script = load(out.path_join("game/main.gd"))
		script.take_over_path("res://main.gd")
	set_meta("again",true)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	if tag!="live":check(g.has_method("_outdoors")==patched,"script variant")
	check(g.testing and g.book.path==Book.test_path and g.hud.phone and Engine.physics_ticks_per_second==HZ,"isolated play")
	print("BEGIN ",tag," book=",g.book.path," build=",ProjectSettings.get_setting("application/config/version"))
	key(KEY_E)
	await physics_frame
	await lane()
	await stores()
	await home()
	await seams()
	await vigil()
	await tape()
	results.close()
	print("DONE %s checks=%d failures=%d" % [tag,checks,failures])
	quit(1 if failures else 0)
