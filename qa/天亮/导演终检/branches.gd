extends SceneTree
## No synthetic events. Only the chapter, location and confirmed facts are
## injected. This tests the notification boundary, never the playable endings.
const Director := preload("res://horror_director/director.gd")
const HIDE := ["C601","C606"]
const HOLD := ["C602","C603","C607"]
const FINAL := ["practice_complete","final_round"]
const SHARED := ["C605","C608"]
var checks := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func test(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ",label)


func inject(d: Director, chapter: String, facts: Array, room := "bedroom") -> void:
	d.tick(0.05,{"room":room,"stage":chapter,"facts":facts.duplicate(),"flags":["turned","recheck","idle"]})


func json_copy(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data,"",true,true))


func denied(d: Director, id: String) -> bool:
	var snapshot := d.dump()
	return not d.story(id) and d.dump()==snapshot


func conflict(d: Director, id: String, label: String) -> void:
	var original := d.dump()
	var invalid := json_copy(original)
	invalid.story[id] = invalid.now
	var validator_rejected := not d.valid(invalid)
	var loader_rejected := not d.restore(invalid)
	test(validator_rejected and loader_rejected and d.dump()==original,"拒绝冲突快照且不改变当前分支 "+label)
	if not loader_rejected:
		d.restore(original)


func branch(hide: bool) -> void:
	var d := Director.new(72 if hide else 73)
	var decision := "decision_hide" if hide else "decision_hold"
	var other := "decision_hold" if hide else "decision_hide"
	var chosen := "C512" if hide else "C513"
	var rejected := "C513" if hide else "C512"
	var forbidden := HOLD if hide else HIDE
	var allowed := HIDE if hide else HOLD
	var expected := ["C509",chosen,"C601","C605","C606","C608"] if hide else ["C509",chosen,"C602","C603","C605","C607","C608"]
	var notifications := []
	d.cue.connect(func(phase,event,_detail): notifications.append(phase+" "+event.id))
	print("第五章分支 ",decision)
	inject(d,"5",[decision])
	test(denied(d,chosen),chosen+" 即使有回应事实，C509 之前也不可触发")
	inject(d,"5",["practice_complete"])
	test(denied(d,"C509"),"缺少 final_round 时拒绝 C509")
	inject(d,"5",FINAL)
	test(d.story("C509") and denied(d,"C509"),"正式末轮只接受一次")
	test(denied(d,"C512") and denied(d,"C513"),"无选择事实时保持等待")
	inject(d,"5",[decision,other])
	test(denied(d,chosen) and denied(d,rejected),"矛盾事实不代选")
	inject(d,"5",[decision])
	test(denied(d,rejected) and d.story(chosen) and denied(d,chosen),"只接受一次 "+chosen)
	inject(d,"5",[other])
	test(denied(d,rejected),"改传相反事实无法覆盖 "+chosen)
	conflict(d,rejected,chosen+"+"+rejected)
	var chapter_save := json_copy(d.dump())
	var resumed := Director.new(10000)
	resumed.cue.connect(func(phase,event,_detail): notifications.append(phase+" "+event.id))
	test(resumed.restore(chapter_save) and resumed.story_seen.has(chosen) and resumed.rng.state==d.rng.state,
		"跨章前 JSON 读档保留当前回应与随机状态")
	inject(resumed,"5",[decision,"dawn","underbed_view"])
	test(denied(resumed,allowed[0]),"不能在第五章抢跑第六章")
	inject(resumed,"6",[decision,other,"dawn","underbed_view","answer_complete","parked","sleeve_memory"])
	test(denied(resumed,allowed[0]),"第六章矛盾选择也被拒绝")
	for id in forbidden:
		inject(resumed,"6",resumed.catalog[id].requires)
		test(denied(resumed,id),chosen+" 阻止相反分支 "+id+"，即使给齐其事实")
		conflict(resumed,id,chosen+"+"+id)
	for id in expected.slice(2):
		var e: Dictionary = resumed.catalog[id]
		var facts: Array = e.requires.duplicate()
		if id in SHARED:
			facts.append(decision)
		inject(resumed,"6",[],e.room)
		test(denied(resumed,id),"缺少前置事实时拒绝 "+id)
		inject(resumed,"6",facts,e.room)
		test(resumed.story(id) and denied(resumed,id),"接受一次 "+id)
	var recorded := []
	for id in expected:
		recorded.append("story "+id)
	test(notifications==recorded and resumed.active.is_empty() and resumed.counts.is_empty(),
		"信号顺序与数量完全相符，无随机事件插入 "+str(notifications))
	var copy := Director.new()
	test(copy.restore(json_copy(resumed.dump())) and copy.story_seen.size()==expected.size(),
		"第六章末快照可恢复且不追加事件")
	inject(copy,"6",[decision,"parking_beat_complete","drive_resumed"],"car")
	test(denied(copy,"C608"),"恢复后末句不重播")


func _run() -> void:
	var d := Director.new(88)
	print("Godot ",Engine.get_version_info().string," · catalog=",d.catalog.size()," · ",Director.BANK)
	print("真实事件库＋主线事实夹具。没有第五、六章可玩场景、输入判定、台词、动画或镜头验证。")
	test(OS.is_debug_build(),"在允许开发命令的构建中测试调试限制")
	d.debug = true
	var protected := []
	for e in d.catalog.values():
		if e.level != 5 or not ("5" in e.stages or "6" in e.stages):
			continue
		inject(d,e.stages[0],e.requires,e.room)
		var before := d.dump()
		test(e.mode=="story" and d.reason(e.id,true)=="locked:story" and not d.force_event(e.id)
			and not d.reset_test(e.id) and d.dump()==before,"开发强制与重置均不能绕过 S5 "+e.id)
		protected.append(e.id)
	for id in ["C509","C512","C513","C602","C603","C607","C608"]:
		test(id in protected,"S5 覆盖 "+id)
	branch(true)
	branch(false)
	for id in HIDE+HOLD:
		var fresh := Director.new(71)
		inject(fresh,"6",fresh.catalog[id].requires)
		test(denied(fresh,id),"未确认第五章回应时，仅传事实不得直接进入 "+id)
		conflict(fresh,id,id+" 缺少对应的第五章回应")
	for id in ["C512","C513"]:
		var early := Director.new(77)
		inject(early,"5",early.catalog[id].requires)
		conflict(early,id,id+" 缺少 C509")
	var home := Director.new(80)
	inject(home,"1",[],"kitchen")
	test(home.story("C104") and home.story("C105"),"首章转身和开口可以顺序发生")
	var loaded := Director.new(81)
	test(loaded.restore(json_copy(home.dump())) and loaded.story_seen.has("C104") and loaded.story_seen.has("C105"),
		"首章 C104+C105 使用同一演员，顺序发生后的快照可读")
	test(denied(loaded,"C104") and denied(loaded,"C105"),"恢复首章后不补播转身或问候")
	print("checks=",checks," failures=",failed," protected=",protected)
	quit(1 if failed else 0)

