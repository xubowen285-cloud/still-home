extends SceneTree
## Feed real adapter key edges and mocked chapter markers. No playable bed scene.
const Response := preload("res://horror_director/final_response.gd")
const Director := preload("res://horror_director/director.gd")
var checks := 0
var failures := 0
var commits := []
var steps := []
var director
var accept := true

func verify(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)

func commit(id: String) -> bool:
	if not accept or not commits.is_empty(): return false
	director.tick(0.01,{"room":"bedroom","stage":"5","facts":["decision_hide" if id=="C512" else "decision_hold"]})
	if not director.story(id): return false
	commits.append(id)
	return true

func receive(step: String, _stamp: int):
	if not step.is_empty(): steps.append(step)

func build() -> Response:
	var r := Response.new(commit)
	r.gesture.connect(receive)
	return r

func finish(r: Response, hide:=false, hold:=false) -> bool:
	return r.marker(r.token,"finished",hide,hold)

func scenario(hide: bool):
	commits.clear()
	steps.clear()
	director = Director.new(512 if hide else 513)
	director.tick(0.05,{"stage":"5","room":"bedroom","facts":["practice_complete","final_round"]})
	var r := build()
	r.keys(false,true)
	verify(not finish(r,false,true) and r.snapshot().is_empty(),"practice cannot choose")
	verify(director.story("C509") and r.arm() and not r.arm(),"double tap once")
	r.keys(false,true)
	verify(r.action=="" and not finish(r,false,true),"pre-held key")
	r.keys(false,false)
	for i in 36000:
		r.peek(i%2==0,1 if i%3 else -1)
		r.keys(false,false)
		director.tick(1.0/60,{"stage":"5","room":"bedroom","facts":["awaiting_answer"],"flags":["idle","recheck"]})
	verify(commits.is_empty() and director.active.is_empty() and r.aperture==0,"600 simulated seconds and peek never decide")
	r.keys(true,true)
	r.keys(false,true)
	verify(r.action=="","two keys require release")
	for i in 3:
		r.keys(false,false)
		r.keys(false,true)
		var old := r.token
		r.keys(false,false)
		verify(not r.marker(old,"finished",false,true) and r.action=="return" and finish(r),"tap cannot accumulate")
	r.keys(true,false)
	r.keys(false,true)
	verify(r.action=="return" and finish(r,false,true),"direct switch retracts")
	r.keys(false,true)
	verify(r.action=="","held through retract")
	r.keys(false,false)
	r.keys(false,true)
	r.peek(true,2)
	verify(r.marker(r.token,"near_hook",false,true) and r.aperture>0,"near contact while looking")
	r.interrupt()
	r.peek(true)
	verify(not finish(r) and r.action=="return","ignore markers while paused")
	r.resume()
	r.peek(true)
	verify(r.aperture==0 and not r.protected_once and r.action=="return" and finish(r,false,true),"focus loss preserves unused gesture")
	r.keys(false,false)
	r.keys(false,true)
	r.peek(false)
	r.peek(true)
	r.peek(false)
	verify(r.aperture==0 and r.action=="hold","release RMB closes eye only")
	verify(r.marker(r.token,"near_hook",false,true) and not finish(r),"release on last frame wins")
	verify(r.protected_once and r.snapshot().is_empty(),"no save mid-sleeve")
	for phase in ["cover_left","silence","unroll_right","offer"]:
		var stamp := r.token
		r.keys(true,false)
		r.interrupt()
		verify(not finish(r,true,false),"pause freezes "+phase)
		r.resume()
		verify(r.action==phase and finish(r,true,false) and not r.marker(stamp,"finished",true,false),"once only "+phase)
	r.keys(true,false)
	verify(commits.is_empty() and r.action=="" and r.protected_once,"guardian never chooses")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(r.snapshot()))
	r = build()
	verify(not r.restore(saved,"C513") and not r.restore({"schema":1,"protected":1,"result":""},""),"reject conflicting or malformed snapshot")
	verify(r.restore(saved,"") and r.protected_once,"load quiet checkpoint")
	r.keys(true,false)
	verify(r.action=="","release after reload")
	r.keys(false,false)
	r.keys(false,true)
	verify(r.marker(r.token,"near_hook",false,true) and not finish(r) and r.action=="return" and finish(r),"second regret does not repeat")
	accept = false
	r.keys(hide,not hide)
	verify(not finish(r,hide,not hide) and commits.is_empty() and finish(r),"failed host commit reopens both choices")
	accept = true
	r.keys(hide,not hide)
	var chosen := "C512" if hide else "C513"
	var old_token := r.token
	verify(finish(r,hide,not hide) and commits==[chosen] and director.story_seen.has(chosen),"closed-eye explicit choice "+chosen)
	r.keys(not hide,hide)
	r.interrupt()
	verify(not r.marker(old_token,"finished",hide,not hide) and r.result==chosen,"late callback cannot change choice")
	var locked := build()
	verify(locked.restore(r.snapshot(),chosen) and not locked.arm(),"authoritative result survives load")
	locked.keys(false,false)
	locked.keys(not hide,hide)
	verify(not finish(locked,not hide,hide) and commits==[chosen],"opposite input has no effect")
	verify(steps.count("cover_left")==1 and steps.count("offer")==1,"one protection per run")
	print("BRANCH ",chosen," commits=",commits," steps=",steps)

func _initialize():
	scenario(false)
	scenario(true)
	print("checks=",checks," failures=",failures)
	quit(1 if failures else 0)

