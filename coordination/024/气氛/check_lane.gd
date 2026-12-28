extends SceneTree
## External scene harness. No packed-scene changes, saves or gameplay input.
const Air = preload("lane_air.gd")
const VIEWS := [
	[Vector3(0,1.61,55.5), Vector3(0,1.0,44.0)],
	[Vector3(-1.1,1.55,42.9), Vector3(-1.35,1.0,38.3)],
	[Vector3(0.2,1.63,33.0), Vector3(1.2,0.2,27.8)],
	[Vector3(-0.6,1.58,30.5), Vector3(13.5,1.15,30.5)],
	[Vector3(-24,0.82,48.5), Vector3(-36,0.46,48.5)],
	[Vector3(6.54,1.55,10.4), Vector3(6.56,0.85,3.5)],
	[Vector3(0.45,1.61,18.5), Vector3(-1.17,1.06,14.7)]
]
var g
var v
var air
var checks := 0
var errors := 0
var preview := false
var view := 0
var shots := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ", label)

func _attach() -> void:
	air = Air.new()
	v.add_child(air)
	air.build(v)

func _camera(p: Vector3) -> void:
	g.cam.global_position = p
	air._process(1.0 / 60.0)

func _point(f: Dictionary, i: int) -> Vector3:
	# Dummy does not store MultiMesh renderer state. Read the upload data.
	var data: PackedFloat32Array = f.buffer
	return Vector3(data[16*i + 3], data[16*i + 7], data[16*i + 11])

func _set_view(i: int) -> void:
	view = i
	g.cam.global_position = VIEWS[i][0]
	g.cam.look_at(VIEWS[i][1])
	root.title = "村路 %d  |  %s  |  画质 %d  |  1–7 视点   Space 对照   Q 画质   Esc 退出" % [
		i + 1, "气氛" if air != null else "原景", g.quality]

func _process(_dt: float) -> bool:
	if not preview: return false
	if Input.is_key_pressed(KEY_ESCAPE): return true
	for i in VIEWS.size():
		if Input.is_key_pressed(KEY_1 + i) and view != i: _set_view(i)
	var pressed := 1 if Input.is_key_pressed(KEY_SPACE) else 2 if Input.is_key_pressed(KEY_Q) else 0
	if pressed != shots and pressed:
		if pressed == 1:
			if air != null:
				air.free()
				air = null
			else:
				_attach()
		else:
			g.quality = (g.quality + 1) % 3
			g.apply_quality()
		_set_view(view)
	shots = pressed
	return false

func _lights() -> Dictionary:
	var state := {}
	for l in v.get_children():
		if l is Light3D:
			state[l] = [l.light_energy, l.light_color, l.light_volumetric_fog_energy,
				l.light_specular, l.visible, l.shadow_enabled, l.transform]
	return state

