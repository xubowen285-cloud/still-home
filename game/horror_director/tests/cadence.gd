extends SceneTree
## 036/037. Exercise the shipped scheduler, bank and odds in isolation.
## Each pulse is a complete sensor snapshot, not a simulated body or route.
const Director := preload("res://horror_director/director.gd")
const OUT := "res://horror_director/verification/cadence.json"
const HZ := 8
const DT := 1.0 / HZ
const OFFSET := 10
const HORIZON := 600
const SEEDS := 96
const FIRST := 31001
const INTERVALS := [1, 5, 10, 20, 30]
var bank: Array
var frames := {}
var ids := []
var errors := 0


func check(ok: bool, detail: String) -> void:
	if not ok:
		errors += 1
		if errors <= 8:
			printerr("FAIL ", detail)


func snapshot(room: String, item: Dictionary = {}) -> Dictionary:
	var f := {"room":room, "stage":"1", "flags":[], "focus":"", "dwell":0.0,
		"seen":{"gate":1,"chair":1,"tv":1,"well":1,"portrait":1,"grandma":1,"coffin":1,"window":1},
		"facts":["cooking","near_kitchen","heard_step"], "safe":{"chair":true},
		"visible":{"portrait":true,"well":true,"window":true}, "visits":{"hall":2,"yard":2}}
	if not item.is_empty():
		if item.trigger.begins_with("focus:") or item.trigger == "recheck":
			f.focus = item.target
			f.dwell = item.get("hold",1.6) + 0.2
		if not item.trigger.begins_with("focus:"):
			f.flags = [item.trigger]
	return f


func validate_frames() -> void:
	var director := Director.new(FIRST,bank)
	for e in director.ambient:
		ids.append(e.id)
		frames[e.id] = snapshot(e.room,e)
		frames[e.room] = snapshot(e.room)
	# Each isolated pulse must offer exactly its named event. No odds changed.
	for id in ids:
		var probe := Director.new(FIRST,bank)
		for i in range(OFFSET*HZ):
			probe.tick(DT,frames[frames[id].room])
		probe.frame = frames[id]
		for other in ids:
			check((probe.reason(other) == "") == (id == other),id + " vs " + other)
	check(ids.size() == 10,"unexpected chapter-one pool")


func run_period(period: int, run_seed: int, diagnostics: bool) -> Dictionary:
	var d := Director.new(run_seed,bank)
	d.debug = diagnostics  # Only enables "skip" rows. No force/reset or tuning.
	var starts := []
	var skip_times := []
	var cadence_skips := []
	var boundary_exits := []
	var blocked := {"owner":0, "recovery":0, "budget":0}
	var cursor := 0
	var room := "yard"
	var pulses := 0
	var next_tick := OFFSET * HZ
	var label := "%ss seed=%d" % [period,run_seed]
	for step in range(1,(HORIZON+OFFSET)*HZ+1):
		if step != next_tick:
			d.tick(DT,frames[room])
			continue
		next_tick += period * HZ
		pulses += 1
		var id: String
		# While a cue is still playing, re-present the same sensor signal.
		# On its exact end tick a room change can be reported as "left"
		# instead of "elapsed". Inspect and retain those ties separately.
		if not d.active.is_empty() and d.active.elapsed + DT < d.active.duration:
			id = d.active.id
		else:
			for unused in ids:
				id = ids[cursor % ids.size()]
				cursor += 1
				if d.counts.get(id,0) < d.catalog[id].limit:
					break
		room = frames[id].room
		var previous_recovery: float = d.recovery
		var before := d.history.size()
		d.tick(DT,frames[id])
		var latest: Dictionary = d.history[-1] if d.history.size() > before else {}
		match latest.get("phase",""):
			"start":
				var e: Dictionary = d.catalog[id]
				var rest: float = d.recovery - d.now - e.duration
				var base: float = d.tuning.gap[int(e.level)]
				check(latest.id == id and latest.note == "behavior",label + " wrong start")
				check(d.now >= previous_recovery,label + " recovery breached")
				check(rest >= 0.91*base-0.00001 and rest <= 1.48*base+0.00001,label + " rest")
				check(is_equal_approx(d.until[id],d.now+e.duration+e.cooldown),label + " cooldown")
				check(d.counts[id] <= e.limit,label + " repeat")
				starts.append([d.now,id,d.recovery,d.until[id]])
			"skip":
				check(latest.id == id and latest.note in ["quiet","cadence"],label + " wrong skip")
				if latest.note == "cadence":
					cadence_skips.append([d.now,id])
				skip_times.append(d.now)
			_:
				var why := d.reason(id).get_slice(":",0)
				if not diagnostics and why == "":
					skip_times.append(d.now)
				elif blocked.has(why):
					blocked[why] += 1
					if why == "budget":
						break
				else:
					check(false,label + " unexpected blocker " + why + " " + id)
		if blocked.budget:
			break
	var start_count := 0
	for row in d.history:
		if row.phase == "start": start_count += 1
		if row.phase == "interrupt":
			var previous: Array = starts[start_count-1]
			var due: float = previous[0] + d.catalog[previous[1]].duration
			check(row.note == "left" and row.id == previous[1] and is_equal_approx(row.time,due),
				label + " early interruption " + row.id + " " + str(row.time))
			boundary_exits.append([row.time,row.id,row.note])
		else:
			check(row.phase in ["start","finish","skip"],label + " unexpected phase " + row.phase)
	check(start_count == starts.size() and starts.size() <= d.tuning.budget,label + " total")
	check(pulses == starts.size()+skip_times.size()+blocked.owner+blocked.recovery+blocked.budget,label+" accounting")
	return {"seed":run_seed,"period":period,"starts":starts,"skip_times":skip_times,
		"blocked":blocked,"pulses":pulses,"end":d.now,"boundary_exits":boundary_exits,
		"cadence_skips":cadence_skips}


