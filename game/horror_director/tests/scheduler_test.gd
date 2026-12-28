extends SceneTree
## Exercises the actual scheduler. No renderer, cutscene, monster, or player
## is simulated. Synthetic rows are in-memory only, never added to the bank.
const Director := preload("res://horror_director/director.gd")
const OUT := "res://horror_director/verification/"
const RUNS := 1024
const WINDOWS := 40
const FIRST_SEED := 1729
var rows := []
var bank: Array
var bad := 0
var checks := 0
var sim := {}


func _initialize() -> void:
	_run.call_deferred()


func save_json(name: String, value: Variant) -> void:
	var file := FileAccess.open(ProjectSettings.globalize_path(OUT+name),FileAccess.WRITE)
	if not file:
		printerr("Cannot write ",name)
		bad += 1
		return
	file.store_string(JSON.stringify(value,"\t"))
	file.close()


func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		bad += 1
		if bad < 16:
			printerr("FAIL ", label)
	return ok


func record(id: int, ok: bool, scene: String, pre: String, steps: String, actual: String, pending := false) -> void:
	var status := "待验证" if pending else "通过"
	if not check(ok, str(id)):
		status = "未通过"
	print("%03d [%s] %s" % [id,status,actual])
	rows.append({"id":id,"scene":scene,"pre":pre,"steps":steps,"actual":actual,"status":status,
		"evidence":"verification/scheduler.log #%03d · tests/scheduler_test.gd" % id})


func fresh(seed_value := 19) -> Director:
	var d := Director.new(seed_value,bank)
	# A probability of one isolates deterministic rules from the lottery.
	d.tuning.chance = [0,1.0,1.0,1.0,1.0,0]
	return d


func input_for(room := "yard", flags := [], chapter := "1") -> Dictionary:
	return {"room":room,"stage":chapter,"flags":flags,"seen":{"gate":1,"grandma":1,"chair":1,"tv":1,
		"well":1,"portrait":1,"window":1,"coffin":1},"safe":{"chair":true},"focus":"",
		"visible":{"portrait":true,"well":true,"window":true},"dwell":2.5,"prepared":true,
		"facts":["near_kitchen","cooking","heard_step"],"visits":{"hall":2,"yard":2}}


func custom(id: String, grade: int, chapter: String, weight := 1) -> Dictionary:
	var e: Dictionary = bank[0].duplicate(true)
	e.merge({"id":id,"level":grade,"stages":[chapter],"weight":weight,"priority":50,
		"mode":"story" if grade == 5 else "ambient","trigger":"turned","room":"yard",
		"effect":id,"visibility":"any","duration":2.0,"cooldown":30.0,"limit":4,"requires":[]},true)
	return e


func roundtrip(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data,"",true,true))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	bank = JSON.parse_string(FileAccess.get_file_as_string(Director.BANK))
	print("Godot ",Engine.get_version_info().string," · Director core · no host or display")
	print("逻辑测试独立运行。确定性规则测试令概率为 1。随机模拟使用数据库原值。S3–S5 合成条目只存在于测试内存。")
	_gate_tests()
	_pace_tests()
	_restore_tests()
	_debug_tests()
	if "--quick" in OS.get_cmdline_user_args():
		quit(1 if bad else 0)
		return
	_simulate()
	save_json("sim.json",sim)
	record(96,sim.failures == 0 and sim.runs == RUNS and sim.histogram.size() >= 10 and sim.starts > RUNS,
		"随机输入模拟","原始首章权重和概率，独立随机源生成输入","1024 组，每组 40 个机会与 40 个间隔。另建同种子副本，中点读档后比对",
		"%d 组，%d 次输入，%d 次开始，%d 种事件，%d 组失败。详见 sim.json。" % [RUNS,sim.inputs,sim.starts,sim.histogram.size(),sim.failures])
	record(95,bad == 0 and rows.size()==33,"独立导演测试","Godot 无头引擎",
		"执行规则、读档、调试接口、随机重演测试","此前 %d 条汇总记录，累计失败断言 %d。未接宿主。" % [rows.size(),bad])
	rows.sort_custom(func(a,b): return a.id < b.id)
	save_json("scheduler_rows.json",rows)
	print("rows=",rows.size()," checks=",checks," failures=",bad)
	quit(1 if bad else 0)


