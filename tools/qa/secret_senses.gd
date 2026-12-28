extends SceneTree
# Exercise the shipping scene. Only the player is placed at fixture coordinates.
const Main=preload('res://main.tscn')
const START=Vector3(0,.012,3.27)
const DOOR=Vector3(-.96,.012,3.81)
const WALL=Vector3(-.96,.012,1.1)
const OUT=Vector3(1.98,.012,9.38)
const DIR='res://../qa/天亮/感知/'
var g
var s
var current=''
var failures=[]
var checks=[]
var trajectory=[]
var previous=Vector3.ZERO
var max_step=0.
var clock=0.
var last_mode=''
var elapsed=0.

func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	var row='%s   %s   %s'%['PASS' if ok else 'FAIL',current,label]
	checks.append(row);print(row)
	if not ok:failures.append(row)
func wait(t:float):await create_timer(t,true).timeout
func key(k):
	var e=InputEventKey.new();e.keycode=k;e.pressed=true;g._input(e)
func place(p:Vector3,look:Vector3=Vector3(0.,1.52,9.7)):
	g.place(p,look)
	print('FIXTURE ',current,' player=',p,' aim=',look)
func _process(dt):
	if s==null or not is_instance_valid(g):return false
	max_step=maxf(max_step,s.feet.distance_to(previous));previous=s.feet
	clock+=dt
	if clock>=.20 or last_mode!=s.mode:
		trajectory.append([current,snappedf(s.elapsed,.001),s.mode,str(s.feet),str(g.body.position),str(s.lead),str(s.sight),s.last_source,s.visible_player(),g.calling,paused])
		clock=0.;last_mode=s.mode
	return false
func until_mode(mode:String,seconds:float):
	for i in ceili(seconds*30.):
		if s.mode==mode:return true
		await wait(.03)
	return s.mode==mode
func setup(label:String):
	if is_instance_valid(g):
		s=null
		g.queue_free()
		await process_frame;await process_frame
	current=label
	g=Main.instantiate()
	g.book.path=DIR+'isolated_%d_%s.cfg'%[OS.get_process_id(),label]
	root.add_child(g);current_scene=g;g.testing=true
	g.hud.sel=g.title_choices().find('推门回家')
	await wait(1.3);key(KEY_ENTER);await wait(1.2);key(KEY_E)
	place(Vector3(0,.02,9.43),g.GATE);await wait(.28);key(KEY_E);await wait(1.9)
	place(Vector3(-2.42,.09,3.24),g.FACE)
	for i in 200:
		if g.secret!=null:break
		await wait(.1)
	check(g.gate_open and g.greeted and g.secret!=null and g.can_call,'actual greeting and phone unlocked')
	if not g.secret:quit(2);return
	s=g.secret;previous=s.feet;last_mode='';clock=0.
func walk_case(sprint:bool):
	await setup('run' if sprint else 'walk')
	place(START);await wait(.12)
	g.test_sprint=sprint;g.test_motion=Vector2(0,-1)
	for i in 90:
		if g.body.position.z>4.05:break
		await physics_frame
	g.test_motion=Vector2.ZERO;g.test_sprint=false;await wait(.20)
	print('SOUND ',current,' actual=',g.body.position,' last_source=',s.last_source,' lead=',s.lead)
	check(g.body.position.z>4.0,'moved on foot beyond step distance')
	if not sprint:
		check(s.mode=='home' and s.last_source=='','G007 ordinary walk at home is not a sprint cue')
	else:
		check(s.mode=='listen' and s.last_source=='run','G007 sprint at same start creates audible lead')
		var heard:Vector3=s.lead
		place(OUT);await wait(.15)
		check(await until_mode('inspect',3.),'G008 investigate audible lead')
		await wait(.46)
		var frozen=[s.feet,s.age,s.elapsed,s.lead,g.body.position]
		key(KEY_ESCAPE);await wait(1.28)
		check(paused and frozen==[s.feet,s.age,s.elapsed,s.lead,g.body.position],'pause freezes pursuit, player and timers')
		key(KEY_ESCAPE);await wait(.34)
		check(not paused and s.feet.distance_to(frozen[0])>.1,'resume investigation')
		check(await until_mode('search',10.),'G008 search at heard location')
		check(s.feet.distance_to(heard)<.36 and s.lead.distance_to(heard)<.01,'G014 no silent update to new player location')
