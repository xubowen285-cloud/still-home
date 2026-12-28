extends RefCounted
## Call after player motion, in the physics tick. This class cannot move a camera
## or an actor. The host certifies which indirect image paths exist each tick.

const HOLD := 0.4
const ENTRY := 0.32
const MAX_FRAME := 0.16
const DOORS := {"gate":Vector3(0,0,8.11), "hall":Vector3(0,0,0.12), "kitchen":Vector3(-2.03,0,3.25)}
const DEFAULT_STATE := {
	"time":0.0, "room":"", "room_time":0.0, "next_room":"", "entry":0.0, "visits":{},
	"focus":"", "dwell":0.0, "seen":{}, "last_seen":{}, "still":0.0,
	"last_turn":-100.0, "prior_turn":-100.0, "doors":{}, "door_counts":{},
	"threshold":"", "threshold_time":0.0, "last_near":{}, "returns":{},
	"interactions":{}, "history":[]
}

var _targets := {}
var _hidden := {}
var _sweeps := {}
var _last := {}
var _prev_camera: Camera3D
var _lens := Projection.IDENTITY
var _state := DEFAULT_STATE.duplicate(true)
var _yaw_window := []
var _query := PhysicsRayQueryParameters3D.new()


func bind_target(id: String, box: AABB) -> void:
	if id.is_empty() or not box.has_volume() or not box.is_finite():
		_targets.erase(id)
		_hidden.erase(id)
		_sweeps.erase(id)
		return
	if _targets.get(id) != box:
		_hidden.erase(id)
	_targets[id] = box


func dump() -> Dictionary:
	return _state.duplicate(true)


func _number(value: Variant) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(value)


func valid(data: Dictionary) -> bool:
	for key in DEFAULT_STATE:
		if not data.has(key):
			return false
		if DEFAULT_STATE[key] is float:
			if not _number(data[key]) or (data[key] < 0 and key not in ["prior_turn","last_turn"]):
				return false
		elif typeof(data[key]) != typeof(DEFAULT_STATE[key]):
			return false
	for key in ["seen","visits","door_counts","returns","interactions","last_near","last_seen","doors"]:
		for id in data[key]:
			var v: Variant = data[key][id]
			if not id is String:
				return false
			if key == "doors":
				if not v is bool:
					return false
			elif not _number(v) or v < 0:
				return false
			elif key in ["last_near","last_seen"]:
				if v > data.time:
					return false
			elif v != int(v):
				return false
	if data.history.size() > 128:
		return false
	for row in data.history:
		if not row is Dictionary or not row.get("id") is String or not _number(row.get("time")):
			return false
		if row.time < 0 or row.time > data.time:
			return false
	return true


func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	_state = data.duplicate(true)
	for key in ["seen", "visits", "door_counts", "returns", "interactions"]:
		for id in _state[key]:
			_state[key][id] = int(_state[key][id])
	# Never restore a permit, a ray result or a previous camera transform.
	_reset_views()
	return true


func _reset_views() -> void:
	_hidden.clear()
	_sweeps.clear()
	_yaw_window.clear()
	_last.clear()
	_prev_camera = null


func _room(p: Vector3) -> String:
	if p.z >= 8.11:
		return "road"
	if p.z < 0.1 and absf(p.x) <= 3.85:
		return "hall"
	if p.x < -1.96 and p.z > 1.1 and p.z < 5.6:
		return "kitchen"
	return "yard"


func _location(room: String, dt: float) -> void:
	if _state.room != room:
		if _state.next_room != room:
			_state.next_room = room
			_state.entry = 0.0
		_state.entry += dt
		if _state.entry >= ENTRY or _state.room == "":
			_state.visits[room] = int(_state.visits.get(room, 0)) + 1
			_state.room = room
			_state.room_time = _state.entry
	else:
		_state.next_room = ""
		_state.entry = 0.0
		_state.room_time += dt


