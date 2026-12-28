extends RefCounted
## Deterministic opportunity scheduler. Only the host owns story progression.
signal cue(phase: String, event: Dictionary, detail: Dictionary)
const BANK := "res://horror_director/events.json"
const DEFAULTS := {"base":[13,30,47,61,78,36],"gap":[0,9,17,34,85,55],
	"boost":[0,4,8,13,18,22],"chance":[0,0.69,0.61,0.48,0.35,0],"cap":[2,3,3,4,4,1],"budget":6}
var tuning := DEFAULTS.duplicate(true)
var rng := RandomNumberGenerator.new()
var catalog := {}
var ambient := []
var active := {}
var frame := {}
var counts := {}
var until := {}
var history := []
var story_seen := {}
var world := {}
var now := 0.0
var recovery := 0.0
var strong_until := 0.0
var last_event := -1.0
var tension := 13.0
var stage := "1"
var _spent := {}
var _edges := {}
var _recent := []
var _last_room := ""
var available: Callable
var execute: Callable
var debug := false

func _init(run_seed: int = 1, rows = null) -> void:
	rng.seed = run_seed
	if rows == null:
		rows = JSON.parse_string(FileAccess.get_file_as_string(BANK))
	if not rows is Array:
		push_error("Missing director bank")
		return
	for e in rows:
		if catalog.has(e.id) or not e.mode in ["proposal","story","ambient"] or e.level < 1 or e.level > 5 or (e.level == 5 and e.mode != "story"):
			push_error("Invalid director entry " + e.id)
			catalog.clear()
			ambient.clear()
			return
		catalog[e.id] = e
		if e.mode == "ambient": ambient.append(e)

func _record(phase: String, e: Dictionary, note := "") -> void:
	var row := {"time":snappedf(now,0.001),"phase":phase,"id":e.id,"level":e.level,"stage":stage,
		"room":frame.get("room",""),"focus":frame.get("focus",""),"tension":snappedf(tension,0.01),"note":note}
	history.append(row)
	cue.emit(phase,e.duplicate(true),row.duplicate())

# A shared car cue needs the corresponding bedroom or parking beat too.
# Validate the same order on load, before replacing the live story latches.
func _sequence_ok(id: String, seen: Dictionary, at: float) -> bool:
	var prior := ""
	match id:
		"C511","C512","C513":
			prior = "C509"
			if id=="C511" and minf(seen.get("C512",INF),seen.get("C513",INF))<at: return false
			if id!="C511" and seen.get("C511",-1.0)>at: return false
		"C601": prior = "C512"
		"C602": prior = "C513"
		"C603": prior = "C602"
		"C605","C608":
			if seen.has("C512")==seen.has("C513"): return false
			if id=="C605": prior = "C601" if seen.has("C512") else "C603"
			else: prior = "C606" if seen.has("C512") else "C607"
		"C606":
			if not seen.has("C512"): return false
			prior = "C605"
		"C607":
			if not seen.has("C513"): return false
			prior = "C605"
	return prior=="" or seen.get(prior,INF)<=at

# Notification only. Never authorize story requests on the basis of a sensor.
func story(id: String, detail := "") -> bool:
	var e: Dictionary = catalog.get(id,{})
	if e.is_empty() or e.mode != "story" or stage not in e.stages or story_seen.has(id): return false
	# Chapter one reports completed transitions from Home. Later chapters must
	# additionally supply their own facts. An unrestricted script call can never
	# infer a final response or change a previously reported branch.
	if stage != "1":
		for key in e.requires:
			if not _fact(key): return false
		for key in e.exclusive:
			if story_seen.has(key): return false
		if _fact("decision_hide") and _fact("decision_hold"): return false
		if id=="C511" and (story_seen.has("C512") or story_seen.has("C513")): return false
		if _fact("decision_hide") and story_seen.has("C513"): return false
		if _fact("decision_hold") and story_seen.has("C512"): return false
		if not _sequence_ok(id,story_seen,now): return false
	story_seen[id] = now
	if not active.is_empty() and (id in catalog[active.id].exclusive or active.id in e.exclusive):
		cancel("exclusive:"+id)
	if e.level >= 3:
		cancel("story:" + id)
		last_event = now
		tension = minf(100 if e.level == 5 else 95, tension + tuning.boost[int(e.level)])
		recovery = maxf(recovery,now+tuning.gap[int(e.level)])
		if e.level >= 4: strong_until = maxf(strong_until,now+100)
	_record("story",e,detail)
	return true