func _gate_tests() -> void:
	var d := fresh()
	var phases := []
	d.cue.connect(func(p,e,_detail): phases.append(p+":"+e.id))
	d.tick(0.1,input_for("yard",["turned"]))
	d.tick(5.0,input_for())
	record(21,phases == ["start:HD01","finish:HD01"] and d.active.is_empty(),"院内","真实事件库，必中过滤",
		"输入已见门与回身，再推进至结束","统一信号顺序 "+str(phases))
	var unique := {}
	for e in bank:
		if e.id is String and not e.id.is_empty():
			unique[e.id] = true
	record(22,unique.size()==bank.size() and d.catalog.size()==bank.size() and d.ambient.size()>=10,
		"事件库","读取 events.json","比较非空编号集合、原始条数和已加载条数","唯一编号 %d，条目 %d，实际加载 %d" % [unique.size(),bank.size(),d.catalog.size()])
	d = fresh()
	d.tick(0.1,input_for("yard",["turned"],"2"))
	record(23,d.reason("HD01")=="stage" and d.active.is_empty(),"院内","HD01 属首章","第二章满足位置、回身和记忆","拒绝原因 "+d.reason("HD01"))
	d.tick(0.1,input_for("hall",["turned"]))
	record(24,d.reason("HD01")=="room" and d.active.is_empty(),"堂屋","首章","在错房间满足全部其余条件","拒绝原因 "+d.reason("HD01"))
	var f := input_for()
	f.focus = "well"
	f.dwell = 0.05
	d.tick(0.1,f)
	var reason := d.reason("HD02")
	f.dwell = 4.0
	d.tick(0.1,f)
	record(25,reason.begins_with("trigger:") and d.active.get("id")=="HD02","院内压水井","直视且无遮挡",
		"停留由 0.05 秒增至 4 秒","短看 %s，长看 %s" % [reason,d.active.get("id")])
	d = fresh()
	d.tick(9.0,input_for("hall"))
	d.tick(0.1,input_for("hall",["revisit","repeated_turn","lingering"]))
	var priority := d.active.get("id","") as String
	var weights := {"A":0,"B":0}
	var weighted := [custom("A",1,"1",1),custom("B",1,"1",4)]
	for i in 512:
		var w := Director.new(1000+i,weighted)
		w.tuning.chance[1] = 1.0
		w.tick(0.1,input_for("yard",["turned"]))
		weights[w.active.id] += 1
	record(26,priority == "HD04" and weights.B >= 370 and weights.B <= 445,"堂屋与合成同级池",
		"同时满足 HD04、HD05、HD10","先验优先级，再用 512 个种子抽取同级权重 1:4",
		"高优先级胜者 %s，同级次数 %s" % [priority,weights])
	var owner := d.reason("HD05")
	f = input_for("hall",["repeated_turn"])
	f.busy = ["C107"]
	d.tick(0.1,f)
	record(27,owner == "owner:HD04" and d.active.is_empty() and d.reason("HD05")=="exclusive:C107",
		"堂屋","HD04 已占用","查询竞争者再传入忙碌的 C107","占用 %s，抢占后 %s" % [owner,d.reason("HD05")])
	var cooldown := Director.new(1,[custom("CD",1,"1")])
	cooldown.tuning.chance[1]=1.0
	cooldown.tick(0.1,input_for("yard",["turned"]))
	cooldown.tick(15.0,input_for())
	var early := cooldown.reason("CD")
	cooldown.tick(18.0,input_for())
	cooldown.tick(0.1,input_for("yard",["turned"]))
	record(28,early=="cooldown" and cooldown.counts.get("CD")==2,"合成重复事件","时长 2 秒，冷却 30 秒",
		"第 15 秒检查，满 33 秒重新回头","提前 %s，期满后累计 %d 次" % [early,cooldown.counts.get("CD",0)])
	d = fresh()
	for i in 12:
		d.tick(100.0,input_for())
		d.tick(0.1,input_for("yard",["turned"]))
	record(29,d.counts.get("HD01")==1 and d.reason("HD01")=="limit","院内","HD01 上限 1",
		"间隔 100 秒重复创造 12 次机会","次数 %s，拒绝原因 %s" % [d.counts,d.reason("HD01")])
	d = fresh()
	for i in 600:
		d.tick(0.1,input_for())
	record(30,d.counts.is_empty() and d.history.is_empty(),"院内","无匹配行为","连续 60 秒空输入","执行记录 %d 条" % d.history.size())


