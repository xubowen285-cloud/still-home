extends SceneTree
## Deliberately drop checkpoint fields while retaining the corresponding event log.
const Director := preload("res://horror_director/director.gd")
var total := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		errors += 1
		print("FAIL ",label)

func reject(data: Dictionary, label: String) -> void:
	var target := Director.new(17)
	target.story("C102")
	var initial := target.dump()
	check(not target.restore(data) and target.dump()==initial,label)

func _initialize() -> void:
	var d := Director.new(19)
	d.tuning.chance = [0,1.0,1.0,1.0,1.0,0]
	var input := {"room":"yard","stage":"1","seen":{"gate":1},"flags":["turned"],"visits":{"yard":2}}
	d.tick(0.10049,input)
	check(d.active.get("id")=="HD01" and d.valid(d.dump()),"active fixture")
	var partial := d.dump()
	partial.active.clear()
	reject(partial,"missing ongoing event")
	input.flags=[]
	d.tick(20,input)
	d.story("C105")
	var complete: Dictionary = JSON.parse_string(JSON.stringify(d.dump(),"",true,true))
	var good := Director.new()
	check(good.restore(complete) and not good.story("C105") and good.counts.get("HD01")==1,"complete JSON")
	for k in ["counts","until","story","spent","history"]:
		var invalid := complete.duplicate(true)
		invalid[k].clear()
		reject(invalid,"missing "+k)
	var bad := complete.duplicate(true)
	bad.story.C105 -= 1.0
	reject(bad,"shifted story time")
	bad=complete.duplicate(true)
	bad.history.append(bad.history[-1])
	reject(bad,"repeated notification")
	for k in {"time":INF,"stage":"3","phase":"wrong"}:
		bad=complete.duplicate(true)
		bad.history[0][k]={"time":INF,"stage":"3","phase":"wrong"}[k]
		reject(bad,"invalid "+k)
	bad=complete.duplicate(true)
	bad.history.reverse()
	reject(bad,"backwards history")
	bad=complete.duplicate(true)
	bad.active = partial.active.duplicate(true)
	bad.history.remove_at(1)
	reject(bad,"missing finish")
	d.debug=true
	check(d.reset_test("HD01") and d.valid(d.dump()),"debug reset keeps spent budget")
	print("checks=",total," failures=",errors)
	quit(1 if errors else 0)

