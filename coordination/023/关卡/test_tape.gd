extends SceneTree
# Real host, 25 Hz tape and synthetic input. Pixel probes are read from the
# existing 640×480 film references, independently of the hit-test method.
var g
var p
var q
var failed:=0
var checks:=0
var voice_count:=0
var phase_log:=[]
const TV_FEET:=Vector3(-1.88,.19,-2.2)
const DT:=.04

func _initialize():call_deferred('run')
func check(ok:bool, desc:String):
	checks+=1
	if not ok:
		failed+=1
		print('FAIL ',desc,' ',p.state,' t=',p.seconds,' mode=',q.mode,' pos=',g.body.position)
func key(k:int,down:=true):
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	g._input(e)
func tap(k:=KEY_E):
	key(k)
	key(k,false)
func frames(count:int):
	for j in count:
		var old:String=p.state
		var prev:Vector3=q.feet
		g._process(DT)
		if old=='film' and p.state=='voice':voice_count+=1
		if prev.distance_to(q.feet)>1.44*DT:check(false,'unphysical search step')
		if not q.mode in phase_log:phase_log.append(q.mode)
func visit(id:String):
	var foot:Vector3={'bed':Vector3(23.98,.01,.18),'door':Vector3(24,.01,.79),'tv':TV_FEET}.get(id,Vector3(24.3,.01,-.66))
	g.place(foot,p.POINTS[id])
	frames(1)
	check(p._target()==id,'actual interaction ray '+id)
	tap()
	frames(23 if id=='glass' else 1)
func begin(replaced:bool,skip:=false):
	voice_count=0
	phase_log=[]
	g.start_from(4,{'suspicion':2,'replaced':replaced,'other':{'unrelated':7}})
	p=g.part
	q=p.puzzle
	visit('glass')
	if not skip:
		for id in ['bed','bracelet','photo']:visit(id)
	for id in ['tape','door','tv']:visit(id)
	check(p.state=='film','film starts')
func first_pass():
	frames(126)
	tap(KEY_SPACE)
	var t:float=p.seconds
	var lum:float=p.tvglow.light_energy
	frames(10)
	check(p.paused and p.seconds==t and p.tvglow.light_energy==lum,'pause freezes actual CRT and spill')
	tap(KEY_SPACE)
	frames(550)
	check(voice_count==1 and q.played and p.state=='hall' and not g.locked,'single V09 then hall')
	check(is_equal_approx(p.tvglow.light_energy,.006),'blackout')
	check('door' in phase_log,'visitor walked to doorway')
	for i in 10:tap()
	check(not g.changing and not q.solved and p.state=='film','E spam cannot solve')
func back_to(seconds:float):
	if not p.paused:tap(KEY_SPACE)
	key(KEY_R)
	for i in 160:
		if p.seconds<=seconds+.061 or p.state!='film':break
		frames(1)
	key(KEY_R,false)
	frames(1)
	check(absf(p.seconds-seconds)<.09 and p.paused and p.state=='film','seek '+str(seconds))
func mark(k:int, point:Vector2):
	var e:=InputEventMouseMotion.new()
	e.relative=(point-q.pointer)*1.6
	g._input(e)
	tap(k)
	print('MARK %.2f '%p.seconds,k-KEY_1+1,' point=',q.pointer,' accepted=',q.pins.get(k-KEY_1,{}).get('hit','missing'))
func label_all(wrong:=false):
	back_to(14.25)
	mark(KEY_3,Vector2(163,142) if wrong else Vector2(301,254))
	frames(20)
	back_to(10.4)
	mark(KEY_2,Vector2(397,369))
	frames(20)
	back_to(5.32)
	mark(KEY_1,Vector2(287,190))
	check(q.pins.size()==3 and q.compared,'three marks after meaningful rewind')