func _pace_tests() -> void:
	var d := fresh()
	d.tuning.base[0] = 33
	d.tick(100,input_for())
	var baseline := d.tension
	d.tick(100,input_for("kitchen",["hesitant"]))
	record(31,baseline==33 and d.tension==45,"配置试验","替换首章基准值 33","比较院内和灶房门口停留",
		"稳定值 %.1f → %.1f" % [baseline,d.tension])
	var fixture := [custom("S4",4,"4"),custom("S5",5,"4")]
	d = Director.new(3,fixture)
	d.tuning.chance[4] = 1.0
	d.tick(100,input_for("yard",[],"4"))
	var f := input_for("yard",["turned"],"4")
	f.prepared = false
	d.tick(0.05,f)
	var setup := d.reason("S4")
	f.prepared = true
	d.tick(0.05,f)
	var start := d.last_event
	var lock := d.strong_until
	d.tick(4,input_for("yard",[],"4"))
	var rest := d.recovery-d.now
	record(32,setup=="setup" and start>0 and rest>=75.0,"合成第四章","S4 需铺垫和足够强度",
		"先撤掉铺垫，再放行并等结束","先拒绝 %s，结束后两秒仍恢复 %.2f 秒" % [setup,rest])
	var silent := true
	for i in 100:
		d.tick(0.9,input_for("yard",[],"4"))
		d.tick(0.1,f)
		if not d.active.is_empty():
			silent = false
	record(33,silent and lock-start>=110.0 and d.counts.get("S4")==1 and not d.story_seen.has("S5"),
		"合成第四章","已结束一次 S4","恢复中再发 100 次机会",
		"强事件锁 %.1f 秒，次数 %s，随机流程未发 S5" % [lock-start,d.counts])
	d = fresh()
	for id in ["HD01","HD02","HD03","HD04","HD05","HD06","HD07","HD08","HD09","HD10"]:
		d.tick(60,input_for())
		d.tick(0.1,opportunity(d.catalog[id]))
	d.tick(60,input_for())
	record(34,d.counts.size()==d.tuning.budget and d.tension<=95.0 and d.reason("HD01")=="limit","首章候选",
		"必中，10 个不同的低级事件","依次满足 10 次机会并隔 60 秒","预算 %d，触发 %d，最终紧张度 %.1f" % [d.tuning.budget,d.counts.size(),d.tension])
	d = fresh()
	for i in 6:
		d.tick(0.1,input_for("yard",["turned"],"5"))
		d.tick(500.0,input_for("yard",[],"5"))
	var quiet := d.history.is_empty()
	d.tick(0.1,input_for("yard",["turned"]))
	record(35,quiet and d.active.get("id")=="HD01","分章过滤","HD01 可用但仅限首章",
		"切第五章 3000 模拟秒再切首章","跨章等待未误发，回首章触发 %s" % d.active.get("id"))
	d = Director.new(100,bank)
	d.debug = true
	var times := []
	for pair in [["HD01",13],["HD02",41],["HD03",94],["HD07",35],["HD05",121],["HD09",75]]:
		d.tick(float(pair[1]),input_for())
		d.tick(0.1,opportunity(d.catalog[pair[0]]))
		if not d.active.is_empty():
			times.append(snappedf(d.now,0.1))
	record(36,times.size()>=2 and times.size()<6,"首章不等距机会","种子 100，原始概率",
		"分六次送入不同有效行为","开始时刻 %s 秒。仅验证调度，机械感需真人评价。" % str(times),true)
	d = fresh()
	f = input_for("hall",["slow","lingering"])
	for i in 6000:
		d.tick(0.1,f)
	record(37,d.counts.get("HD10")==1 and d.counts.size()==1 and d.active.is_empty(),"堂屋慢行",
		"满足 HD10，概率调至 1","600 秒保持同一慢行与停留标记","次数 %s，无占用残留。慢行体验待实测。" % d.counts,true)
	d = fresh()
	var story := ["C101","C103","C104","C105","C106","C107","C108"]
	for id in story:
		d.tick(0.04,input_for("yard",["fast","turned"]))
		d.story(id)
	record(38,d.story_seen.size()==story.size(),"快速主线通知","用测试调用代替剧情宿主",
		"40 毫秒一条，连续发 7 次通知","接收 %d/7 条。未验证玩家真实快走能到达所有主线节点。" % d.story_seen.size(),true)
	d = fresh()
	d.tick(0.1,input_for("yard",["turned"]))
	var claimed := d.story("C107")
	f = input_for("yard",["hesitant"])
	f.busy = ["C107"]
	for i in 450:
		d.tick(0.1,f)
	record(39,claimed and d.active.is_empty() and d.counts.size()==1 and d.history[1].phase=="interrupt",
		"通话主线","先开启院内事件","用 C107 接管并保持 busy 45 秒","抢占记录 %s，此后新增随机事件 %d 次" % [d.history[1].note,d.counts.size()-1])
	d = fresh()
	for i in 6000:
		d.tick(0.1,input_for("yard",["idle"]))
	record(40,d.history.is_empty() and d.now>599.9,"院内闲置","无匹配机会","模拟 6000 个 0.1 秒步长",
		"连续 %.1f 秒无事件" % d.now)