func _door(p: Vector3, dt: float, ctx: Dictionary, flags: Array[String]) -> void:
	var door := str(ctx.get("door_id",""))
	if door != "" and ctx.has("door_open"):
		var opened: bool = ctx.door_open
		if _state.doors.has(door) and _state.doors[door] != opened:
			_state.door_counts[door] = int(_state.door_counts.get(door, 0)) + 1
			flags.append("door_opened" if opened else "door_closed")
			_record(door + (".open" if opened else ".close"))
		_state.doors[door] = opened
	var near := str(ctx.get("threshold",""))
	if not ctx.has("threshold"):
		for id in DOORS:
			var limit := 1.05 if _state.threshold == id else 0.91
			if _flat(p - DOORS[id]).length() < limit:
				near = id
	if _state.threshold != near:
		_state.threshold = near
		_state.threshold_time = 0.0
		if near != "":
			var recent: bool = _state.time - _state.last_near.get(near,-100.0) <= 12.0
			_state.returns[near] = int(_state.returns.get(near,0)) + 1 if recent else 1
	if near != "":
		_state.last_near[near] = _state.time
		_state.threshold_time += dt
		if _state.threshold_time >= 4.0 or _state.returns[near] >= 3:
			flags.append("hesitant")


func _record(id: String) -> void:
	if id.is_empty():
		return
	_state.interactions[id] = int(_state.interactions.get(id,0)) + 1
	_state.history.append({"time":_state.time, "id":id})
	if _state.history.size() > 128:
		_state.history.pop_front()


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)


func _motion(view: Vector3, pos: Vector3, dt: float, flags: Array[String]) -> Dictionary:
	var prev: Vector3 = _last.get("direction",view)
	var delta := _flat(pos - _last.get("player_position",pos))
	var speed := delta.length() / dt
	var spin := prev.angle_to(view) / dt
	if view.y < -0.48:
		flags.append("looking_down")
	if view.y > 0.44:
		flags.append("looking_up")
	if _flat(view).length() > 0.32:
		var bearing := _flat(view).normalized()
		while not _yaw_window.is_empty() and _state.time - _yaw_window[0][0] > 1.6:
			_yaw_window.pop_front()
		for row in _yaw_window:
			if bearing.dot(row[1]) < -0.26 and _state.time - _state.last_turn > 0.25:
				_state.prior_turn = _state.last_turn
				_state.last_turn = _state.time
				_yaw_window.clear()
				break
		_yaw_window.append([_state.time,bearing])
	if _state.time - _state.last_turn < 0.65:
		flags.append("turned")
		if _state.last_turn - _state.prior_turn <= 8.0:
			flags.append("repeated_turn")
	if speed > 0.07:
		# Chapter I moves at 1.34 m/s outdoors, 1.04 indoors, 55% in zoom.
		flags.append("fast" if speed >= 1.22 else "slow")
		if delta.normalized().dot(_flat(view).normalized()) < -0.45:
			flags.append("backward")
		if _targets.has("grandma"):
			var to_actor := _flat(_targets.grandma.get_center() - pos)
			var travel := to_actor.normalized().dot(delta.normalized())
			if to_actor.length() <= 3.5 and absf(travel) >= 0.45:
				flags.append("approach" if travel > 0.0 else "retreat")
	_state.still = float(_state.still) + dt if speed < 0.07 and spin < 0.035 else 0.0
	if _state.still >= 12.0:
		flags.append("idle")
	return {"speed":speed, "angular_speed":spin, "movement_direction":delta.normalized()}


# Project all corners, clipping edges crossing the camera's near plane. A
# projected rectangle overestimates coverage, which protects peripheral cues.
func _project(cam: Camera3D, tr: Transform3D, box: AABB) -> Rect2:
	var pts := PackedVector3Array()
	var depth := PackedFloat32Array()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in 8:
		var p := box.get_endpoint(i)
		pts.append(p)
		depth.append((tr.origin - p).dot(tr.basis.z))
		if depth[i] >= cam.near:
			var xy := cam.unproject_position(p)
			lo = lo.min(xy)
			hi = hi.max(xy)
	for i in 8:
		if depth[i] >= cam.near:
			continue
		for mask in [1,2,4]:
			var j: int = i ^ mask
			if depth[j] >= cam.near:
				var t := inverse_lerp(depth[i],depth[j],cam.near)
				var xy := cam.unproject_position(pts[i].lerp(pts[j],t))
				lo = lo.min(xy)
				hi = hi.max(xy)
	return Rect2(lo,hi-lo) if lo.is_finite() else Rect2()