func hold(run_seed: int) -> Dictionary:
	var d := Director.new(run_seed,bank)
	d.debug = true
	for i in range(OFFSET*HZ-1):
		d.tick(DT,frames.hall)
	for i in range(HORIZON*HZ+1):
		d.tick(DT,frames.HD10)
	var draws := []
	for row in d.history:
		if row.phase in ["start","skip"]:
			draws.append([row.time,row.phase,row.id])
	check(draws.size() == 1 and draws[0][0] == OFFSET and draws[0][2] == "HD10","hold " + str(run_seed))
	return {"seed":run_seed,"draws":draws,"end":d.now}


func _initialize() -> void:
	var source := {}
	for path in ["res://horror_director/director.gd", Director.BANK, "res://horror_director/tests/cadence.gd"]:
		source[path.trim_prefix("res://")] = FileAccess.get_sha256(path)
	bank = JSON.parse_string(FileAccess.get_file_as_string(Director.BANK))
	validate_frames()
	if errors:
		quit(1)
		return
	var runs := []
	var held := []
	var replay := 0
	for period in INTERVALS:
		for index in range(SEEDS):
			var trial := run_period(period,FIRST+index,true)
			if index < 4:
				var plain := run_period(period,FIRST+index,false)
				# The public trace cannot distinguish the two kinds of silence.
				plain.cadence_skips = trial.cadence_skips
				check(trial == plain,"diagnostics changed trial")
				replay += 1
			runs.append(trial)
		print("Pulse interval ",period," s, ",SEEDS," seeds, errors=",errors)
	for index in range(24):
		held.append(hold(FIRST+index))
	for key in source:
		check(source[key] == FileAccess.get_sha256("res://"+key),"source changed mid-run: "+key)
	var output := {"godot":Engine.get_version_info().string, "version":ProjectSettings.get_setting("application/config/version"),
		"hz":HZ,"offset":OFFSET,"window":HORIZON,"seeds":SEEDS,"first":FIRST,"periods":INTERVALS,
		"tuning":Director.DEFAULTS,"errors":errors,"diagnostic_replays":replay,"source_sha256":source,
		"order":ids,"runs":runs,"held":held}
	var file := FileAccess.open(ProjectSettings.globalize_path(OUT),FileAccess.WRITE)
	check(file != null,"cannot write cadence.json")
	if file:
		file.store_string(JSON.stringify(output,"",true,true))
		file.close()
	print("Cadence runs=",runs.size()," held=",held.size()," replays=",replay," errors=",errors)
	quit(1 if errors else 0)
