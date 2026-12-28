extends RefCounted
## A visitor to the kitchen performance. Only the story may call greet(),
## advance a chapter or commit a choice. All distances are in metres.

signal walk_finished(result: String)

const Cast = preload("res://grandma.gd")
const KITCHEN_EFFECTS := ["grandma_pause", "grandma_listen"]
const STORY_STATES := {
	"2": ["serving", "eating", "sleeve", "wrist", "washing", "waiting"],
	"3": ["away", "eating", "listening", "speaking", "offering"],
	"4": ["waiting", "still", "speaking"],
	"5": ["seated", "listening", "watching", "still", "waiting", "away"],
	"6": ["away", "story"]
}

# SkeletonModifier3D operates after the base animation. Godot removes the
# additive offset after skinning, so neither the IK solve nor the next frame
# inherits it. The neck never points at the camera or tracks it through walls.
class ListeningPose extends SkeletonModifier3D:
	var lean := 0.0
	var yaw := 0.0
	var glance := Vector2.ZERO
	var head := -1
	var neck := -1

	func _process_modification() -> void:
		if lean <= 0.0 and glance.is_zero_approx():
			return
		var sk := get_skeleton()
		for joint: int in [neck, head]:
			var share := 0.4 if joint == neck else 0.6
			var rest := sk.get_bone_global_rest(joint).basis.orthonormalized()
			var tilt := Vector3(-0.106, yaw, -0.067) * lean + Vector3(glance.y, glance.x, 0)
			var delta := Basis.from_euler(tilt * share)
			var local := (rest.transposed() * delta * rest).get_rotation_quaternion()
			sk.set_bone_pose_rotation(joint, sk.get_bone_pose_rotation(joint) * local)

var state := "absent"
var effect := ""
var _cast: Cast
var _pose: ListeningPose
var _mouth_bone: BoneAttachment3D
var _voice_origin: Marker3D
var _stage := ""
var _room := ""
var _distance := INF
var _last := Vector2.INF
var _pace := 0.0
var _heard := 0.0
var _audible := false
var _free := false
var _duration := 0.0
var _elapsed := 0.0
var _waiting := false
var _hold_origin := -1.0
var _hold_beat := -1
var _variant := 0
var _anchor := Vector2.ZERO
var _holding := 0.0
var _walker: CharacterBody3D
var _route := PackedVector3Array()
var _speed := 0.0
var _blocked := 0.0

func bind(actor: Node) -> void:
	_stop_walk("unbound")
	end()
	if is_instance_valid(_mouth_bone):
		_mouth_bone.queue_free()
	_mouth_bone = null
	_voice_origin = null
	if is_instance_valid(_pose):
		_pose.active = false
		_pose.queue_free()
	_pose = null
	_free = false
	_last = Vector2.INF
	_pace = 0.0
	_heard = 0.0
	_audible = false
	_holding = 0.0
	_cast = actor as Cast
	state = "absent"
	if not is_instance_valid(_cast) or not is_instance_valid(_cast.sk):
		return
	var head := _cast.sk.find_bone("head")
	var neck := _cast.sk.find_bone("neck")
	if head >= 0 and neck >= 0:
		_pose = ListeningPose.new()
		_pose.name = "KitchenListening"
		_pose.head = head
		_pose.neck = neck
		_cast.sk.add_child(_pose)
	_describe_cast()

# Optional host attachment. Bind the mixer's actor key to the returned
# node, never to the camera. This adapter does not start or modify a clip.
func voice_origin() -> Marker3D:
	if not is_instance_valid(_cast) or not is_instance_valid(_cast.sk) or not is_instance_valid(_cast.face):
		return null
	if not _cast.sk.is_inside_tree() or _cast.sk.is_queued_for_deletion(): return null
	if is_instance_valid(_voice_origin) and _voice_origin.is_inside_tree(): return _voice_origin
	var head := _cast.sk.find_bone("head")
	if head < 0: return null
	# Centroid of the central lip vertices in the 0.1.1 rest mesh, metres.
	var rest_point := Vector3(0.000023,1.364656,0.215569)
	_mouth_bone = BoneAttachment3D.new()
	_mouth_bone.name = "DirectorHead"
	_cast.sk.add_child(_mouth_bone)
	_mouth_bone.bone_idx = head
	_voice_origin = Marker3D.new()
	_voice_origin.name = "VoiceOrigin"
	_voice_origin.position = _cast.sk.get_bone_global_rest(head).affine_inverse() * rest_point
	_mouth_bone.add_child(_voice_origin)
	return _voice_origin

func _cooking() -> bool:
	return is_instance_valid(_cast) and _cast.is_inside_tree() and _cast.is_node_ready() \
		and not _cast.requested and _cast.turn < 0 and not _cast.spoken and not _cast.speaking

