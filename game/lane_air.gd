extends Node3D
## Attach once to the built village. All authored coordinates are in village metres.
## No camera overlays, physics, global fog, exposure or story state changes.

const COUNTS := [16, 32, 52]
const CROSSINGS := [30.5, 48.5]
const WARM := Color("ffd29b")
const COLD := Color("9fc4d3")
const CUT_REACH := 11.0

var _v
var _g
var _night := false
var _clock := 0.0
var _fixtures: Array[Dictionary] = []
var _edits: Array[Dictionary] = []
var _wisps: Array[Dictionary] = []
var _cuts: Array[SpotLight3D] = []
var _grain: QuadMesh

func build(village) -> void:
	if _v == village: return
	assert(_v == null and get_parent() == village, "Add a fresh LaneAir child to the village first")
	_v = village
	_g = village.g
	process_mode = Node.PROCESS_MODE_PAUSABLE
	hide()
	_grain = _dust_mesh()
	# Identify a streetlamp by its downward head and the small paired halo.
	# Shop signs, torch, station, porch and the breaker have no such pair.
	var nodes: Array = village.get_children()
	for head in nodes:
		if not head is SpotLight3D or head.position.y < 3.8 or head.basis.z.y < 0.85: continue
		for halo in nodes:
			if not halo is OmniLight3D: continue
			if halo.position.distance_to(head.position - Vector3.UP * 0.17) > 0.08: continue
			_fixture(head, halo)
			break
	# Off-centre eddies beside the two open drains and the bus stop.
	_mist(Vector3(-1.76, 0.13, 20.62), Vector3(1.85, 0.51, 6.3), 0.035)
	_mist(Vector3(1.81, 0.11, 39.84), Vector3(1.92, 0.44, 5.6), 0.029)
	_mist(Vector3(-1.37, 0.13, 54.3), Vector3(1.94, 0.51, 4.8), 0.024)
	_mist(Vector3(6.82, 0.12, 3.1), Vector3(1.32, 0.53, 4.1), 0.039)
	for z in CROSSINGS:
		for side in [-1.0, 1.0]:
			_moon_cut(side, z)
			# Broken banks leave dry gaps and a clear line down the centre.
			for run in [7.6, 18.8, 33.2]:
				var depth := smoothstep(3.0, 37.0, run)
				var edge: float = side * (0.71 if run == 18.8 else -0.68)
				_mist(Vector3(run * side, 0.1 + 0.09 * depth, z + edge),
					Vector3(6.3 + 3.1 * depth, 0.44 + 0.41 * depth, 1.45), 0.023 + 0.026 * depth)
	_process(0.0)

func _fixture(head: SpotLight3D, halo: OmniLight3D) -> void:
	var p := head.position
	var alley := smoothstep(2.0, 7.0, absf(p.x))
	var station := smoothstep(44.0, 52.0, p.z)
	var tint := WARM.lerp(Color("ffdeb1"), station).lerp(COLD, alley * 0.74)
	var body := MultiMeshInstance3D.new()
	body.name = "Lamplight%d" % _fixtures.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _grain
	mm.instance_count = COUNTS.back()
	body.multimesh = mm
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	body.position = p - head.basis.z * 2.04
	body.custom_aabb = AABB(Vector3(-1.9, -1.66, -1.9), Vector3(3.8, 3.32, 3.8))
	body.hide()
	add_child(body)
	var rng := RandomNumberGenerator.new()
	rng.seed = 24101 + _fixtures.size()
	var seeds := PackedVector4Array()
	for i in mm.instance_count:
		var y := rng.randf_range(-1.36, 1.31)
		var r := sqrt(rng.randf()) * (1.05 - 0.34 * y)
		var angle := rng.randf() * TAU
		seeds.append(Vector4(cos(angle) * r, y, sin(angle) * r, rng.randf() * TAU))
	var buffer := PackedFloat32Array()
	buffer.resize(mm.instance_count * 16)
	_fixtures.append({"head":head, "halo":halo, "tint":tint, "body":body, "buffer":buffer,
		"seeds":seeds, "power":4.15 - 0.36 * station - 0.48 * alley})

func _limit(light: Light3D, key: StringName, value) -> void:
	var previous = light.get(key)
	light.set(key, value)
	_edits.append({"node":light, "key":key, "before":previous, "after":light.get(key)})

func _restore() -> void:
	for change in _edits:
		if is_instance_valid(change.node) and change.node.get(change.key) == change.after:
			change.node.set(change.key, change.before)
	_edits.clear()

func _exit_tree() -> void:
	_restore()
	_night = false

func _set_night(on: bool) -> void:
	_night = on
	visible = on
	if not on:
		_restore()
		return
	for f in _fixtures:
		var head: SpotLight3D = f.head
		var halo: OmniLight3D = f.halo
		if not is_instance_valid(head) or not is_instance_valid(halo): continue
		# Keep the diffuse footprint. Suppress the hot specular on lane.gdshader's
		# smoothest puddles and reduce scattering directly below the bulb.
		_limit(head, &"light_color", f.tint)
		_limit(head, &"light_energy", minf(head.light_energy, f.power))
		_limit(head, &"light_specular", minf(head.light_specular, 0.32))
		_limit(head, &"light_volumetric_fog_energy", minf(head.light_volumetric_fog_energy, 1.24))
		_limit(halo, &"light_color", f.tint.lerp(Color("ffb16c"), 0.27))
		_limit(halo, &"light_energy", minf(halo.light_energy, 0.42))
		_limit(halo, &"light_specular", minf(halo.light_specular, 0.18))

