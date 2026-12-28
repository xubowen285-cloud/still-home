extends SceneTree

func _initialize():
	call_deferred('verify')

func verify():
	var g=load('res://main.tscn').instantiate()
	root.add_child(g)
	g.testing=true
	g.book=load('res://night_book.gd').new()
	g.book.open(true)
	var main={'suspicion':1,'prayed':false}
	if not g.book.checkpoint(3,main):
		quit(1)
		return
	g.hud.sel=g.title_choices().find('从晚饭开始')
	var e=InputEventKey.new()
	e.keycode=KEY_ENTER
	e.pressed=true
	g._input(e)
	if not g.book.standalone or g.chapter_id!=2 or not g.trace.get('prayed'):
		quit(2)
		return
	var test=load('res://night_test.gd').new()
	g.add_child(test)
	await test.run(g)
	var saved=load('res://night_book.gd').new()
	saved.open(true)
	if test.failed or saved.entry.get('state')!=main or not saved.extra.is_empty() or not saved.history.is_empty():
		quit(3)
		return
	print('PASS MEAL title to ending, preserved main save and no unlock')
