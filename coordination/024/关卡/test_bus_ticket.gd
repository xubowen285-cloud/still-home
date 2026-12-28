extends SceneTree
# Synthetic key events enter the real main/village handlers. Locations match the shelter.
const SIGN := Vector3(-1.02,.01,52.73)
const SHELTER := Vector3(-2.95,.01,53.25)
const ROAD := Vector3(0,.01,42.)
var g
var v
var b
var failed:=0
var checks:=0

func _initialize():call_deferred('run')
func check(ok:bool,label:String):
	checks+=1
	if ok:return
	failed+=1
	print('FAIL ',label,' action=',g.action,' cursor=',v.cursor,' hint=',g.hud.hint,' sub=',g.hud.sub,' pins=',b.pins,' note=',b.note)
func advance(n:int):
	for i in n:g._process(.04)
func tap(code:=KEY_E):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
func move(feet:Vector3,target:Vector3):
	g.place(feet,target)
	advance(2)
func start():
	g=load('res://main.gd').new()
	root.add_child(g)
	g.testing=true
	g.set_process(false)
	g.set_physics_process(false)
	g.begin()
	v=g.village
	b=v.bus_ticket
	g.hud.fade=0.
	check(not b.input(KEY_T) and b.hint()=='' and not b.use(),'phone wins')
	tap()
	advance(3)
	check(b.ready_to_play and b.stops.size()==8,'live station geometry')
	check(b.end_time==1060 and b.board.text.ends_with('17:40'),'original notice')
	check(b.schedule==PackedInt32Array([1015,1020,1025,1035,1040,1050,1055,1060]),'8 stop reverse schedule')
	print('ROUTE map=',b.stops,' schedule=',b.schedule)
func visit_notice():
	move(SIGN,v.NOTICE)
	check(v.cursor=='bus' and g.action=='lane','original sign')
	tap()
	check(b.seen_sign and g.visited.has('lane_bus') and g.hud.sub.contains('从头到尾只有我'),'sign read preserves line/visit')
func route():
	move(SHELTER,b.MAP)
	check(v.cursor=='route' and g.action=='lane','map ray')
	tap();advance(1)
	check(b.unfolded and not g.locked,'map open no lock')
func draw_one_frame(label:String):
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	if DisplayServer.get_name()!='headless':
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		check(image.save_png('res://'+label+'.png')==OK,'image '+label)
func skipped():
	start()
	var before:Dictionary=g.trace.duplicate(true)
	move(ROAD,g.GATE)
	check(b.ordinary and not b.punched and g.hud.sub.contains('边角'),'walk by without solving')
	advance(80);move(SIGN,v.NOTICE);move(ROAD,g.GATE)
	check(g.hud.sub_left<=0. and g.trace==before,'ordinary line does not loop or write')
	move(Vector3(0,.01,9.46),g.GATE)
	check(g.action=='gate' and not g.changing,'gate accessible on skip')
	print('ROUTE skipped trace=',g.trace,' gate=',g.action)
	g.free()