func can_begin(key: String) -> bool:
	return effect.is_empty() and key in KITCHEN_EFFECTS and _free and _stage == "1" \
		and _room in ["yard", "kitchen"] and _cooking() and _cast.can_process() \
		and _distance <= 3.4 and (_audible or heard_step()) \
		and (key != "grandma_listen" or is_instance_valid(_pose))

func heard_step() -> bool:
	return _heard > 0.0

func begin(key: String, duration: float, variant := -1) -> bool:
	if not can_begin(key) or not is_finite(duration) or duration < 0.8:
		return false
	effect = key
	_duration = minf(duration, 3.5)
	_elapsed = 0.0
	_waiting = true
	_variant = variant if variant in [0, 1] else 1 - _variant
	_try_rest()
	return true

func _try_rest() -> void:
	# Cast uses the last 355 ms of a beat to raise/drop the blade. Extend only
	# the contact plateau. A pending chop always lands with its original sound.
	if Cast.BEATS[_cast.beat] - _cast.period < 0.355:
		return
	_waiting = false
	_hold_origin = _cast.period
	_hold_beat = _cast.beat
	var beat := 0.44 if _variant == 0 else 0.62
	_cast.period -= minf(beat, _duration - _elapsed)
	if is_instance_valid(_pose):
		_pose.yaw = -0.19 if _variant == 0 else -0.25

func end() -> void:
	_stop_walk("cancelled")
	if _hold_origin >= 0.0 and is_instance_valid(_cast) and _cast.turn < 0.0 and _cast.beat == _hold_beat:
		_cast.period = maxf(_cast.period, _hold_origin)
	_hold_origin = -1.0
	_waiting = false
	effect = ""
	_elapsed = 0.0
	_duration = 0.0
	if _stage == "1":
		_describe_cast()

func _footfalls(dt: float, frame: Dictionary) -> void:
	var p: Vector3 = frame.get("player_position", frame.get("position", Vector3.INF))
	var flat := Vector2(p.x, p.z)
	_distance = flat.distance_to(Vector2(Cast.BASE.x, Cast.BASE.z))
	_heard = maxf(0, _heard - dt)
	var facts = frame.get("facts", [])
	_audible = frame.get("heard_step", false) or (facts.get("heard_step", false) if facts is Dictionary else "heard_step" in facts)
	if _stage != "1" or not _free or _distance > 3.8 or _room not in ["yard", "kitchen"]:
		_last = Vector2.INF
		_audible = false
		_heard = 0.0
		_pace = 0.0
		return
	# Explicit auditory routing wins. Otherwise match main.gd's grounded,
	# horizontal 61 cm step counter, ignoring camera bob and load-time jumps.
	if frame.has("grandma_heard") or frame.has("footfall"):
		if frame.get("grandma_heard", frame.get("footfall", false)):
			_heard = 2.4
		_pace = 0.0
	elif _last.is_finite() and dt > 0.0:
		var stride := flat.distance_to(_last)
		if stride > 2.0 * dt + 0.025 or dt > 0.25:
			_pace = 0.0
			_heard = 0.0
		else:
			_pace += stride
			if _pace > 0.61:
				_heard = 2.4
				_pace -= 0.61
	_last = flat

func _describe_cast() -> void:
	if not is_instance_valid(_cast):
		state = "absent"
	elif _cast.speaking:
		state = "speaking"
	elif _cast.spoken:
		state = "holding_bowl"
	elif _cast.requested or _cast.turn >= 0.0:
		state = "turning"
	elif effect == "grandma_listen" and not _waiting:
		state = "listening"
	elif _hold_origin >= 0.0:
		state = "at_rest"
	else:
		state = "cooking"

func _glance(dt: float, busy: Array) -> void:
	# After the original line, let the bowl occupy her attention between
	# glances. Never override the actor's own turn, lips, eyes or story cues.
	var offset := Vector2.ZERO
	# Home keeps C104 as the ambient lock after the actual turn has finished.
	if _stage == "1" and (_free or busy == ["C104"]) and is_instance_valid(_cast) and _cast.spoken \
			and not _cast.speaking and _cast.turn > 4.25:
		var base := Vector2(_cast.gaze, _cast.pitch)
		_holding -= dt
		if _holding <= 0:
			_anchor = base if _room == "kitchen" and _distance < 2.8 else Vector2(0, 0.17)
			_holding = 0.95 if _variant == 0 else 1.22
		offset = (_anchor - base).limit_length(0.38)
	else:
		_holding = 0
	_pose.glance = _pose.glance.move_toward(offset, dt * 1.35)

