extends SceneTree
## Out-of-order host notifications and interrupted chapter checkpoints.
const Director := preload("res://horror_director/director.gd")
const HIDE := ["C509","C512","C601","C605","C606","C608"]
const HOLD := ["C509","C513","C602","C603","C605","C607","C608"]
var checks := 0
var errors := 0

func verify(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		print("FAIL ",note)

func send(d: Director, id: String, extra := "") -> bool:
	var e: Dictionary = d.catalog[id]
	var facts: Array = e.requires.duplicate()
	if extra!="": facts.append(extra)
	d.tick(0.2,{"stage":e.stages[0],"facts":facts,"room":e.room})
	return d.story(id)

func copy(d: Director) -> Director:
	var next := Director.new(2)
	verify(next.restore(JSON.parse_string(JSON.stringify(d.dump(),"",true,true))),"round trip")
	return next

func scenario(path: Array) -> void:
	var d := Director.new(1)
	var opposite := "decision_hold" if path==HIDE else "decision_hide"
	var fast := Director.new(3)
	verify(send(fast,"C509") and send(fast,path[1]) and not send(fast,"C511"),"no new waiting after choice")
	for i in path.size():
		var id: String = path[i]
		for j in range(i+1,path.size()):
			var future: String = path[j]
			var other := copy(d)
			verify(not send(other,future),"premature "+future+" before "+id+" "+path[1])
			var invalid := d.dump()
			invalid.story[future] = invalid.now
			var initial := d.dump()
			verify(not d.restore(invalid) and initial==d.dump(),"orphan restore "+future+" before "+id)
		if id in ["C605","C608"]:
			verify(not send(copy(d),id,opposite),"wrong branch on shared "+id)
		if i!=1:
			verify(not send(copy(d),"C511"),"late/early offer before "+id)
		else:
			verify(send(d,"C511"),"permitted waiting pose")
		verify(send(d,id),"accepted "+id+" "+path[1])
		d = copy(d)
	for i in range(1,path.size()):
		var invalid := d.dump()
		invalid.story[path[i]] = invalid.story[path[i-1]] - 0.1
		var initial := d.dump()
		verify(not d.restore(invalid) and initial==d.dump(),"reversed times "+path[i])
	var backwards := d.dump()
	backwards.story.C511 = backwards.now
	verify(not d.restore(backwards),"offer after choice")
	print("PATH ",path," failures_so_far=",errors)

func _initialize():
	scenario(HIDE)
	scenario(HOLD)
	print("checks=",checks," failures=",errors)
	quit(0 if errors==0 else 1)