func _fact(key: String) -> bool:
	if key.begins_with("seen:"): return frame.get("seen",{}).get(key.substr(5),0) > 0
	if key.begins_with("visited:"): return frame.get("visits",{}).get(key.substr(8),0) > 0
	return key in frame.get("facts",[])

func _match(e: Dictionary) -> bool:
	if e.trigger.begins_with("focus:"):
		return frame.get("focus","") == e.trigger.substr(6) and frame.get("dwell",0) >= e.get("hold",1.6)
	if e.trigger == "enter": return frame.room != _last_room
	if e.trigger == "recheck" and frame.get("focus","") != e.target: return false
	return e.trigger in frame.get("flags",[])

func reason(id: String, force := false) -> String:
	var e: Dictionary = catalog.get(id,{})
	if e.is_empty(): return "unknown"
	if e.mode != "ambient" or e.level >= 5: return "locked:" + e.mode
	if frame.is_empty() or frame.get("paused",false): return "paused"
	if stage not in e.stages: return "stage"
	if e.room != "*" and e.room != frame.room: return "room"
	if not active.is_empty(): return "owner:" + active.id
	for lock in frame.get("busy",[]):
		if lock in e.exclusive: return "exclusive:"+str(lock)
	if not frame.get("busy",[]).is_empty(): return "host:"+str(frame.busy[0])
	if frame.get("activity","") in ["tv","vhs","inspect"]: return "activity"
	if counts.get(id,0) >= e.limit: return "limit"
	if until.get(id,0) > now: return "cooldown"
	for key in e.requires:
		if not _fact(key): return "requires:"+key
	if e.visibility == "hidden" and not frame.get("safe",{}).get(e.target,false):
		return "unsafe:"+str(frame.get("blocked",{}).get(e.target,["unknown"]))
	if e.visibility == "focus" and frame.get("focus","") != e.target: return "focus"
	if e.visibility in ["visible","focus"] and not frame.get("visible",{}).get(e.target,false): return "occluded"
	if available.is_valid():
		var problem: String = available.call(e)
		if problem != "": return problem
	if force and debug and OS.is_debug_build(): return ""
	if not _match(e): return "trigger:"+e.trigger
	if "idle" in frame.get("flags",[]) and e.trigger not in ["lingering","hesitant"]: return "idle"
	if recovery > now: return "recovery"
	if _spent.get(stage,0) >= tuning.budget: return "budget"
	if e.level > tuning.cap[clampi(stage.to_int()-1,0,5)]: return "chapter_cap"
	if e.level >= 3 and (tension < (60 if e.level == 4 else 40) or not frame.get("prepared",false)): return "setup"
	if e.level >= 3 and now < strong_until: return "strong_gap"
	if e.level >= 2 and now < 8.0: return "arrival"
	return ""

func _start(e: Dictionary, source: String) -> bool:
	var intensity := clampf((0.64+0.003*tension)*rng.randf_range(0.86,1.1),0.52,1.0)
	var plan := {"id":e.id,"elapsed":0.0,"duration":e.duration,"room":frame.room,"strength":intensity,
		"variant":rng.randi_range(0,1)}
	if execute.is_valid() and not execute.call(e,plan):
		_record("declined",e,"adapter")
		return false
	active = plan
	counts[e.id] = int(counts.get(e.id,0))+1
	_spent[stage] = int(_spent.get(stage,0))+1
	_recent.push_front(e.effect)
	if _recent.size()>2: _recent.pop_back()
	until[e.id] = now+e.duration+e.cooldown
	last_event = now
	tension = minf(95,tension+tuning.boost[int(e.level)])
	if e.level >= 4: strong_until = now+110.0
	recovery = now+e.duration+tuning.gap[int(e.level)]*rng.randf_range(0.91,1.48)
	_record("start",e,source)
	return true

func cancel(why: String) -> void:
	if active.is_empty(): return
	var e: Dictionary = catalog[active.id]
	active = {}
	_record("finish" if why == "elapsed" else "interrupt",e,why)

func _pace(dt: float) -> void:
	var base: float = tuning.base[clampi(stage.to_int()-1,0,5)]
	var tags: Array = frame.get("flags",[])
	if frame.get("room","") in ["hall","bedroom"]: base += 5
	if frame.get("room","") == "kitchen": base += 8
	if "repeated_turn" in tags or "hesitant" in tags: base += 4
	if "idle" in tags: base -= 5
	if frame.get("flashlight",false): base -= 2
	if frame.get("found",[]).size()>0: base += 4
	if frame.get("busy",[]).has("call"): base += 22
	tension = clampf(move_toward(tension,clampf(base,0,95),dt*(0.64 if recovery>now else 1.1)),0,100)