func _moon_cut(side: float, z: float) -> void:
	# Narrow oblique moonlight across each lane entrance. Only the first
	# stretch catches it. Further in, the existing blue ambient takes over.
	var l := SpotLight3D.new()
	l.name = "MoonGap%d" % _cuts.size()
	l.position = Vector3(side * 7.15, 4.15, z - 0.14)
	l.basis = Basis.looking_at(Vector3(side * 3.85, -4.15, 0.22))
	l.spot_range = 8.3
	l.spot_angle = 15.0
	l.spot_angle_attenuation = 1.45
	l.spot_attenuation = 1.0
	l.light_color = COLD
	l.light_energy = 0.72
	l.light_specular = 0.09
	l.light_volumetric_fog_energy = 0.29
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 7.0
	l.distance_fade_length = CUT_REACH - l.distance_fade_begin
	add_child(l)
	_cuts.append(l)

func _mist(p: Vector3, extent: Vector3, density: float) -> void:
	var volume := FogVolume.new()
	volume.name = "Damp%d" % _wisps.size()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	volume.size = extent
	volume.position = p
	var fog := FogMaterial.new()
	fog.density = 0.0
	fog.albedo = Color("94b5c0")
	fog.edge_fade = 1.57
	volume.material = fog
	volume.hide()
	add_child(volume)
	_wisps.append({"node":volume, "origin":p, "density":density,
		"axis":Vector3.RIGHT if extent.x > extent.z else Vector3.BACK})

func _dust_mesh() -> QuadMesh:
	# Shared feathered sprite. Regular depth test and alpha blend, no additive white cores.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.68, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.72), Color(1,1,1,0.14), Color(1,1,1,0)])
	var profile := GradientTexture2D.new()
	profile.width = 32
	profile.height = 32
	profile.gradient = gradient
	profile.fill = GradientTexture2D.FILL_RADIAL
	profile.fill_from = Vector2(0.5, 0.5)
	profile.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = profile
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = mat
	return mesh

func _drift(f: Dictionary, eye: Vector3, q: int, calm: bool) -> void:
	var cloud: MultiMeshInstance3D = f.body
	var head: SpotLight3D = f.head
	var d := cloud.position.distance_to(eye)
	var weight := 1.0 - smoothstep(5.5, 9.0, d)
	if not is_instance_valid(head) or not head.visible or head.light_energy <= 0.0 or weight <= 0.0:
		cloud.hide()
		return
	var mm := cloud.multimesh
	var count: int = COUNTS[q]
	if mm.visible_instance_count != count: mm.visible_instance_count = count
	var local := eye - cloud.position
	var tint: Color = f.tint.srgb_to_linear()
	var gain := weight * (0.11 if calm else 0.23) * minf(1.0, head.light_energy / f.power)
	# One upload per nearby fixture. 3x4 row-major transform, then linear RGBA.
	var data: PackedFloat32Array = f.buffer
	for i in count:
		var s: Vector4 = f.seeds[i]
		var t := _clock * (0.31 + 0.037 * (i % 7)) + s.w
		var p := Vector3(s.x + 0.16 * sin(t), s.y + 0.075 * cos(0.73 * t + s.w), s.z + 0.13 * cos(0.84 * t))
		var dist := p.distance_to(local)
		var diameter := lerpf(0.004, 0.011, s.w / TAU) * clampf(dist * 0.47, 0.6, 1.65)
		tint.a = gain * smoothstep(0.67, 1.6, dist) * (0.54 + 0.46 * sin(s.w + 0.5 * t))
		var k := 16 * i
		data[k] = diameter
		data[k + 5] = diameter
		data[k + 10] = diameter
		data[k + 3] = p.x
		data[k + 7] = p.y
		data[k + 11] = p.z
		data[k + 12] = tint.r
		data[k + 13] = tint.g
		data[k + 14] = tint.b
		data[k + 15] = tint.a
	mm.buffer = data
	cloud.show()

func _process(dt: float) -> void:
	if not is_instance_valid(_v): return
	var on: bool = _v.is_visible_in_tree() and not _v.day and _g.chapter_id in [1,2,3,4] and _g.cam.is_inside_tree()
	if on != _night: _set_night(on)
	if not on: return
	var q := clampi(_g.quality, 0, 2)
	var eye: Vector3 = _v.to_local(_g.cam.global_position)
	_clock += dt * (0.45 if _g.calm else 1.0)
	for l in _cuts:
		l.visible = eye.distance_squared_to(l.position) < CUT_REACH * CUT_REACH
	for f in _fixtures:
		_drift(f, eye, q, _g.calm)
	var far_clip: float = [9.5, 13.0, 16.0][q]
	for w in _wisps:
		var fog: FogVolume = w.node
		var p: Vector3 = w.origin
		var distance := eye.distance_to(p)
		if distance >= far_clip:
			fog.hide()
			continue
		var fall := 1.0 - smoothstep(far_clip - 4.0, far_clip, distance)
		var phase := 0.17 * _clock + p.x + 0.31 * p.z
		fog.position = p + w.axis * (0.27 * sin(phase))
		fog.material.density = w.density * fall * (0.92 + 0.08 * sin(phase * 0.79))
		fog.show()