func _restore_tests() -> void:
	var d := fresh()
	d.tick(0.1,input_for("yard",["turned"]))
	d.tick(20,input_for())
	d.story("C101")
	var restored := fresh(105)
	var loaded := restored.restore(roundtrip(d.dump()))
	restored.tick(200,input_for())
	restored.tick(0.1,input_for("yard",["turned"]))
	record(81,loaded and restored.counts.get("HD01")==1 and not restored.story("C101") and restored.active.is_empty(),
		"完成后存档","HD01 已完成，C101 已确认","JSON 往返，再回头并重复主线通知","触发次数 %s，主线去重 %s" % [restored.counts,restored.story_seen])
	d = fresh()
	d.tick(0.1,input_for("yard",["turned"]))
	d.tick(1.0,input_for())
	var saved := roundtrip(d.dump())
	restored = fresh(102)
	loaded = restored.restore(saved)
	if not loaded:
		print("Rejected active plan ",saved.active," variant in [0,1]=",saved.active.variant in [0,1]," same duration=",saved.active.duration == d.catalog.HD01.duration)
	var resumable: bool = loaded and restored.active.get("id")=="HD01" and restored.active.get("elapsed")==1.0
	var frozen := restored.dump()
	var interrupted := input_for()
	interrupted.paused = true
	restored.tick(999.0,interrupted)
	var paused := frozen == restored.dump()
	restored.tick(4.0,input_for())
	var ended: String = "missing" if restored.history.is_empty() else restored.history[-1].phase
	record(82,resumable and paused and restored.active.is_empty() and ended=="finish",
		"演出中存档","HD01 已执行一秒","读入新实例，模拟暂停再完成","恢复进度 %s，暂停冻结 %s，结束 %s。未恢复具体声光节点。" % [resumable,paused,ended],true)
	d = fresh()
	d.world = {"chair":{"yaw":0.22,"changed":true}}
	restored = fresh()
	loaded = restored.restore(roundtrip(d.dump()))
	record(83,loaded and restored.world == d.world,"环境状态容器","以椅子转角作为持久字段","存入并读出结构化值",
		"恢复字段 %s。未对接模型或切场景。" % restored.world,true)
	var response := []
	var fixture := [custom("S3",3,"4"),custom("S5",5,"4")]
	d = Director.new(7,fixture)
	d.debug = true
	d.tuning.chance[3] = 1.0
	d.tick(100,input_for("yard",[],"4"))
	var f := input_for("yard",["turned"],"4")
	f.choice = "withdraw"
	f.clues = ["tape","scar"]
	var untouched := f.duplicate(true)
	d.tick(0.1,f)
	response.append(d.active.get("id"))
	response.append(d.force_event("S5"))
	response.append(d.story("S5"))
	response.append(d.story("S5"))
	record(84,response==["S3",false,true,false] and d.active.is_empty(),"合成剧情门禁",
		"同阶段同时定义 S3 和 S5","随机抽取、调试强制 S5、两次宿主确认",
		"依次得到 %s。仅宿主首次确认有权播放。" % str(response))
	record(85,f==untouched and d.frame.choice=="withdraw","选择输入保护","传入测试选择字符串",
		"比较随机抽取与主线抢占前后的输入","选择保持 %s。未连正式选择系统。" % f.choice,true)
	var same := Director.new(314159,bank)
	var copy := Director.new(314159,bank)
	for i in 20:
		for system in [same,copy]:
			system.tick(41,input_for())
			system.tick(0.1,opportunity(system.ambient[i%10]))
	record(86,same.dump()==copy.dump() and not same.history.is_empty(),"同种子重演","种子 314159",
		"两实例接受完全相同的 20 轮输入","完整快照相同 %s，时间轴条数 %d" % [same.dump()==copy.dump(),same.history.size()])
	var starts := 0
	var variants := {}
	for i in 64:
		var trial := Director.new(40+i,bank)
		trial.tick(0.1,input_for("yard",["turned"]))
		if not trial.active.is_empty():
			starts += 1
			variants[trial.active.variant] = true
	record(87,starts>0 and starts<64 and variants.size()==2,"不同种子","固定同一 HD01 机会",
		"种子 40 到 103 单次抽取","64 次中 %d 次播放，%d 次留白，出现 %d 个变体" % [starts,64-starts,variants.size()])
	record(88,f.clues==untouched.clues and not d.world.has("clues"),"必要线索保护","测试输入内含两条线索",
		"S3 随机事件遭 S5 抢占","两条输入线索仍为 %s。未测试正式拾取与剧情条件。" % str(f.clues),true)
	var locked := true
	for choice in ["withdraw","hold"]:
		f = input_for("yard",["turned"],"4")
		f.ending = choice
		var guard := Director.new(12,fixture)
		guard.tick(0.05,f)
		guard.story("S5")
		if f.ending != choice or guard.world.has("ending"):
			locked = false
	record(89,locked,"结局字段保护","两种测试结局值","输入调度器后触发剧情确认",
		"输入未改写 %s。未运行两条正式结局。" % locked,true)
	var bad_cases := {}
	for pair in [["version",42],["rng","NaN"],["counts",{"HD01":5}],["active",{"id":"bogus"}],
		["until",{"HD01":"bad"}],["spent",{"1":"bad"}],["tension",NAN]]:
		var invalid := saved.duplicate(true)
		invalid[pair[0]]=pair[1]
		if restored.valid(invalid):
			bad_cases[pair[0]] = "accepted"
	print("invalid save fields unexpectedly accepted: ",bad_cases)
	check(bad_cases.is_empty(),"invalid saves")
	d = fresh()
	d.tick(0.1,input_for("yard",["turned"]))
	d.story("C106")
	check(d.active.is_empty(),"C106 must preempt exclusive HD01 on direct story call")