func _scan(path: Array, q: int) -> void:
	g.quality = q
	g.apply_quality()
	var frames := 0
	var peak := Vector3i.ZERO
	var max_density := 0.0
	var max_y := 0.0
	var start := Time.get_ticks_usec()
	for p in path:
		_camera(p)
		frames += 1
		var samples := 0
		var pools := 0
		var cuts := 0
		for f in air._fixtures:
			if f.body.visible: samples += f.body.multimesh.visible_instance_count
		for w in air._wisps:
			if w.node.visible:
				pools += 1
				max_density = maxf(max_density, w.node.material.density)
				max_y = maxf(max_y, w.node.position.y + 0.5 * w.node.size.y)
		for l in air._cuts:
			if l.visible: cuts += 1
		peak = peak.max(Vector3i(samples, pools, cuts))
	var us := float(Time.get_ticks_usec() - start) / frames
	print("quality=%d samples=%d peak_motes=%d peak_mist=%d peak_cuts=%d mist_top=%.3fm density=%.4f scan_us=%.2f" %
		[q, frames, peak.x, peak.y, peak.z, max_y, max_density, us])
	_check(peak.x > 0 and peak.x <= 2 * Air.COUNTS[q], "dust budget")
	_check(peak.y > 0 and peak.y <= 6, "mist budget")
	_check(peak.z > 0 and peak.z <= 2, "moonlight budget")
	_check(max_y < 0.61 and max_density <= 0.049, "mist height/density")

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.hud.hide()
	v = g.village
	var baseline := _lights()
	var env: Environment = g.light.env
	var global_before := [env.tonemap_exposure, env.fog_density, env.volumetric_fog_density, env.glow_intensity]
	var path_mat = v.materials.path
	_attach()
	if "--lane-preview" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		preview = true
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280, 720)
		_set_view(0)
		return
	air.build(v)
	_check(air._night and air._fixtures.size() == 5 and air.get_child_count() == 25, "five pairs, no duplication")
	_check(air._cuts.size() == 4 and air._wisps.size() == 16, "four lanes")
	for i in VIEWS.size():
		_set_view(i)
		air._process(0.016)
		_check(g.cam.global_position.is_equal_approx(VIEWS[i][0]) and
			(-g.cam.global_basis.z).dot(g.cam.global_position.direction_to(VIEWS[i][1])) > 0.999,
			"preview pose %d" % (i + 1))
	var edited := _lights()
	var count := 0
	for l in edited:
		if baseline[l] == edited[l]: continue
		count += 1
		_check(l.position.y >= 4.0 and l.light_energy <= baseline[l][0] and l.light_specular <= baseline[l][3], "streetlamp only")
		_check(l.shadow_enabled == baseline[l][5] and l.transform == baseline[l][6], "retain placement")
	_check(count == 10, "exactly five head/halo pairs")
	_check(air._fixtures[0].tint.b < air._fixtures[-1].tint.b, "station warmer than side lane")
	for l in air._cuts:
		_check(not l.shadow_enabled and l.light_energy <= 0.73 and l.distance_fade_enabled, "dim unshadowed fill")
	var path := []
	for i in 201:
		for x in [-1.4, 0.0, 1.4]: path.append(Vector3(x, 1.61, 10.0 + i * 0.25))
	for z in Air.CROSSINGS:
		for i in 329:
			for dz in [-0.85, 0.0, 0.85]: path.append(Vector3(i * 0.25 - 41.0, 0.82, z + dz))
	for i in 40: path.append(Vector3(6.64, 1.61, i * 0.25))
	for q in 3: _scan(path, q)
	_check(_lights() == edited, "steady lighting through camera motion")
	_check(global_before == [env.tonemap_exposure, env.fog_density, env.volumetric_fog_density, env.glow_intensity], "no environment changes")
	_check(v.materials.path == path_mat and path_mat is ShaderMaterial, "preserve wet lane shader")
	_camera(Vector3.ZERO)
	for f in air._fixtures:
		_camera(f.body.position)
		var mm: MultiMesh = f.body.multimesh
		_check(f.body.visible and mm.visible_instance_count == 52, "active cone")
		var bounded: bool = f.buffer.size() == 16 * mm.instance_count
		for i in mm.instance_count:
			var k := 16 * i
			var diameter: float = f.buffer[k]
			bounded = bounded and f.body.custom_aabb.has_point(_point(f, i)) and diameter > 0.0 and diameter < 0.019
			bounded = bounded and diameter == f.buffer[k+5] and diameter == f.buffer[k+10]
			bounded = bounded and f.buffer[k+15] >= 0.0 and f.buffer[k+15] <= 0.231
		_check(bounded, "grain size, opacity and bounds")
		var p := _point(f, 0)
		_camera(f.body.position + p)
		_check(f.buffer[15] < 0.001, "near camera grain hidden")
		var start := _point(f, 1)
		air._process(0.5)
		var delta := start.distance_to(_point(f, 1))
		_check(delta > 0.0 and delta < 0.09, "slow local drift")
		f.head.hide()
		air._process(0.1)
		_check(not f.body.visible, "hidden lamp drops dust")
		f.head.show()
	g.calm = true
	_camera(Vector3(0, 1.6, 52))
	var alpha := 0.0
	for i in 52: alpha = maxf(alpha, air._fixtures[0].buffer[16*i + 15])
	_check(alpha <= 0.112 and alpha > 0.01, "calm opacity")
	v.toggle(false)
	air._process(0.1)
	_check(air._night and not v.lamp.visible and air._fixtures[0].head.visible, "yard circuit independent")
	v.toggle(true)
	v.hide()
	air._process(0.1)
	_check(not air.visible and _lights() == baseline, "tape hide restores lights")
	v.show()
	g.chapter_id = 4
	air._process(0.1)
	_check(_lights() == edited, "tape hall return")
	g.chapter_id = 5
	air._process(0.1)
	_check(not air.visible and _lights() == baseline, "bedroom")
	g.chapter_id = 6
	v.tick(0.01)
	air._process(0.1)
	_check(v.day and not air.visible and not air._cuts[0].is_visible_in_tree(), "dawn")
	g.chapter_id = 1
	air._process(0.1)
	_check(not air.visible, "day flag")
	v.day = false
	for light in baseline: light.visible = baseline[light][4]
	air._process(0.1)
	_check(_lights() == edited, "reentry")
	air.free()
	_check(_lights() == baseline, "unload restores lights")
	_attach()
	var override_light: SpotLight3D = air._fixtures[0].head
	override_light.light_energy = 1.25
	air.free()
	_check(override_light.light_energy == 1.25, "preserve third-party override")
	override_light.light_energy = baseline[override_light][0]
	g.chapter_id = 6
	_attach()
	_check(not air.visible and _lights() == baseline, "attach during dawn")
	g.chapter_id = 1
	await process_frame
	await process_frame
	_check(air.visible and _lights() == edited, "automatic process resumes")
	air.free()
	# Allow the scene's deferred audio warm-up to finish before releasing it.
	for i in 90: await process_frame
	g.free()
	await process_frame
	print("END LaneAir checks=%d failures=%d" % [checks, errors])
	quit(1 if errors else 0)