func _clear(space: PhysicsDirectSpaceState3D, eye: Vector3, target: Vector3) -> bool:
	_query.from = eye
	_query.to = target.move_toward(eye,0.002)
	return space.intersect_ray(_query).is_empty()


func _sight(cam: Camera3D, tr: Transform3D, screen: Rect2, box: AABB, out: Rect2) -> float:
	# A negative distance means peripheral sight only or no sight (-INF).
	var eye := tr.origin
	if box.has_point(eye):
		return -1.0
	var space := cam.get_world_3d().direct_space_state
	var ray := cam.project_ray_normal(screen.get_center())
	var hit: Variant = box.intersects_ray(eye,ray)
	if hit is Vector3 and eye.distance_to(hit) < cam.far and _clear(space,eye,hit):
		return eye.distance_to(hit)
	# The house and Grandma share a StaticBody. Query to the near surface
	# of the target, never exclude the entire body to get through her proxy.
	for i in 10:
		var point := box.get_center()
		if i == 1:
			var edge_ray := cam.project_ray_normal(out.get_center())
			var edge: Variant = box.intersects_ray(eye,edge_ray)
			if edge == null:
				continue
			point = edge
		elif i > 1:
			point = point.lerp(box.get_endpoint(i-2),0.89)
		if not cam.is_position_in_frustum(point):
			continue
		var front: Variant = box.intersects_ray(eye,(point-eye).normalized())
		if front is Vector3 and _clear(space,eye,front):
			return -1.0
	return -INF


func _lit(ctx: Dictionary, eye: Vector3, box: AABB) -> bool:
	if not ctx.get("flashlight",false):
		return false
	var axis: Vector3 = ctx.get("flash_dir",Vector3.ZERO)
	var angle := float(ctx.get("flash_angle",-1.0))
	if not axis.is_normalized() or not is_finite(angle) or angle <= 0.0:
		return true
	var v: Vector3 = box.get_center() - ctx.get("flash_origin",eye)
	var radius := box.size.length() * 0.5
	return v.length() <= radius or axis.angle_to(v) <= deg_to_rad(angle + 4.0) + asin(radius/v.length())


func _observe(cam: Camera3D, tr: Transform3D, ctx: Dictionary, dt: float, stable: bool) -> Dictionary:
	var screen := cam.get_viewport().get_visible_rect()
	var guard := screen.grow(minf(screen.size.x,screen.size.y)*0.14)
	var nearest := INF
	var result := {"visible":{}, "safe":{}, "blocked":{}, "coverage":{}, "focus":""}
	var skip: Array[RID] = []
	if ctx.get("player") is CollisionObject3D:
		skip.append(ctx.player.get_rid())
	_query.exclude = skip
	_query.collision_mask = int(ctx.get("sight_mask",1))
	_query.hit_from_inside = true
	for id in _targets:
		var box: AABB = _targets[id]
		var rect := _project(cam,tr,box)
		var area := rect.intersection(screen)
		var coverage := area.get_area()/maxf(1.0,screen.get_area())
		var sight := _sight(cam,tr,screen,box,area) if coverage > 0.0 else -INF
		result.coverage[id] = coverage
		result.visible[id] = sight > -INF
		if sight >= 0.0 and sight < nearest and coverage >= 0.00012:
			nearest = sight
			result.focus = id
		var why: Array[String] = []
		var swept: AABB = ctx.get("sweep",{}).get(id,box)
		if not swept.is_finite() or not swept.has_volume():
			why.append("invalid_sweep")
			swept = box
		swept = box.merge(swept)
		var bounds := rect if swept == box else _project(cam,tr,swept)
		if tr.origin.distance_to(swept.get_center()) < swept.size.length()*0.5 + 0.32:
			why.append("close")
		if bounds.has_area() and guard.intersects(bounds,true):
			why.append("screen_or_margin")
		if not ctx.get("indirect_checked",false):
			why.append("indirect_unknown")
		var paths: Variant = ctx.get("indirect",{}).get(id,[])
		if paths:
			why.append("indirect:" + str(paths))
		if _lit(ctx,tr.origin,swept):
			why.append("flashlight")
		if not stable or _sweeps.get(id) != swept:
			why.append("unstable")
		_sweeps[id] = swept
		_hidden[id] = float(_hidden.get(id,0.0)) + dt if why.is_empty() else 0.0
		if why.is_empty() and _hidden[id] < HOLD:
			why.append("settling")
		result.safe[id] = why.is_empty()
		result.blocked[id] = why
	return result