func lure():
	await setup('stone')
	place(Vector3(0,.02,6.32),Vector3(-.74,0.,3.28));await wait(.26)
	key(KEY_Q);var landing:Vector3=s.lure_pos
	check(s.lure_time>0. and s.mode=='home','G007 no noise before stone lands')
	await wait(.46)
	check(s.last_source=='stone' and s.mode=='listen' and s.lead.distance_to(landing)<.01 and s.lead.distance_to(g.body.position)>1.5,'G014 Q tracks landing, not thrower')
	check(await until_mode('search',10.),'G008 stationary thrower leads to search')
	check(s.feet.distance_to(landing)<.38 and not s.discovered,'G008 investigates stone without finding stationary thrower by fiat')
func behind_wall():
	await setup('wall')
	place(WALL);await wait(.22);key(KEY_F);await wait(1.89)
	var direct:Vector3=(g.body.position-s.feet).normalized()
	print('WALL dot=',s.facing.dot(direct),' visible=',s.visible_player(),' confidence=',s.confidence)
	check(s.facing.dot(direct)>.8 and s.last_source=='dial','G012 caller in front and audible')
	check(g.calling and not s.visible_player() and not s.exposure and not s.discovered and s.confidence==0.,'G012 wall blocks recognition while ringing')
	key(KEY_TAB);await wait(.15)
	check(g.can_call and not g.calling and not g.light.phone and not g.dialing and s.cancelled==1,'Tab releases call state')
	place(OUT);await wait(.14);key(KEY_F);await wait(.12)
	check(g.calling and g.dialing and g.attempt==3,'F redials after Tab')
	for i in 300:
		if g.answered or not g.calling:break
		await wait(.1)
	check(g.answered and g.sound.seen.has('c1.father') and g.sound.seen.has('c1.father2'),'redial completes with both father cues')
func exposed(branch:int):
	await setup(['hold','east','west'][branch])
	place(DOOR);await wait(.21);key(KEY_F)
	var initial:Vector3=s.feet
	check(await until_mode('chase',4.),'G009 exposed call triggers chase')
	check(s.visible_player() and s.discovered and s.exposure and s.cancelled==1 and not g.calling and not g.light.phone,'G009 detection interrupts call')
	await wait(.78)
	check(s.feet.distance_to(initial)>.3,'G009 actual pursuit displacement')
	if branch==0:
		check(await until_mode('caught',4.),'G010 standing in sight results in capture')
		return Vector3.INF
	var seen:Vector3=s.sight
	place(OUT if branch==1 else Vector3(-1.98,.012,9.38))
	check(await until_mode('lost',1.),'G010 occlusion loses target')
	check(not s.visible_player() and s.lead.distance_to(seen)<.01 and s.sight.distance_to(seen)<.01,'G014 last lead remains pre-occlusion position')
	check(await until_mode('search',6.),'G011 checks last known position')
	var stop:Vector3=s.feet
	print('LAST_SEEN ',current,' sight=',seen,' search=',stop,' distance=',seen.distance_to(stop))
	check(stop.distance_to(seen)<.35 and s.lead.distance_to(g.body.position)>4.,'G011 last known point reached without silent retarget')
	check(await until_mode('return',8.),'G011 search resolves')
	check(await until_mode('home',8.),'G011 resumes work')
	check(s.escapes==1 and not s.alert and g.can_call and s.feet.distance_to(initial)<.01,'G011 one escape and available phone')
	key(KEY_F);await wait(.18)
	check(g.calling and g.dialing,'F after escaping')
	return stop
func run():
	print('ENGINE ',Engine.get_version_info().string,' HEADLESS ',DisplayServer.get_name())
	await walk_case(false);await walk_case(true);await lure();await behind_wall();await exposed(0)
	var east:Vector3=await exposed(1)
	var west:Vector3=await exposed(2)
	check(east.distance_to(west)<.025,'G014 opposite hidden positions keep same search endpoint')
	print('MAX_ACTOR_FRAME_DISPLACEMENT_M ',max_step)
	check(max_step<=.04,'G013 position continuity at fixed 60 fps')
	var data={'checks':checks,'failures':failures,'peak_step_m':max_step,'columns':['fixture','elapsed','mode','actor','player','lead','sight','heard','visible','calling','paused'],'trajectory':trajectory}
	var file=FileAccess.open(DIR+'senses.json',FileAccess.WRITE)
	file.store_string(JSON.stringify(data,'\t'));file.close()
	print('RESULT checks=',checks.size(),' errors=',failures.size(),' records=',trajectory.size())
	s=null;g.queue_free();await process_frame;await process_frame
	quit(0 if failures.is_empty() else 1)
