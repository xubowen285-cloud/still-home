extends "res://test_wake.gd"
# Only after the unchanged test has reached the fourth chapter. Does not run in shipped code.
func finish():
	var playing:=[]
	for s in g.sound.slots:
		if s.player.playing:playing.append(s.spec.get('id','?'))
	print('BEFORE EXIT active=',playing,' escape tickets=',w._owned,' chapter=',g.chapter_id)
	check(w._owned.is_empty() and g.chapter_id==4,'all escape tickets released')
	g.ambient=false
	g.sound.stop_all()
	for i in 12:await process_frame
	check(g.sound.slots.all(func(s):return s.spec.is_empty() and not s.player.playing),'drained mixer')
	print('AFTER EXIT DRAIN remaining=0')
	super.finish()