func _debug_tests() -> void:
	var d := fresh()
	d.tick(0.1,input_for())
	var disabled := d.diagnostic("HD01").is_empty() and not d.force_event("HD01")
	d.debug = true
	var diag := d.diagnostic("HD01")
	record(92,disabled and diag.get("stage")=="1" and diag.has("tension") and diag.has("active") and diag.has("cooldown"),
		"调试接口","开发构建，默认 debug=false","先查诊断，再开启并读取指标","默认入口关闭 %s，开发接口字段 %s。未测试界面。" % [disabled,str(diag.keys())],true)
	d.tick(0.1,input_for("hall"))
	var why := d.diagnostic("HD01").get("why","") as String
	d.tick(0.1,input_for())
	var forced := d.force_event("HD01")
	var reset := d.reset_test("HD01")
	record(93,why=="room" and forced and reset and d.active.is_empty() and d.counts.is_empty(),
		"调试接口","已开启开发开关","错房查原因，进院后强制，随后重置",
		"原因 %s，强制 %s，重置 %s" % [why,forced,reset])
	var target := ProjectSettings.globalize_path(OUT+"scheduler_timeline.json")
	var written := d.export_log(target)
	var log_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(target)) if written else {}
	record(94,written and log_data.get("events")==d.history and d.history.size()>=3,
		"调试导出","已有开始、中断及重置","导出并回读 scheduler_timeline.json",
		"导出 %s，条数 %d，事件内容与内存比对 %s" % [written,d.history.size(),log_data.get("events")==d.history])