func tick(dt: float, frame: Dictionary) -> void:
	if frame.get("paused", false) or not is_finite(dt) or dt < 0.0:
		_free = false
		return
	var next := str(frame.get("stage", ""))
	if next != _stage:
		_stop_walk("stage_changed")
	_stage = next
	_room = frame.get("room", "")
	_free = frame.get("busy", []).is_empty()
	_footfalls(dt, frame)
	if not effect.is_empty():
		_elapsed += dt
		if _stage != "1" or not _free or not _cooking() or _elapsed >= _duration \
				or _room not in ["yard", "kitchen"] or (effect == "grandma_listen" and _distance > 3.8):
			end()
		elif _waiting:
			_try_rest()
		elif _hold_origin >= 0.0 and (_cast.beat != _hold_beat or _cast.period >= _hold_origin):
			_hold_origin = -1.0
	if is_instance_valid(_pose):
		_glance(dt, frame.get("busy", []))
		var attending := effect == "grandma_listen" and not _waiting and _duration - _elapsed > 0.52
		var rate := 1.45 if attending else 2.2
		_pose.lean = move_toward(_pose.lean, 1.0 if attending else 0.0, dt * rate)
	if _stage == "1":
		_describe_cast()
		return
	var cue: String = frame.get("grandma_state", "")
	state = cue if cue in STORY_STATES.get(_stage, []) else "story"
	if not _route.is_empty():
		if not _free or not cue.is_empty():
			_stop_walk("preempted")
		elif dt > 0.0:
			_walk_step(dt)

# Later scenes supply their own grounded, animated CharacterBody3D and an
# approved level route. Never move Chapter 1's actor out of its fixed collider.
func request_walk(body: CharacterBody3D, route: PackedVector3Array, speed: float) -> bool:
	if _stage not in ["2", "3", "4", "5"] or not _free or state != "story" \
			or not _route.is_empty() or not is_instance_valid(body) or not body.is_inside_tree() \
			or body.get_shape_owners().is_empty() or body.collision_mask == 0 \
			or route.is_empty() or not is_finite(speed) or speed <= 0.0:
		return false
	for waypoint in route:
		if not waypoint.is_finite() or absf(waypoint.y - body.global_position.y) > 0.035:
			return false
	_walker = body
	_route = route.duplicate()
	_speed = minf(speed, 0.96)
	_blocked = 0.0
	state = "walking"
	return true

func _walk_step(dt: float) -> void:
	if not is_instance_valid(_walker) or not _walker.is_inside_tree():
		_stop_walk("missing_body")
		return
	var gap := (_route[0] - _walker.global_position).slide(Vector3.UP)
	# Cap displacement after a hitch, but use full unpaused time for
	# surrendering the route to the story when the player blocks it.
	var step := gap.limit_length(_speed * minf(dt,0.1))
	var next := _walker.global_transform.translated(step)
	var support := KinematicCollision3D.new()
	if _walker.test_move(_walker.global_transform, step) \
			or not _walker.test_move(next, Vector3.DOWN * 0.055, support) \
			or support.get_normal().y < cos(_walker.floor_max_angle):
		state = "blocked"
		_blocked += dt
		if _blocked >= 2.0 - 1e-6:
			_stop_walk("blocked")
		return
	state = "walking"
	_blocked = 0.0
	_walker.move_and_collide(step)
	if _walker.global_position.distance_to(_route[0]) <= 0.04:
		_route.remove_at(0)
		if _route.is_empty():
			_stop_walk("arrived")

func _stop_walk(reason: String) -> void:
	if _route.is_empty() and reason != "arrived":
		return
	_route.clear()
	_walker = null
	if state in ["blocked", "walking"]:
		state = "story"
	walk_finished.emit(reason)

func dump() -> Dictionary:
	return {"stage": _stage, "variant": _variant, "effect": effect, "elapsed": _elapsed,
		"heard": _heard, "pace": _pace,
		"duration": _duration, "waiting": _waiting, "walking": not _route.is_empty(),
		"lean": _pose.lean if is_instance_valid(_pose) else 0.0}

# The host owns position, knife phase and all story latches. Never rewind
# speech or synthesize another chop when resuming an optional gesture.
func restore(data: Dictionary) -> void:
	_stop_walk("reload")
	end()
	_last = Vector2.INF
	_free = false
	_audible = false
	_heard = clampf(float(data.get("heard", 0)), 0, 2.4)
	_pace = clampf(float(data.get("pace", 0)), 0, 0.61)
	_variant = clampi(int(data.get("variant", 0)), 0, 1)
	if is_instance_valid(_pose):
		_pose.lean = 0.0
		_pose.glance = Vector2.ZERO
		_holding = 0
		_pose.yaw = -0.19 if _variant == 0 else -0.25
	if not _cooking() or data.get("stage") != "1" or data.get("effect") not in KITCHEN_EFFECTS:
		return
	var duration := clampf(float(data.get("duration", 0)), 0, 3.5)
	var elapsed := maxf(float(data.get("elapsed", duration)), 0.0)
	if elapsed >= duration:
		return
	effect = data.effect
	_duration = duration
	_elapsed = elapsed
	_waiting = data.get("waiting", false)
	if is_instance_valid(_pose) and effect == "grandma_listen":
		_pose.lean = clampf(float(data.get("lean", 0)), 0, 1)
