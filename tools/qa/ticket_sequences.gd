extends SceneTree
# Local state-machine stress. The actor is placed at the map as a fixture.
# This is separate from the independent first-person walk through the village.
const Guard=preload("res://../tools/qa/stress_guard.gd")
const Main=preload("res://main.tscn")
const KEYS=[KEY_LEFT,KEY_RIGHT,KEY_T,KEY_ENTER,KEY_KP_ENTER]
var rng:=RandomNumberGenerator.new()
var g
var t
var steps:=0
var rejects:=0
var attempts:=0
var paused_checks:=0

func _initialize():
	if not Guard.isolate():quit(17);return
	run.call_deferred()

func bad(row,msg):
	print("FAIL ",row," ",msg)
	quit(2)

func press(code):
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	g._input(ev)
	steps+=1

func run():
	rng.seed=241228
	g=Main.instantiate()
	root.add_child(g)
	current_scene=g
	g.testing=true
	g.book.open(true)
	for i in 25:await process_frame
	if not g.testing or not g.book.path.begins_with("user://night-check-"):bad(0,"slot");return
	press(KEY_ENTER)
	press(KEY_E)
	t=g.village.bus_ticket
	g.place(Vector3(-2.94,.04,53.24),t.MAP)
	for i in 8:await process_frame
	if not t._near_map() or g.action!='lane':bad(0,"map");return
	for row in 1000:
		g.trace.erase(t.KEY)
		t.unfolded=false
		t.seen_sign=rng.randi_range(0,1)==1
		t.flipped=false
		t.face=0
		t.errors=0
		t.pins=[0,7]
		t.click_rest=0.
		if not t.use():bad(row,"open");return
		var n:=rng.randi_range(8,45)
		for j in n:
			var k:int=KEYS[rng.randi_range(0,4)]
			t.tick(rng.randf_range(.01,.71))
			var expected:bool=t._solved() or (k in [KEY_ENTER,KEY_KP_ENTER] and t.seen_sign and t.flipped and t.click_rest<=0. and t.pins==[4,3])
			press(k)
			if expected!=t._solved() or t.pins.min()<0 or t.pins.max()>7:bad(row,"state");return
			if j==4 and row%4==0:
				var old=t.pins.duplicate()
				press(KEY_ESCAPE)
				press(KEY_RIGHT)
				press(KEY_ESCAPE)
				if t.pins!=old or g.mode!='play':bad(row,"paused");return
				paused_checks+=1
			if j==6:
				if not t.use() or t.unfolded or not t.use():bad(row,"reopen");return
		rejects+=t.errors
		if not t._solved():
			attempts+=1
			# The reading itself is tested in walk_test, here only the clue flag varies.
			t.seen_sign=true
			t.tick(.6)
			press(KEY_T)
			for side in 2:
				if t.face!=side:press(KEY_T)
				var delta:int=[4,3][side]-t.pins[side]
				for j in absi(delta):press(KEY_RIGHT if delta>0 else KEY_LEFT)
			press(KEY_ENTER)
		if not t._solved():bad(row,"recovery");return
		press(KEY_LEFT)
		if t.pins!=[4,3]:bad(row,"solved edit");return
		if row%20==19:await process_frame
	print("PASS TICKET RANDOM cases=1000 seed=241228 keys=",steps," rejected=",rejects," recovery=",attempts," pause=",paused_checks)
	quit()
