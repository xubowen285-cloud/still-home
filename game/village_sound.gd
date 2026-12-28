extends RefCounted
## One instance per active village. Call build() after attaching the map to
## the tree, then update() in gameplay. Listener is in world metres.
## bus may be set to sound.buses.amb once the chapter mixer has booted.

const BASE := "res://mix/generated/"
const BEDS := [
	# fixed position, asset, near level, scale in metres, pitch, starting phase
	[Vector3(-8,4.4,59),"wind_01",-12.5,18.0,.967,.26],
	[Vector3(12,4.7,28),"wind_01",-15.5,18.0,1.027,.76],
	[Vector3(-3,4.1,34),"leaves_01",-10.5,6.8,.993,.19],
	[Vector3(-23,3.7,21),"leaves_01",-13.0,10.0,.917,.71],
	[Vector3(26,4.0,40),"leaves_01",-12.0,11.0,1.058,.53],
	[Vector3(3.45,.16,49),"insect_01",-21.0,5.6,.932,.44],
	[Vector3(-4.25,.21,29),"insect_01",-23.0,5.0,1.046,.85],
	[Vector3(8.6,2.7,6.6),"leaves_01",-17.0,6.0,.951,.92]
]
const YARDS := [
	Vector3(12,.61,57.5), Vector3(-11.4,.58,46.3),
	Vector3(12.7,.63,27.5), Vector3(-13.5,.58,19.8)
]
var bus: StringName = &"Master"
var folder := BASE
var _group: Node3D
var _beds: Array[AudioStreamPlayer3D] = []
var _barks: Array[AudioStreamWAV] = []
var _dog: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()
var _age := 0.0
var _wait := 0.0
var _last := -1
var _house := -1
var _amount := 0.0
var _dog_gain := 0.0
var _clock := 0.0
var _rises: Array[float] = []
var _sent_bus: StringName = &""

func _clip(id: String, looped: bool) -> AudioStreamWAV:
	var path := folder.path_join(id + ".wav")
	var stream: AudioStreamWAV
	if ResourceLoader.exists(path):
		var imported := load(path) as AudioStreamWAV
		if imported:
			stream = imported.duplicate() as AudioStreamWAV
	if not stream and FileAccess.file_exists(path):
		stream = AudioStreamWAV.load_from_file(path)
	if not stream or stream.get_length() <= 0.0:
		push_error("VillageSound missing WAV " + path)
		return null
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
	if looped:
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream

func _source(label: String, at: Vector3) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.name = label
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	a.attenuation_filter_db = 0.0
	a.position = at
	a.volume_db = -100
	_group.add_child(a)
	return a

func clear() -> void:
	if is_instance_valid(_group):
		for child in _group.get_children():
			child.stop()
		_group.queue_free()
	_group = null
	_beds.clear()
	_barks.clear()
	_rises.clear()
	_dog = null
	_sent_bus = &""

func build(root: Node3D) -> void:
	if is_instance_valid(_group) and _group.get_parent() == root:
		return
	clear()
	if not is_instance_valid(root):
		return
	_rng.randomize()
	_age = 0.0
	_wait = _rng.randf_range(4.6,8.4)
	_amount = 0.0
	_clock = 0.0
	_dog_gain = 0.0
	_last = -1
	_house = -1
	_group = Node3D.new()
	_group.name = "VillageBeds023"
	_group.process_mode = Node.PROCESS_MODE_PAUSABLE
	root.add_child(_group)
	var cache := {}
	for i in BEDS.size():
		var spec: Array = BEDS[i]
		if not cache.has(spec[1]):
			cache[spec[1]] = _clip(spec[1],true)
		var p := _source("Field_%02d" % i, spec[0])
		p.stream = cache[spec[1]]
		p.pitch_scale = spec[4]
		_beds.append(p)
		_rises.append(0.0)
	for i in range(1,6):
		var bark := _clip("dog_%02d" % i,false)
		if bark:
			_barks.append(bark)
	_dog = _source("AcrossLane", YARDS[0])
	_dog.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_dog.attenuation_filter_db = -16
	_dog.attenuation_filter_cutoff_hz = 2800
	_dog.unit_size = 9.0
	_dog.max_db = 0
	_bus()

func _bus() -> void:
	var out := bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	if _sent_bus == out:
		return
	_sent_bus = out
	for p in _beds:
		p.bus = out
	_dog.bus = out

static func edge(local: Vector3) -> float:
	# Fade before the host's door/yard beds. Leave a low layer in the east alley.
	var road := smoothstep(8.12,18.8,local.z)
	var fields := smoothstep(5.5,16.0,absf(local.x))
	var alley := smoothstep(5.08,6.4,local.x) * .41
	return maxf(road,maxf(fields,alley))

func _call(local: Vector3) -> void:
	if _barks.is_empty() or _dog.playing:
		return
	var far: Array[int] = []
	for i in YARDS.size():
		var d := local.distance_to(YARDS[i])
		if i != _house and d >= 11 and d < 43:
			far.append(i)
	if far.is_empty():
		return
	_house = far[_rng.randi_range(0,far.size()-1)]
	_last = (_last + _rng.randi_range(1,maxi(1,_barks.size()-1))) % _barks.size() if _last >= 0 else _rng.randi_range(0,_barks.size()-1)
	_dog.position = YARDS[_house]
	_dog.stream = _barks[_last]
	_dog.pitch_scale = _rng.randf_range(.955,1.014)
	_dog.volume_db = linear_to_db(maxf(.00001,_dog_gain)) - 8.0
	_dog.play()

func update(listener: Vector3, delta: float, volume: float, allow_bark: bool = true) -> void:
	if not is_instance_valid(_group) or not _group.is_inside_tree() or _group.get_tree().paused:
		return
	if not listener.is_finite() or not is_finite(delta) or not is_finite(volume):
		return
	_bus()
	var dt := clampf(delta,0.0,.15)
	var here := _group.to_local(listener)
	_age += dt
	_clock += dt
	var level := clampf(volume,0.,1.)
	var mix := edge(here)
	_amount = lerpf(_amount,mix,1.-exp(-dt*4.6))
	if _amount < .0003 and mix <= 0.:
		_amount = 0.
	var gain := _amount*level
	for i in _beds.size():
		var p := _beds[i]
		if not p.stream:
			continue
		var s: Array = BEDS[i]
		var d := here.distance_to(p.position)
		var scale_m: float = s[3]
		var dist := d / scale_m
		var roll := (1.-smoothstep(2.0,3.45,dist)) / (1.+dist*dist)
		var target := gain*roll
		if target > .001 and not p.playing:
			var length := p.stream.get_length()
			p.volume_db = -100
			p.play(fposmod(length*float(s[5])+_clock*p.pitch_scale,length))
			_rises[i] = 0.
		if p.playing:
			_rises[i] = minf(1.,_rises[i]+dt*2.6)
			var flutter := 1.42*sin(.219*_age+2.47*i)+.64*sin(.527*_age+.64*i)
			p.volume_db = float(s[2])+flutter+linear_to_db(maxf(.00001,target*_rises[i]))
			if target < .0002 and p.volume_db < -73:
				p.stop()
	var can_call := smoothstep(13.,21.,here.z)
	_dog_gain = gain*can_call
	if _dog.playing:
		_dog.volume_db = linear_to_db(maxf(.00001,_dog_gain))-8.0
	if not allow_bark:
		_wait = maxf(2.,_wait)
	elif _dog_gain > .20:
		_wait -= dt
		if _wait <= 0.:
			_call(here)
			_wait = _rng.randf_range(26.,67.)
