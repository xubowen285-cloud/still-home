extends RefCounted
## Optional C509 input adapter. Not mounted by Home. The chapter host owns
## the action markers, actor, camera, persistence and final story decision.
## An input alone cannot confirm an ending. Durations never decide a branch.
signal gesture(step: String, token: int)

const PROTECT := ["cover_left","silence","unroll_right","offer"]
const CHOICE := {"hide":"C512","hold":"C513"}
var aperture := 0.0
var action := ""
var token := 0
var result := ""
var protected_once := false
var _commit: Callable
var _armed := false
var _neutral := false
var _near := false
var _eye_ready := true
var _opening := 0.18
var _busy := false
var _suspended := false

func _init(host_commit: Callable) -> void:
	_commit = host_commit

# Call only after the host has observed C509 and completed both palm taps.
func arm() -> bool:
	if _armed or not _commit.is_valid(): return false
	_armed = true
	_neutral = false
	return true

# Right mouse is independent of the action keys, including during protection.
func peek(down: bool, wheel_steps := 0) -> void:
	if _suspended: return
	if not down:
		_eye_ready = true
		aperture = 0
	elif _eye_ready and result.is_empty():
		_opening = clampf(_opening + 0.05*wheel_steps,0.02,1.0)
		aperture = _opening

func _start(step: String) -> void:
	token += 1
	action = step
	_near = false
	_neutral = false
	gesture.emit(step,token)

# Feed every key edge (including release) and sample again before delivering
# an animation marker. A token belongs to one continuous movement only.
func keys(hide: bool, hold: bool) -> void:
	if not _armed or _suspended or _busy or result!="" or action in PROTECT: return
	if action in CHOICE:
		if (action=="hide" and hide and not hold) or (action=="hold" and hold and not hide): return
		if action=="hold" and _near and not protected_once and not hold and not hide:
			protected_once = true
			_start(PROTECT[0])
			return
		_start("return")
		return
	if action!="": return
	if hide and hold:
		_neutral = false
	elif not hide and not hold:
		_neutral = true
	elif _neutral:
		_start("hide" if hide else "hold")

# For an input-dependent marker the host MUST pass the current raw keys.
# Releasing on the exact completion frame vetoes the commit.
func marker(stamp: int, name: String, hide: bool, hold: bool) -> bool:
	if not _armed or _suspended or _busy or result!="" or stamp!=token or action=="": return false
	keys(hide,hold)
	if stamp!=token: return false
	if name=="near_hook" and action=="hold" and not _near:
		_near = true
		return true
	if name!="finished": return false
	if action in PROTECT or action=="return":
		var i := PROTECT.find(action)
		if i>=0 and i+1<PROTECT.size(): _start(PROTECT[i+1])
		else:
			_start("")
			keys(hide,hold)
		return true
	if not action in CHOICE: return false
	var id: String = CHOICE[action]
	_busy = true
	var accepted: bool = _commit.is_valid() and _commit.call(id)==true
	_busy = false
	if accepted:
		result = id
		aperture = 0
		_start("")
	else:
		_start("return")
	return accepted

# Call before pausing or on focus loss. Freeze actress-owned gestures at
# their existing pose. A cancelled player action does not spend protection.
func interrupt() -> void:
	_suspended = true
	_eye_ready = false
	aperture = 0
	_neutral = false
	if action in CHOICE and not _busy: _start("return")

func resume() -> void:
	_suspended = false

# Actor-held stages require an actual, matching host pose to resume. Save
# at a quiet boundary instead of guessing a sleeve transform on reload.
func snapshot() -> Dictionary:
	if not _armed or _busy or action!="": return {}
	return {"schema":1,"protected":protected_once,"result":result}

# Only restore into a fresh instance. The chapter's authoritative record
# must agree with the adapter. Do not replay the palm touches or decision.
func restore(data: Dictionary, host_result: String) -> bool:
	if _armed or data.get("schema")!=1 or not data.get("protected") is bool: return false
	if host_result not in ["","C512","C513"] or data.get("result")!=host_result: return false
	if not arm(): return false
	result = host_result
	protected_once = data.protected
	interrupt()
	resume()
	return true
