extends Node
## Chapter one only. Body sounds share the existing FX fader but never occupy
## a spatial slot, move a story source or advance the director's RNG/ledger.
var g
var _heart := AudioStreamPlayer.new()
var _air := AudioStreamPlayer.new()
var _mode := ""
var _pressure := 0.0
var _next_beat := 0.0
var _next_air := 0.0
var _release := 0.0
var _space := 0.0
var _cooldown := 0.0
var _tint := 0.0
var _lamp: Light3D
var _original: Color
var _applied: Color

func setup(host) -> void:
	g = host
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if not _heart.get_parent():
		add_child(_heart)
		add_child(_air)
		_heart.stream = _pulse()

# Two damped, falling thuds in one 0.36 s mono sample. No looping track.
func _pulse() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 16000
	var pcm := PackedByteArray()
	pcm.resize(5760 * 2)
	for i in 5760:
		var second := i >= 2880
		var t := float(i % 2880) / wav.mix_rate
		var phase := TAU * ((86.0 if second else 68.0) - 92.0 * t) * t
		var env := smoothstep(0.0, 0.009, t) * exp(-27.0 * t) * (1.0 - smoothstep(0.14, 0.18, t))
		var hit := (sin(phase) + 0.19 * sin(2.0 * phase)) * env
		pcm.encode_s16(i * 2, roundi(hit * (12500 if second else 22500)))
	wav.data = pcm
	return wav

func _silence() -> void:
	if _heart.playing: _heart.stop()
	if _air.playing: _air.stop()
	_next_beat = 0.18
	_next_air = 0.55

func _restore() -> void:
	if is_instance_valid(_lamp) and _lamp.light_color.is_equal_approx(_applied):
		_lamp.light_color = _original
	_lamp = null
	_tint = 0.0

func _exit_tree() -> void:
	_restore()

func _process(_dt: float) -> void:
	# The host can return before tick on a phone overlay or chapter change.
	# Only clean up here. The host remains the sole clock for all cues.
	if _mode == "" or not is_instance_valid(g): return
	if g.chapter_id != 1 or g.changing or not g.active or (g.secret and g.secret.mode == "caught"):
		_reset()
	elif g.hud.phone or g.calling or g.hud.sub_left > 0.0 or g.sound.duck > 0.01 or g.sound.paused:
		_silence()

func _reset() -> void:
	_silence()
	_restore()
	_mode = ""
	_pressure = 0.0
	_release = 0.0
	_space = 0.0
	_cooldown = 0.0

# old_house owns energy, exposure and lamp outages. Only ease out a little
# warmth at the board, relinquishing the color if another cue takes it.
func _shade(dt: float, target: float) -> void:
	if g.calm or not is_instance_valid(g.light.warm):
		_restore()
		return
	if _lamp and not _lamp.light_color.is_equal_approx(_applied):
		_restore()
		return
	_tint = move_toward(_tint, target, dt * 0.38)
	if _tint <= 0.0:
		_restore()
		return
	if not _lamp:
		_lamp = g.light.warm
		_original = _lamp.light_color
	_applied = _original.lerp(Color("c5cecf"), 0.19 * _tint)
	_lamp.light_color = _applied

func tick(dt: float, shock_busy: bool) -> void:
	if dt <= 0.0 or not g: return
	var mix = g.sound
	if g.chapter_id != 1 or g.changing or not g.active or not mix.loaded:
		_reset()
		return
	if mix.paused or g.mode != "play":
		return
	var state: String = g.secret.mode if g.secret else "home"
	if state == "caught":
		_reset()
		return
	if state != _mode:
		if state == "return" and _mode in ["search", "lost", "chase", "inspect"]:
			_release = 8.0
		elif state not in ["home", "return"]:
			_release = 0.0
		_mode = state
	_release = maxf(0.0, _release - dt)
	_space = maxf(0.0, _space - dt)
	_cooldown = maxf(0.0, _cooldown - dt)
	var speech: bool = g.calling or g.hud.phone or g.hud.sub_left > 0.0 or mix.quiet_now or mix.duck > 0.01
	var shock: bool = shock_busy or mix.elapsed - mix.last < mix.RECOVERY
	var rear := 0.0
	for slot in mix.slots:
		if slot.spec.is_empty() or not slot.player.playing: continue
		speech = speech or slot.spec.group == "voice"
		shock = shock or slot.spec.scare
		match slot.spec.id:
			"blade_rest", "sole_brake", "breath":
				_space = 0.32
			"slipper", "slipper_fast":
				# Use the apparent position after door/window routing, never the
				# actor's hidden position. Keep the spatial transient prominent.
				var v: Vector3 = slot.player.global_position - g.cam.global_position
				var behind: float = g.cam.global_basis.z.dot(v.normalized())
				rear = maxf(rear, smoothstep(-0.2, 0.8, behind) * (1.0 - smoothstep(1.5, 6.0, v.length())))
	if shock:
		_cooldown = 2.5
		_release = 0.0
	if shock or _cooldown > 0.0:
		_silence()
		_restore()
		_pressure = 0.0
		return

	var fatigue := 1.0 - smoothstep(5.0, 45.0, g.stride.stamina)
	var threat := 0.0
	if state == "chase": threat = 0.91
	elif g.secret and g.secret.alert: threat = 0.62
	elif state in ["inspect", "search"]: threat = 0.27
	# On retreat, let the first two seconds sound safe, then one soft tail.
	var tail := 0.48 * smoothstep(0.0, 3.8, _release) * (1.0 - smoothstep(4.8, 6.0, _release))
	var effort := fatigue * (1.0 if g.stride.sprint else 0.83)
	var target := maxf(effort, maxf(tail, threat + 0.18 * rear))
	_pressure = move_toward(_pressure, minf(1.0, target), dt * (1.3 if target > _pressure else 0.55))
	_shade(dt, 0.0 if speech else maxf(_pressure, 0.62 if state == "listen" else 0.0))
	if speech or state == "listen" or _space > 0.0 or _release > 6.0 or mix.levels.fx <= 0.0 or mix.levels.master <= 0.0:
		_silence()
		return
	if _heart.bus != mix.buses.fx:
		_heart.bus = mix.buses.fx
		_air.bus = mix.buses.fx
	if _air.stream == null and mix.bank.has("breath"):
		_air.stream = mix.load_clip("breath", 0)
	var trim := (5.0 if g.calm else 0.0) + 5.0 * rear
	_heart.volume_db = lerpf(-29.0, -16.0, _pressure) - trim
	_air.volume_db = lerpf(-22.0, -12.0, fatigue) - trim
	_next_beat -= dt
	_next_air -= dt
	if _pressure > 0.21 and _next_beat <= 0.0 and not _heart.playing:
		_heart.play()
		_next_beat = lerpf(0.97, 0.52, _pressure)
	if fatigue > 0.25 and _next_air <= 0.0 and _air.stream and not _air.playing:
		_air.pitch_scale = lerpf(0.94, 1.08, fatigue)
		_air.play()
		_next_air = _air.stream.get_length() / _air.pitch_scale + lerpf(1.6, 0.45, fatigue)
