extends Node3D
## Local moonlight at the ends of the lanes. Attach once below village after
## lane_air. The six activation spheres are disjoint. One lamp and one batch
## can serve all of them without a visible handoff.
const LaneAir := preload("res://lane_air.gd")
const COUNTS := [6, 11, 16]
const FADE_FROM := 4.4
const REACH := 6.65
const GARDEN_FROM := 2.36
const GARDEN_REACH := 3.9
const BLUE := Color("9fc4d3")
const SITES := [
	# Local metres, along-lane lean, energy. Keep clear of the sheet and eaves.
	[Vector3(-39.52, 1.56, 28.58), -1.0, 0.61], # West30_Fuel
	[Vector3( 39.56, 1.51, 32.60),  1.0, 0.56], # East30_Wash
	[Vector3(-39.56, 1.54, 46.46), -1.0, 0.54], # West48_Quilt
	[Vector3( 39.52, 1.54, 46.36), -1.0, 0.58], # East48_Tin
	[Vector3(-14.16, 1.45, 19.65), -1.0, 0.42], # WestGarden
	[Vector3( 14.92, 1.48, 52.52),  1.0, 0.44], # EastGarden
]

var _v
var _g
var _beam: SpotLight3D
var _cloud: MultiMeshInstance3D
var _batch: MultiMesh
var _data := PackedFloat32Array()
var _seeds := PackedVector4Array()
var _site := -1
var _clock := 0.0

func build(village) -> void:
	if _v != null: return
	_v = village
	_g = village.g
	process_mode = Node.PROCESS_MODE_PAUSABLE
	hide()
	_beam = SpotLight3D.new()
	_beam.name = "CourtMoon"
	_beam.light_color = BLUE
	_beam.spot_angle = 13.5
	_beam.spot_angle_attenuation = 1.25
	_beam.spot_range = 6.4
	_beam.spot_attenuation = 1.0
	_beam.light_specular = 0.08
	_beam.light_volumetric_fog_energy = 0.32
	_beam.shadow_enabled = false
	add_child(_beam)

	_batch = MultiMesh.new()
	_batch.transform_format = MultiMesh.TRANSFORM_3D
	_batch.use_colors = true
	for sibling in village.get_children():
		if sibling is LaneAir and sibling._grain:
			_batch.mesh = sibling._grain
			break
	if not _batch.mesh:
		# Alternate build order. Borrow only the sprite factory, never a second street rig.
		var style := LaneAir.new()
		_batch.mesh = style._dust_mesh()
		style.free()
	_batch.instance_count = COUNTS.back()
	_data.resize(_batch.instance_count * 16)
	_cloud = MultiMeshInstance3D.new()
	_cloud.name = "CourtMotes"
	_cloud.multimesh = _batch
	_cloud.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.custom_aabb = AABB(Vector3(-0.62, -0.73, -0.61), Vector3(1.24, 1.46, 1.22))
	add_child(_cloud)
	_process(0.0)

func _enter_site(index: int) -> void:
	_site = index
	position = SITES[index][0]
	var axis := Vector3(signf(position.x) * 0.45, -1.0, SITES[index][1] * 0.54)
	_beam.position = -axis * 2.42
	_beam.basis = Basis.looking_at(axis)
	# Stratify along the shaft so the first six particles still cover it at low quality.
	_seeds.clear()
	for i in _batch.instance_count:
		var a := (i + index * 3) * 2.399963
		var height := (fposmod(i * 0.618034 + index * 0.23 + 0.07, 1.0) - 0.5) * 1.24
		var p := axis * height + Vector3(0.17 * cos(a), 0.0, 0.16 * sin(a))
		_seeds.append(Vector4(p.x, p.y, p.z, a))

func _draw_motes(eye: Vector3, gain: float, q: int) -> void:
	var n: int = COUNTS[q]
	if _batch.visible_instance_count != n: _batch.visible_instance_count = n
	var tint := BLUE.srgb_to_linear()
	for i in n:
		var seed := _seeds[i]
		var t := seed.w + _clock * (0.27 + (i % 5) * 0.043)
		var p := Vector3(seed.x + 0.093 * sin(t), seed.y + 0.069 * cos(t * 0.79),
			seed.z + 0.083 * sin(t * 0.68 + seed.w))
		var d := p.distance_to(eye)
		var size := (0.0065 + 0.0011 * (i % 5)) * clampf(d * 0.46, 0.55, 1.62)
		var opacity := gain * smoothstep(0.72, 1.48, d) * (0.76 + 0.24 * cos(t * 0.85))
		# Row-major 3x4 + linear RGBA, one upload for the entire visible group.
		var k := i * 16
		_data[k] = size
		_data[k + 5] = size
		_data[k + 10] = size
		_data[k + 3] = p.x
		_data[k + 7] = p.y
		_data[k + 11] = p.z
		_data[k + 12] = tint.r
		_data[k + 13] = tint.g
		_data[k + 14] = tint.b
		_data[k + 15] = opacity
	_batch.buffer = _data

func _process(dt: float) -> void:
	if not is_instance_valid(_v): return
	if _v.day or _g.chapter_id not in [1, 2, 3, 4] or not _v.is_visible_in_tree() or not _g.cam.is_inside_tree():
		if visible: hide()
		return
	var eye: Vector3 = _v.to_local(_g.cam.global_position)
	for i in SITES.size():
		# The east garden is just 4.02 m off the cross-lane centreline.
		# Keep its pool local to the tools instead of relighting the crossing.
		var garden := i >= 4
		var reach := GARDEN_REACH if garden else REACH
		var d2 := eye.distance_squared_to(SITES[i][0])
		if d2 >= reach * reach: continue
		if i != _site: _enter_site(i)
		var fade := 1.0 - smoothstep(GARDEN_FROM if garden else FADE_FROM, reach, sqrt(d2))
		var power: float = SITES[i][2] * fade
		if not is_equal_approx(_beam.light_energy, power): _beam.light_energy = power
		_clock += dt * (0.42 if _g.calm else 1.0)
		_draw_motes(eye - position, fade * (0.105 if _g.calm else 0.21), clampi(_g.quality, 0, 2))
		if not visible: show()
		return
	if visible: hide()