func run():
	if not 'StillHome_Ticket24_' in OS.get_user_data_dir():
		print('FAIL isolated project required');quit(1);return
	skipped()
	start()
	var before:Dictionary=g.trace.duplicate(true)
	var flat:PackedVector2Array=b.stops.duplicate()
	for i in flat.size():flat[i]=Vector2(flat[i].x,0.)
	check(b.timetable(flat,1060)[0]==1025,'flat line changes answer')
	check(b.timetable(b.stops,1065)[4]==1045,'new terminal time changes answer')
	move(Vector3(-1.45,.01,52.75),b.MAP)
	check(b.hint()=='','cannot open through sign')
	move(Vector3(-4.83,.01,53.),b.MAP)
	check(b.hint()=='' and not b.use(),'cannot use through wall')
	move(SHELTER,v.NOTICE);tap()
	check(not b.seen_sign,'back of sign is not evidence')
	route()
	for i in 4:tap(KEY_RIGHT)
	tap(KEY_T);advance(8)
	for i in 4:tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(b.note.contains('绿牌') and not g.trace.has(b.KEY) and b.errors==0,'even correct guesses require sign')
	move(ROAD,g.GATE)
	check(not b.unfolded and not b.input(KEY_ENTER),'walk away closes comparisons')
	advance(110)
	move(Vector3(7.83,.01,36.6),v.repair.TICKET)
	check(v.cursor=='repair' and not b.input(KEY_2),'repair slip remains reachable')
	tap()
	check(g.trace.get('repair_slip',false) and not g.trace.has(b.KEY),'repair does not solve bus')
	move(Vector3(-8.68,.01,17.68),v.repair.ROW);tap();tap(KEY_2)
	check(v.repair.claimed and g.trace.borrowed_lamp,'repair hotkey still works')
	tap(KEY_L)
	check(not v.repair.light.visible,'torch not captured')
	print('ROUTE incomplete errors=',b.errors,' repair=',v.repair.claimed)
	g.free()
	start()
	visit_notice();advance(120);route()
	await draw_one_frame('front')
	tap(KEY_ENTER)
	check(b.note.contains('纸背') and b.errors==0,'face not yet turned')
	for i in 3:tap(KEY_RIGHT)
	tap(KEY_T);advance(8)
	for i in 3:tap(KEY_LEFT)
	check(b.pins==[3,4] and b.flipped,'manual reversed placement')
	tap(KEY_ENTER)
	check(b.errors==1 and b.pins==[3,7] and b.note.contains('先后') and g.trace==before,'wrong chronology and reset active clip')
	for i in 12:tap(KEY_ENTER)
	check(b.errors==1 and not b._solved(),'no repeated validation spam')
	advance(16)
	for i in 4:tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(b.errors==2 and b.pins==[0,3] and b.note.contains('同一个站'),'same station deduction')
	advance(16)
	tap(KEY_ESCAPE);advance(4);tap(KEY_ESCAPE)
	check(g.mode=='play' and b.pins==[0,3],'esc preserves selection')
	tap();advance(1)
	check(not b.unfolded and not b.input(KEY_T),'put away')
	route();tap(KEY_T);advance(8)
	for i in 4:tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(b._solved() and b.pins==[4,3] and b.note.contains('早了5分钟'),'correct time comparison')
	before[b.KEY]=true
	check(g.trace==before and not g.locked and not g.changing,'only independent key written')
	await draw_one_frame('aligned')
	tap(KEY_RIGHT);tap(KEY_ENTER);tap(KEY_T)
	check(b.pins==[4,3] and b.face==1 and b.errors==2,'recheck cannot change solution')
	g.hud.say('reserved',1.0)
	move(ROAD,g.GATE)
	check(g.hud.sub=='reserved' and b.echo_delay<0.,'protected subtitle')
	advance(27)
	check(b.echo_delay>=0. and not b.punched,'first punch')
	advance(20)
	check(b.punched and not b.ordinary and g.hud.sub.contains('多了一个孔'),'second punch after leaving')
	advance(110);route()
	check(b.punched and b._solved() and b.face==1,'second hole on return')
	await draw_one_frame('return')
	move(ROAD,g.GATE);advance(24)
	check(g.hud.sub_left==0. and g.trace==before,'no repeated punch')
	move(Vector3(0,.01,9.46),g.GATE)
	check(g.action=='gate','gate accessible solved')
	print('ROUTE recovered pins=',b.pins,' errors=',b.errors,' extra_hole=',b.punched,' gate=',g.action,' trace=',g.trace)
	check(g.book.checkpoint(2,g.trace),'isolated checkpoint')
	var book=load('res://night_book.gd').new()
	book.open(false)
	check(book.entry.state==g.trace,'trace roundtrip')
	g.start_from(2,book.entry.state)
	advance(2)
	check(b.hint()=='' and not b.input(KEY_RIGHT) and not b.use() and g.part.step==0,'no action in supper')
	g.queue_free()
	for i in 6:await process_frame
	print('RESULT checks=',checks,' failed=',failed)
	quit(1 if failed else 0)