# A player repeating a circuit can otherwise hear an event on every lap.
# Let that opportunity pass instead of delaying it past its original cause.
# Read the same millisecond timeline after a checkpoint or uninterrupted play.
func _repeating_interval() -> bool:
	var end := snappedf(now,0.001)
	var low := INF
	var high := 0.0
	var n := 0
	for i in range(history.size()-1,-1,-1):
		var row: Dictionary = history[i]
		if row.stage != stage: break
		if row.phase != "start" or row.note != "behavior": continue
		var interval: float = end-row.time
		if interval <= 0.0: return false
		low = minf(low,interval)
		high = maxf(high,interval)
		if high-low > minf(1.25,low*0.06)+0.00001: return false
		end = row.time
		n += 1
		if n==3: return true
	return false

func tick(dt: float, input: Dictionary) -> void:
	frame = input
	if dt <= 0 or not is_finite(dt) or frame.get("paused",false): return
	now += dt
	if stage != str(input.stage):
		cancel("stage")
		_edges.clear()
		stage = str(input.stage)
	_pace(dt)
	if not active.is_empty():
		active.elapsed += dt
		if not frame.get("busy",[]).is_empty() or frame.get("activity","") in ["tv","vhs","inspect"]: cancel("host")
		elif frame.room != active.room: cancel("left")
		elif active.elapsed >= active.duration: cancel("elapsed")
	# One lottery per new opportunity, including a real chance of silence.
	# A sustained gaze, doorway hold or exhausted cooldown never re-rolls itself.
	var options := []
	var best := -1
	for e in ambient:
		var ready := reason(e.id) == ""
		var was: bool = _edges.get(e.id,false)
		_edges[e.id] = ready or (was and _match(e) and frame.room == _last_room)
		if not ready or was or dt > 0.16: continue
		if e.priority > best:
			best = int(e.priority)
			options.clear()
		if e.priority == best: options.append(e)
	_last_room = frame.room
	if options.is_empty(): return
	var weights := PackedFloat32Array()
	for e in options: weights.append(e.weight*(0.22 if e.effect in _recent else 1.0))
	var chosen: Dictionary = options[rng.rand_weighted(weights)]
	if rng.randf() >= tuning.chance[int(chosen.level)]:
		if debug: _record("skip",chosen,"quiet")
	elif _repeating_interval():
		if debug: _record("skip",chosen,"cadence")
	else:
		_start(chosen,"behavior")

func force_event(id: String) -> bool:
	return debug and OS.is_debug_build() and reason(id,true)=="" and _start(catalog[id],"debug")

func reset_test(id: String) -> bool:
	if not debug or not OS.is_debug_build() or not catalog.has(id) or catalog[id].mode != "ambient": return false
	if active.get("id","") == id: cancel("reset")
	# A persistent prop must be reset behind a load barrier, never in a live view.
	if world.has(catalog[id].target): return false
	counts.erase(id)
	until.erase(id)
	_edges.erase(id)
	_record("reset",catalog[id])
	return true

func diagnostic(id: String) -> Dictionary:
	if not debug or not OS.is_debug_build(): return {}
	return {"stage":stage,"tension":tension,"active":active,"seed":str(rng.seed),"id":id,
		"why":reason(id),"cooldown":maxf(0,until.get(id,0)-now),"rest":maxf(0,recovery-now),"count":counts.get(id,0),
		"visible":frame.get("visible",{}),"focus":frame.get("focus",""),"dwell":frame.get("dwell",0),
		"room":frame.get("room",""),"history":history.slice(-5)}

func export_log(path: String) -> bool:
	if not debug or not OS.is_debug_build(): return false
	var f := FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"seed":str(rng.seed),"time":now,"events":history},"\t"))
	f.close()
	return true

func dump() -> Dictionary:
	return {"version":1,"seed":str(rng.seed),"rng":str(rng.state),"now":now,"stage":stage,"last":last_event,
		"recovery":recovery,"strong":strong_until,"tension":tension,"counts":counts,"until":until,"spent":_spent,
		"world":world,"active":active,"story":story_seen,"recent":_recent,"edges":_edges,"room":_last_room,
		"history":history}.duplicate(true)