func _focus(target: String, dt: float, flags: Array[String]) -> void:
	if target != _state.focus:
		_state.dwell = 0.0
		_state.focus = target
	if target == "":
		return
	var previous: float = _state.dwell
	_state.dwell += minf(dt,MAX_FRAME)
	if _state.dwell >= HOLD:
		if previous < HOLD and _state.time - _state.last_seen.get(target,-100.0) >= 1.0:
			_state.seen[target] = int(_state.seen.get(target,0)) + 1
		_state.last_seen[target] = _state.time
		if _state.seen.get(target,0) >= 2:
			flags.append("recheck")


func sample(cam: Camera3D, dt: float, context: Dictionary) -> Dictionary:
	var active := is_instance_valid(cam) and cam.is_inside_tree() and cam.is_current()
	if not active or context.get("paused", false) or cam.get_tree().paused or dt <= 0.0 or not is_finite(dt):
		var frozen := context.duplicate()
		frozen.merge(_last,true)
		frozen.merge({"paused":true, "safe":{}, "flags":[], "blocked":{}, "visible":{}, "coverage":{},
			"room":_state.room, "room_time":_state.room_time, "focus":_state.focus, "dwell":_state.dwell,
			"seen":_state.seen.duplicate(), "visits":_state.visits.duplicate()},true)
		for id in _targets:
			frozen.safe[id] = false
			frozen.visible[id] = false
			frozen.blocked[id] = ["inactive"]
		_reset_views()
		return frozen
	if _prev_camera != cam:
		_reset_views()
	var tr := cam.get_camera_transform()
	var pos := tr.origin
	var feet := pos
	if context.get("player") is CollisionObject3D:
		feet = context.player.global_position
	var view := -tr.basis.z
	var flags: Array[String] = []
	_state.time += dt
	var room := str(context.get("room",_room(feet)))
	_location(room,dt)
	_door(feet,dt,context,flags)
	for id in context.get("interactions",[]):
		_record(str(id))
	var m := _motion(view,feet,dt,flags)
	var projection := cam.get_camera_projection()
	var stable: bool = _prev_camera == cam and dt <= MAX_FRAME and m.angular_speed <= 1.55 and m.speed < 3.2
	stable = stable and pos.distance_to(_last.get("position",pos)) <= 3.5*dt
	stable = stable and projection == _lens and cam.projection == Camera3D.PROJECTION_PERSPECTIVE
	var observation := _observe(cam,tr,context,dt,stable)
	# Looking at the phone UI or using the animated gate is not observing
	# the scenery behind it. Suppress memory before the dwell counter updates.
	if context.get("view_obscured",false) or "phone" in context.get("busy",[]) or "H101" in context.get("busy",[]):
		observation.focus = ""
		for id in _targets:
			_hidden[id] = 0.0
			observation.safe[id] = false
			observation.blocked[id].append("view_obscured")
	_focus(observation.focus,dt,flags)
	if room == _state.room and _state.visits.get(room,0) >= 2:
		flags.append("revisit")
	if room == _state.room and _state.room_time >= 25.0:
		flags.append("lingering")
	_last = {
		"position":pos, "player_position":feet, "direction":view, "room":room, "room_time":_state.room_time if room == _state.room else 0.0,
		"interactions":_state.interactions.duplicate(), "history":_state.history.duplicate(),
		"flags":flags, "dwell":_state.dwell, "seen":_state.seen.duplicate(), "visits":_state.visits.duplicate(),
		"door_counts":_state.door_counts.duplicate(), "doors":_state.doors.duplicate(), "threshold":_state.threshold
	}
	_last.merge(observation)
	_last.merge(m)
	_prev_camera = cam
	_lens = projection
	var result := context.duplicate()
	result.merge(_last,true)
	return result
