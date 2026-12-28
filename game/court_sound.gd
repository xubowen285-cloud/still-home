extends RefCounted
## Short, fixed-position sounds from the actual objects in village_courts.
## Never write to the AI's noise channel or borrow a dialogue / chase slot.

# Lot, prop position, air movement or object contact, playback rate, near gain.
# Outer stacks flank the 30.5 / 48.5 m lanes. The two gardens face inwards.
const POINTS := [
	["West30_Fuel", Vector3(-40.59, 1.12, 27.81), "wood_tick", .78, -7.0],
	["West30_Fuel", Vector3(-40.89, 1.36, 33.54), "chopsticks", .76, -5.5],
	["East30_Wash", Vector3(41.09, 1.55, 33.39), "sleeve", 1.08, -7.0],
	["East30_Wash", Vector3(41.37, .35, 27.54), "brass_ring", .81, -8.0],
	["West48_Quilt", Vector3(-41.09, 1.35, 44.11), "sheet", .81, -8.5],
	["West48_Quilt", Vector3(-41.39, .42, 53.57), "keys", .66, -9.0],
	["East48_Tin", Vector3(40.68, 1.86, 45.82), "basin", .73, -8.5],
	["East48_Tin", Vector3(40.89, 1.25, 51.49), "cloth", 1.24, -9.0],
	["WestGarden", Vector3(-15.43, 1.35, 17.16), "wood_tick", 1.27, -8.0],
	["WestGarden", Vector3(-15.43, .87, 19.55), "quilt", 1.32, -8.5],
	["EastGarden", Vector3(16.03, .38, 52.58), "brass_ring", .64, -7.0],
	["EastGarden", Vector3(15.65, .73, 54.81), "wood_tick", .93, -6.5],
]
const NEAR := 5.7
const LEAVE := 7.0

# The phone and chapter transition can bypass village.tick entirely. A short
# playback guard still silences the tail. Tree pause freezes the source itself.
class PropSource extends AudioStreamPlayer3D:
	func reserved() -> bool:
		var v = get_parent()
		var g = v.g
		if not v.is_visible_in_tree() or g.mode != "play" or g.chapter_id not in [1, 6]: return true
		if g.changing or g.opening or g.locked or g.calling or g.hud.phone or g.hud.sub_left > 0.: return true
		if not g.sound.loaded or not g.sound.buses.has("amb") or g.sound.paused or g.sound.duck > .01: return true
		if g.sound.quiet_now or g.shock.busy: return true
		var shop = g.get("shop_shock")
		if shop and shop.busy: return true
		return g.secret != null and (g.secret.alert or g.secret.mode in ["listen", "inspect", "search", "chase", "lost", "caught"])

	func _process(_dt: float) -> void:
		if playing and reserved(): stop()
		if not playing: set_process(false)

var _source: PropSource
var _near := -1
var _dwell := 0.
var _rest := 0.
var _time := 0.
var _next := {}
var _visits := {}
var _heard := false

func build(village) -> void:
	if is_instance_valid(_source):
		if _source.get_parent() == village: return
		_source.stop()
		_source.queue_free()
	_source = PropSource.new()
	_source.name = "CourtFoley"
	_source.process_mode = Node.PROCESS_MODE_PAUSABLE
	_source.panning_strength = 1.35
	_source.unit_size = 3.65
	_source.max_distance = 10.5
	_source.max_db = -6.
	_source.attenuation_filter_cutoff_hz = 3800.
	_source.attenuation_filter_db = -9.
	village.add_child(_source)
	_source.set_process(false)
	_near = -1
	_next.clear()
	_visits.clear()
	_rest = 0.
	_time = 0.

func tick(dt: float) -> void:
	if not is_instance_valid(_source) or not _source.is_inside_tree() or _source.get_tree().paused: return
	if _source.reserved():
		if _source.playing: _source.stop()
		_dwell = 0.
		_rest = .75
		return
	var v = _source.get_parent()
	var g = v.g
	var ear: Vector3 = v.to_local(g.cam.global_position)
	_time += dt
	_rest = maxf(0., _rest - dt)
	if _source.playing:
		if ear.distance_squared_to(_source.position) > LEAVE * LEAVE: _source.stop()
		else: return
	# Keep the current prop at a boundary unless another is clearly nearer.
	var best := -1
	var limit := NEAR * NEAR
	if _near >= 0 and ear.distance_squared_to(POINTS[_near][1]) < LEAVE * LEAVE:
		best = _near
		limit = minf(limit, ear.distance_squared_to(POINTS[best][1]) * .8)
	for i in POINTS.size():
		var d := ear.distance_squared_to(POINTS[i][1])
		if d < limit:
			best = i
			limit = d
	if best != _near:
		_near = best
		_dwell = 0.
		_heard = false
	if best < 0 or _heard or _rest > 0.: return
	var p: Array = POINTS[best]
	if ear.distance_squared_to(p[1]) > NEAR * NEAR: return
	_dwell += dt
	if _dwell < .23 + (best % 4) * .07 or _time < _next.get(best, 0.): return
	_heard = true
	var takes: Array = g.sound.bank.get(p[2], [])
	if takes.is_empty(): return
	var visit: int = _visits.get(best, 0)
	var clip = g.sound.load_clip(p[2], (best + visit) % takes.size(), false)
	if not clip: return
	_source.bus = g.sound.buses.amb
	_source.position = p[1]
	_source.stream = clip
	_source.pitch_scale = p[3] * (1. if visit % 2 == 0 else .93)
	# One visibility query per sound. Stop just before the prop's own collider.
	var edge := _source.global_position.move_toward(g.cam.global_position, .23)
	var clear: bool = g.physics.stalk_clear(g.cam.global_position, edge)
	_source.volume_db = p[4] - (0. if clear else 10.) - (2. if g.calm else 0.)
	_source.play()
	_source.set_process(true)
	_visits[best] = visit + 1
	_next[best] = _time + 24. + best % 5
	_rest = 3.4