# The checkpoint keeps the whole timeline. Reject a partial write before
# releasing any live actor or clearing a one-shot notification.
func _history_matches(data: Dictionary) -> bool:
	var starts := {}
	var spent := {}
	var seen := {}
	var playing := ""
	var previous := 0.0
	const ROUNDING := 0.00051 # _record snaps to milliseconds.
	for row in data.history:
		if not row is Dictionary or not catalog.has(row.get("id")) or typeof(row.get("time")) not in [TYPE_INT,TYPE_FLOAT]: return false
		for k in ["phase","note","stage","focus","room"]:
			if not row.get(k) is String: return false
		if not is_finite(row.time) or row.time<previous or row.time>data.now+ROUNDING: return false
		previous = row.time
		var e: Dictionary = catalog[row.id]
		if row.stage not in e.stages: return false
		if row.phase=="story":
			if seen.has(row.id) or not data.story.has(row.id) or absf(data.story[row.id]-row.time)>ROUNDING: return false
			if not _sequence_ok(row.id,seen,row.time): return false
			seen[row.id] = row.time
			continue
		if e.mode!="ambient": return false
		match row.phase:
			"start":
				if playing!="": return false
				playing = row.id
				starts[row.id] = starts.get(row.id,0)+1
				spent[row.stage] = spent.get(row.stage,0)+1
			"finish","interrupt":
				if playing!=row.id: return false
				playing = ""
			"reset":
				if playing==row.id: return false
				starts.erase(row.id)
			"skip","declined": pass
			_: return false
	if playing!=data.active.get("id","") or seen.size()!=data.story.size(): return false
	if starts.size()!=data.counts.size() or starts.size()!=data.until.size() or spent.size()!=data.spent.size(): return false
	for id in starts:
		if starts[id]!=data.counts.get(id,-1) or not data.until.has(id): return false
	for chapter in spent:
		if spent[chapter]!=data.spent.get(chapter,-1): return false
	return true

func valid(data: Dictionary) -> bool:
	var model := dump()
	for k in model:
		if not data.has(k) or (typeof(data[k]) != typeof(model[k]) and not (typeof(model[k]) in [TYPE_INT,TYPE_FLOAT] and typeof(data[k]) in [TYPE_FLOAT,TYPE_INT])): return false
	if data.version != 1 or not data.seed.is_valid_int() or not data.rng.is_valid_int() or data.now < 0 or data.tension < 0 or data.tension > 100: return false
	if data.stage not in ["1","2","3","4","5","6"]: return false
	for k in ["now","last","tension","recovery","strong"]:
		if not is_finite(data[k]): return false
	for k in ["until","story","spent"]:
		for id in data[k]:
			var v = data[k][id]
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or v<0: return false
			if k=="spent":
				if id not in ["1","2","3","4","5","6"] or v!=int(v): return false
			elif not catalog.has(id) or catalog[id].mode != ("story" if k=="story" else "ambient"): return false
	for k in data.edges:
		if not catalog.has(k) or not data.edges[k] is bool: return false
	for item in data.recent:
		if not item is String: return false
	if not _history_matches(data): return false
	for id in data.counts:
		if not catalog.has(id) or catalog[id].mode != "ambient" or not typeof(data.counts[id]) in [TYPE_FLOAT,TYPE_INT] or data.counts[id]<1 or data.counts[id]>catalog[id].limit or int(data.counts[id])!=data.counts[id]: return false
	for id in data.story:
		if data.story[id] > data.now: return false
		if not _sequence_ok(id,data.story,data.story[id]): return false
		# Only ending branches exclude one another across the entire run.
		# C104 and C105, for example, share an actor but both belong in history.
		if id in ["C512","C513","C601","C602","C603","C606","C607"]:
			for other in catalog[id].exclusive:
				if data.story.has(other): return false
	var a: Dictionary = data.active
	if a.is_empty(): return true
	if not data.counts.has(a.get("id","")) or not data.stage in catalog[a.id].stages or not a.get("room") is String: return false
	for k in ["elapsed","duration","strength","variant"]:
		if not typeof(a.get(k)) in [TYPE_INT,TYPE_FLOAT]: return false
	return (a.variant == 0 or a.variant == 1) and is_equal_approx(a.duration,catalog[a.id].duration) and a.elapsed >= 0 and a.elapsed < a.duration and a.strength >= 0 and a.strength <= 1

func restore(data: Dictionary) -> bool:
	if not valid(data): return false
	cancel("reload")
	var d := data.duplicate(true)
	rng.seed = int(d.seed)
	rng.state = int(d.rng)
	now = d.now
	stage = d.stage
	last_event = d.last
	recovery = d.recovery
	strong_until = d.strong
	tension = d.tension
	counts = d.counts
	until = d.until
	_spent = d.spent
	world = d.world
	active = d.active
	story_seen = d.story
	_recent = d.recent
	_edges = d.edges
	_last_room = d.room
	history = d.history
	frame = {}
	return true