func opportunity(event: Dictionary) -> Dictionary:
	var f := input_for(event.room)
	if event.trigger.begins_with("focus:") or event.trigger=="recheck":
		f.focus = event.target
		f.dwell = 4.0
	f.flags = [event.trigger]
	return f


func same_replay(a: Director, b: Director) -> bool:
	if a.rng.state!=b.rng.state or a.counts.size()!=b.counts.size() or a.history.size()!=b.history.size():
		return false
	for key in a.counts:
		if a.counts[key] != b.counts.get(key,-1):
			return false
	for i in a.history.size():
		var row: Dictionary = a.history[i]
		var copy: Dictionary = b.history[i]
		if row.size()!=copy.size():
			return false
		for field in row:
			if not copy.has(field):
				return false
			if field in ["time","tension"]:
				if absf(row[field]-copy[field]) > 0.000001:
					return false
			elif row[field] != copy[field]:
				return false
	return true


func _simulate() -> void:
	var start_time := Time.get_ticks_msec()
	var failures := []
	var totals := {"starts":0,"finished":0,"interrupted":0,"inputs":0,"paused":0,"busy":0,"stalls":0,"reloads":0}
	var max_starts := 0
	var histogram := {}
	var first := Director.new(1,bank)
	var choices := []
	for e in first.ambient:
		if "1" in e.stages and e.id.begins_with("HD"):
			choices.append(e)
	for i in RUNS:
		var key := FIRST_SEED + i
		var random := RandomNumberGenerator.new()
		random.seed = 900000 + key
		var d := Director.new(key,bank)
		var replay := Director.new(key,bank)
		var problem := ""
		for j in WINDOWS:
			var pick: Dictionary = choices[random.randi_range(0,choices.size()-1)]
			var f := opportunity(pick)
			f.choice = "withdraw" if key%2 else "hold"
			f.clues = ["tape","scar"]
			f.flags.append("slow" if random.randf()<0.6 else "fast")
			f.flashlight = random.randf()<0.4
			if random.randf()<0.12: f.seen = {}
			if random.randf()<0.1: f.activity = "inspect"
			if random.randf()<0.18: f.safe.chair = false
			if random.randf()<0.1: f.room = "road"
			if random.randf()<0.1: f.stage = "2"
			if random.randf()<0.08:
				f.busy = ["C107"]
				totals.busy += 1
			if random.randf()<0.05:
				f.paused = true
				totals.paused += 1
			# Skip inactive travel between opportunities in a single coarse
			# update. No event is eligible on a coarse update.
			var between := input_for("yard" if random.randf()<0.5 else "hall")
			var wait := random.randf_range(0.2,28.0)
			d.tick(wait,between)
			replay.tick(wait,between)
			var before := d.history.size()
			var time := d.now
			var original := f.duplicate(true)
			var dt := random.randf_range(0.01,0.13) if random.randf()<0.92 else 0.25
			if dt>0.16:
				totals.stalls += 1
			d.tick(dt,f)
			replay.tick(dt,original.duplicate(true))
			totals.inputs += 2
			if not is_finite(d.tension) or d.tension<0 or d.tension>100:
				problem = "tension"
			if f != original or not d.story_seen.is_empty() or not d.world.is_empty():
				problem = "story mutation"
			if f.get("paused",false) and (time!=d.now or before!=d.history.size()):
				problem = "pause"
			if d.history.size()>before and d.history[-1].phase=="start":
				var e: Dictionary = d.catalog[d.active.id]
				if (not f.get("busy",[]).is_empty() or f.has("activity") or dt>0.16 or
					e.room!=f.room or f.stage not in e.stages or e.mode!="ambient" or e.level>=5 or
					d.counts[e.id]>e.limit or (e.visibility=="hidden" and not f.safe[e.target])):
					problem = "eligibility"
			if j == WINDOWS/2-1:
				var saved := roundtrip(replay.dump())
				replay = Director.new(0,bank)
				if not replay.restore(saved):
					problem = "load"
				totals.reloads += 1
		d.cancel("end_test")
		replay.cancel("end_test")
		# JSON transports counters as doubles. Compare decimal log fields at
		# their recorded precision, and RNG state exactly as a 64-bit integer.
		if not same_replay(d,replay) and problem.is_empty():
			if i==0:
				print("Replay diagnostic ",d.rng.state==replay.rng.state," ",d.counts," ",replay.counts)
				print("first history ",d.history[0]," / ",replay.history[0])
			problem = "replay"
		var owner := ""
		var starts := 0
		for row in d.history:
			match row.phase:
				"start":
					if owner!="":
						problem = "concurrent"
					owner = row.id
					starts += 1
					totals.starts += 1
					histogram[row.id] = int(histogram.get(row.id,0))+1
				"finish","interrupt":
					if owner!=row.id:
						problem = "wrong cleanup"
					owner=""
					totals["finished" if row.phase=="finish" else "interrupted"] += 1
		max_starts = maxi(max_starts,starts)
		if owner!="" or starts>d.tuning.budget:
			problem = "leak or budget"
		if not problem.is_empty():
			failures.append({"seed":key,"reason":problem})
	sim = {"runs":RUNS,"first_seed":FIRST_SEED,"last_seed":FIRST_SEED+RUNS-1,"windows":WINDOWS,
		"input_seed_offset":900000,"bank_size":bank.size(),"candidates":choices.size(),"histogram":histogram,
		"max_starts":max_starts,"failures":failures.size(),"failure_samples":failures.slice(0,8),
		"elapsed_ms":Time.get_ticks_msec()-start_time,"engine":Engine.get_version_info().string,
		"scope":"首章规则抽样。每轮 40 个随机机会和 40 个中性间隔，统计不含重演副本。间隔为粗步长，无实机画面或正式剧情。"}
	sim.merge(totals)
	print(JSON.stringify(sim))
