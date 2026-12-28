extends SceneTree

var g
var failures := 0

func _initialize():
	run.call_deferred()

func test(what,ok):
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func key(k, pressed=true):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = pressed
	g._input(e)

func button(b, pressed=true):
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = pressed
	g._input(e)

func tick(seconds):
	for i in roundi(seconds*60):
		g.part.tick(1./60.)
		g.hud.tick(1./60.)

func shot(label):
	if "--pictures" not in OS.get_cmdline_user_args():
		return
	g.hud.queue_redraw()
	for i in 3:
		await RenderingServer.frame_post_draw
	var picture = root.get_texture().get_image()
	picture.resize(960,540)
	picture.save_jpg(ProjectSettings.globalize_path("res://../tools/sleep/"+label+".jpg"),0.95)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.testing=true
	g.set_mode("play")
	for replace in [true,false]:
		g.trace={"suspicion":0 if replace else 2}
		g.book.replay=not replace
		g._enter(5)
		test("replay",g.part.replay==not replace and (g.part.door_open>0)==not replace)
		test("wardrobe",g.part.visitor.actor.find_child("Work apron",true,false)!=null)
		for tw in get_processed_tweens():
			tw.kill()
		g.hud.fade=0
		if replace:await shot("message")
		key(KEY_E)
		key(KEY_E,false)
		if replace:
			button(MOUSE_BUTTON_RIGHT)
			tick(3.6)
			await shot("slit")
			for i in 8:button(MOUSE_BUTTON_WHEEL_UP)
			tick(1.2)
			await shot("door")
			tick(7.8)
			await shot("side")
		else:tick(12.6)
		test("cover",g.part.phase=="cover")
		key(KEY_Q)
		tick(0.92)
		key(KEY_Q,false)
		test("watch",g.part.phase=="watch")
		tick(5.3)
		if replace:await shot("face")
		print("observed ",g.part.detected," eye ",g.part.visitor.eye," cam ",g.cam.global_position)
		tick(6.7)
		test("choice",g.part.phase=="choice")
		if replace:await shot("choice")
		test("test branch",g.part.detected==replace)
		if not replace:
			tick(1.8)
			test("coaxing",g.part.coaxed)
		var other = KEY_Q if replace else KEY_E
		key(other)
		tick(1.1)
		key(other,false)
		tick(0.65)
		test("cancel",g.part.phase=="choice" and not g.trace.has("replaced"))
		key(KEY_E if replace else KEY_Q)
		tick(1.62)
		if replace:await shot("clasp")
		test("choice result",g.part.phase=="ending" and g.trace.get("replaced")==replace)
		if replace:
			button(MOUSE_BUTTON_RIGHT,false)
			test("closed",g.part.opening==0.)
			button(MOUSE_BUTTON_RIGHT)
			tick(.20)
			test("narrow",g.part.opening>0. and g.part.opening<.24)
			button(MOUSE_BUTTON_RIGHT,false)
		tick(4.5)
		test("advance",g.changing)
		await process_frame
	print("Sleep tests failures ",failures)
	quit(1 if failures else 0)
