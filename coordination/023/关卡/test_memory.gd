extends SceneTree
var g
var m
var checks:=0
var failed:=0
const STEP:=Vector3(.30,.19,.91)
func _initialize():call_deferred('run')
func check(ok:bool, name:String):
	checks+=1
	if not ok:
		failed+=1
		print('FAIL ',name,' chapter=',g.chapter_id,' hint=',m.hint(),' sub=',g.hud.sub)
func advance(n:int):
	for i in n:g._process(.04)
func tap():
	var e:=InputEventKey.new()
	e.keycode=KEY_E
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
func aim(pos:Vector3,feet:=STEP):
	g.place(feet,pos)
	advance(2)
func open(ch:int,data:Dictionary):
	g.start_from(ch,data)
	g.hud.fade=0.
	g.hud.sub_left=0.
	advance(1)
func inspect_chapters(data:Dictionary, marked:bool):
	open(2,data)
	check(m.today.visible==marked and m.extra.visible==marked and m.old_lines.visible,'second chapter fresh pair')
	check(m.extra.position==Vector3.ZERO and m.extra.get_child(0).position.y>m.today.get_child(0).position.y,'extra line above original')
	aim(m.HIGH)
	advance(16)
	check(m.studied==marked,'gaze event only on marked route')
	check(g.part.step==0,'no supper progression')
	open(4,data)
	check(not m.visible,'no door in bedroom')
	var part=g.part
	for id in ['glass','tape','door','tv']:
		var feet:Vector3={'door':Vector3(24,.01,.79),'tv':Vector3(-1.88,.19,-2.2)}.get(id,Vector3(24.3,.01,-.66))
		aim(part.POINTS[id],feet);tap();advance(24 if id=='glass' else 1)
	advance(114)
	check(part.state=='film' and not m.echoed,'playing has no echo')
	tap()
	g.hud.say('protected',1.)
	advance(12)
	check(not m.echoed and g.hud.sub=='protected','subtitle priority')
	var time:float=part.seconds
	var film_nodes:int=part.film.get_child_count()
	advance(30)
	check(m.echoed==marked and (m.echo_left>0.)==marked,'pause responds only when marked')
	check(is_equal_approx(time,part.seconds) and part.film.get_child_count()==film_nodes,'1988 recording unchanged')
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	tap();advance(12);tap();advance(120)
	check(m.echo_left<=0. and m.echoed==marked,'second pause does not replay echo')
	open(5,data)
	check(m.thought==marked and g.part.phase=='phone','inner text before closing eyes')
	if marked:check(g.hud.sub.contains('刻痕'),'thought readable')
	g.hud.say('reserved',.3)
	advance(60)
	check(g.hud.sub=='reserved','thought not repeated')
	check(not g.trace.has('replaced') and g.trace.suspicion==0,'independent memory flag')
	print('ROUTE marked=',marked,' paired=',m.extra.visible,' echo=',m.echoed,' thought=',m.thought)
func run():
	if not 'StillHome_Tape23_' in OS.get_user_data_dir():
		print('FAIL isolated test project required');quit(1);return
	g=load('res://main.gd').new()
	root.add_child(g)
	g.testing=true
	g.set_process(false)
	g.set_physics_process(false)
	g.begin()
	g.hud.phone=false
	g.hud.fade=0.
	g.hud.sub_left=0.
	m=g.memory_chain
	check(m!=null,'attached by main')
	aim(m.LOW,Vector3(.1,.19,-.68))
	check(m.hint()=='' and not m.use(),'no through-wall action')
	aim(m.HIGH)
	check(m.hint()=='' and not m.use(),'cannot accidentally cut before inspection')
	aim(m.LOW)
	check(g.action=='memory' and m.hint().contains('旧刻痕'),'host interaction routing')
	tap();tap()
	check(m.inspected and not g.trace.has(m.MARK),'double E does not opt in')
	var untouched:Dictionary=g.trace.duplicate(true)
	advance(82)
	aim(m.HIGH)
	check(m.hint().contains('会出声'),'risk advertised')
	g.hud.say('test line',2.)
	check(not m.use() and g.hud.sub=='test line','existing speech protected')
	g.hud.sub_left=0.
	g.can_call=true
	g.secret=preload('res://secret_call.gd').new()
	g.secret.begin(g)
	advance(2)
	tap()
	check(g.trace.get(m.MARK,false) and m.today.visible and not m.extra.visible,'one adult mark')
	check(g.secret.mode=='listen' and g.secret.last_source=='height_mark' and g.secret.lead.distance_to(m.SOUND_ORIGIN)<.001,'sound drives actual AI')
	advance(48)
	check(g.secret.mode=='inspect','investigating grounded position')
	g.hud.sub_left=0.
	check(m.hint().contains('刚刻') and m.use() and m.today.get_child_count()==1,'no duplicate cut')
	var marked:Dictionary=g.trace.duplicate(true)
	check(g.book.checkpoint(2,marked),'save in temporary profile')
	var book=load('res://night_book.gd').new()
	book.open(false)
	check(book.entry.state.get(m.MARK,false),'independent key roundtrip')
	await inspect_chapters(untouched,false)
	await inspect_chapters(book.entry.state,true)
	print('RESULT checks=',checks,' failed=',failed)
	quit(1 if failed else 0)