func finish(replaced:bool):
	tap(KEY_F)
	check(q.solved and p.state=='after' and not g.locked,'solution releases camera')
	check(not p.player.playing and voice_count==1,'no V09/loop duplication')
	tap()
	check(g.changing and g.trace.get('old_tape',false) and g.trace.get('rewatched',false),'normal chapter handoff')
	check(g.trace.replaced==replaced and g.trace.suspicion==2 and g.trace.other.unrelated==7,'preserve both branch values')
	g._cross(1.)
	check(g.chapter_id==5 and g.part.phase=='phone' and g.physics._stalk_body.collision_layer==0,'real chapter five and collision cleanup')
func walk(to:Vector3):
	for i in 110:
		var pos:Vector3=g.body.position
		if pos.distance_to(to)<.015:break
		g.body.move_and_collide(pos.move_toward(to,1.02*DT)-pos)
		frames(1)
	check(g.body.position.distance_to(to)<.03,'walk around TV '+str(to))
func run():
	if not 'StillHome_Tape23_' in OS.get_user_data_dir():
		print('FAIL isolated test project required');quit(1);return
	print('Isolated user directory confirmed')
	g=load('res://main.gd').new()
	root.add_child(g)
	g.testing=true
	g.set_process(false)
	g.set_physics_process(false)
	begin(false,true)
	await physics_frame
	first_pass()
	back_to(14.25)
	mark(KEY_3,Vector2(300,254))
	check(q.pins.is_empty(),'unseen bracelet cannot be used')
	var original=p.film
	tap(KEY_Q);tap(KEY_Q)
	check(p.state=='bedroom' and not g.locked,'reopen room to inspect skipped items')
	for id in ['photo','bed','bracelet','bed','door','tv']:visit(id)
	check(p.film==original and p.paused,'no duplicate film instance')
	key(KEY_R);frames(2);tap(KEY_ESCAPE);tap(KEY_ESCAPE);key(KEY_R,false)
	check(not p.rewind and g.mode=='play','ESC cancels held rewind')
	tap(KEY_SPACE);frames(160)
	check(p.paused and p.seconds==19.5 and voice_count==1,'replay ends silently')
	label_all()
	check(q.mistakes==0 and not q._danger(),'careful rewind stays quiet')
	finish(false)
	print('ROUTE correct checks=',checks,' failed=',failed)
	begin(true)
	await physics_frame
	first_pass();label_all(true);tap(KEY_F)
	check(q.mode=='listen' and q.mistakes==1 and q.lead==q.DECK and not g.locked,'wrong wrist starts search of deck')
	tap();tap(KEY_Q)
	check(p.state=='hall' and not g.trace.has('old_tape'),'cannot bypass active search')
	frames(315)
	check(q.mode=='caught' and g.locked and 'chase' in phase_log,'remaining in view causes capture')
	tap(KEY_R)
	check(q.retries==1 and q.pins.size()==3 and not g.locked and not q._danger() and p.state=='hall','checkpoint keeps pins')
	frames(32)
	check(not q._danger(),'no immediate recapture')
	tap();tap(KEY_SPACE);frames(240);tap(KEY_SPACE)
	back_to(14.25);mark(KEY_3,Vector2(301,254))
	finish(true)
	print('ROUTE wrong/capture/retry checks=',checks,' failed=',failed)
	begin(false)
	await physics_frame
	first_pass();label_all(true);tap(KEY_F)
	tap(KEY_C)
	walk(Vector3(-2.60,.19,-3.035));walk(Vector3(-3.33,.19,-3.025))
	check(q.crouch and q.lead==q.DECK,'quiet diversion preserves sound source')
	frames(425)
	check(not q._danger() and 'search' in phase_log and not 'caught' in phase_log,'real TV occlusion, search clears')
	walk(Vector3(-2.60,.19,-3.035));walk(TV_FEET)
	g.place(TV_FEET,p.TV);tap();tap(KEY_SPACE);frames(410)
	key(KEY_R);frames(132);key(KEY_R,false)
	check(q.mode=='listen' and q.mistakes==1,'sustained rewind attracts another search')
	print('ROUTE wrong/cover/re-alert checks=',checks,' failed=',failed)
	p.cleanup()
	print('RESULT checks=',checks,' failed=',failed)
	quit(1 if failed else 0)
