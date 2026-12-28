extends SceneTree

var sound = preload("res://sound.gd").new()
var stride = preload("res://stride.gd").new()
var dread = preload("res://dread_mix.gd").new()
var cam := Camera3D.new()
var light := {"warm": OmniLight3D.new()}
var hud := {"sub_left": 0.0, "phone": false}
var secret
var chapter_id := 1
var changing := false
var active := true
var mode := "play"
var calm := false
var calling := false
var quality := 0
var original := Color("ffcb88")
var failures := 0
var total := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL ", title, " quality=", quality)

func quiet() -> bool:
	return not dread._heart.playing and not dread._air.playing

func advance(frames: int, busy := false) -> void:
	for frame in frames:
		dread.tick(1.0 / 60.0, busy)

func run() -> void:
	var bus_count := AudioServer.bus_count
	root.add_child(cam)
	cam.position = Vector3(0, 1.6, 4)
	cam.current = true
	root.add_child(light.warm)
	light.warm.light_color = original
	light.warm.light_energy = 0.64
	var baseline_energy: float = light.warm.light_energy
	root.add_child(sound)
	sound.level("music", 0.0)
	sound._boot()
	if not sound.loaded:
		printerr("FAIL mix boot")
		quit(1)
		return
	root.add_child(dread)
	dread.setup(self)
	var fx: String = sound.buses.fx
	var music := AudioServer.get_bus_index(sound.buses.music)
	var peak := 0
	var bytes: PackedByteArray = dread._heart.stream.data
	for i in bytes.size() / 2:
		peak = maxi(peak, absi(bytes.decode_s16(i * 2)))
	check(peak > 0 and peak < 23000 and bytes.decode_s16(0) == 0 and bytes.decode_s16(bytes.size()-2) == 0, "pulse peak and edges")
	print("Pulse peak at max gain %.2f dBFS" % (linear_to_db(peak / 32768.0) - 16.0))
	for q in 3:
		quality = q
		root.msaa_3d = Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED
		root.positional_shadow_atlas_size = 2048 if q == 0 else 4096
		var sampling := [root.msaa_3d, root.positional_shadow_atlas_size]
		stride.reset()
		secret = null
		chapter_id = 1
		advance(90)
		check(quiet() and dread._pressure == 0.0, "rest")
		var ticket: int = sound.ticket
		var seed_before: int = sound.rng.state
		for n in 390:
			var speed: float = stride.speed(Vector2.UP, true, false, true, false)
			stride.commit(speed / 60.0, 1.0 / 60.0)
			advance(1)
		check(dread._air.playing and dread._heart.playing and stride.stamina < 10.0, "low stamina")
		check(dread._heart.bus == fx and dread._air.bus == fx and AudioServer.is_bus_mute(music), "music off, fx route")
		check(dread._heart.volume_db <= -16.0 and dread._air.volume_db <= -12.0, "gain cap")
		check(sound.ticket == ticket and sound.rng.state == seed_before, "no stolen slots or rng")
		check(light.warm.light_color != original and light.warm.light_energy == baseline_energy, "tint without energy edit")
		check(sampling == [root.msaa_3d, root.positional_shadow_atlas_size], "sampling unchanged")
		var pressure: float = dread._pressure
		mode = "pause"
		paused = true
		advance(30)
		check(dread._pressure == pressure and dread._air.stream_paused, "pause")
		paused = false
		mode = "play"
		calm = true
		advance(1)
		check(light.warm.light_color == original and dread._heart.volume_db <= -21.0, "calm")
		calm = false
		calling = true
		advance(1)
		check(quiet(), "phone")
		calling = false
		advance(60)
		var voice: int = sound.play_at("vo_v17_023", Vector3.ZERO, {"local":true})
		advance(1)
		check(voice >= 0 and quiet() and sound.slots[voice].player.playing, "voice preemption")
		sound.stop_all()
		hud.sub_left = 1.0
		advance(60)
		check(quiet(), "subtitle only")
		hud.sub_left = 0.0
		advance(60)
		sound.level("fx", 0.0)
		advance(1)
		check(quiet(), "fx off")
		sound.level("fx", 1.0)
		advance(60)
		advance(1, true)
		advance(135)
		check(quiet() and light.warm.light_color == original, "shock hold")
		advance(70)
		check(dread._heart.playing and dread._air.playing, "shock recovery")
		sound.last = sound.elapsed
		advance(1)
		check(quiet() and sound.last == sound.elapsed, "respect mixer scare ledger")
		sound.last = -100.0
		advance(220)
		secret = {"mode":"listen", "alert":false}
		var blade: int = sound.play_at("blade_rest", Vector3(-3, 1, 2))
		advance(1)
		check(quiet() and blade >= 0 and sound.slots[blade].player.playing, "knife stop")
		sound.stop_all()
		secret.mode = "inspect"
		stride.reset()
		advance(120)
		var step: int = sound.play_at("slipper", cam.position + Vector3.BACK)
		advance(10)
		var rear: float = dread._heart.volume_db
		cam.rotation.y = PI
		advance(10)
		check(step >= 0 and rear < dread._heart.volume_db and sound.slots[step].player.playing, "rear step stays directional")
		cam.rotation.y = 0.0
		sound.stop_all()
		secret.mode = "search"
		secret.alert = true
		advance(80)
		secret.mode = "return"
		secret.alert = false
		advance(100)
		check(quiet(), "false safety")
		advance(155)
		check(dread._heart.playing and not dread._air.playing, "aftershock")
		secret.mode = "caught"
		advance(1)
		check(quiet() and dread._release == 0.0 and light.warm.light_color == original, "caught reset")
		secret.mode = "chase"
		advance(90)
		check(dread._heart.playing, "chase")
		chapter_id = 2
		advance(1)
		check(quiet() and dread._pressure == 0.0 and light.warm.light_color == original, "chapter reset")
		print("Quality ", quality, " sampling=", sampling, " music muted=", AudioServer.is_bus_mute(music))
	chapter_id = 1
	secret = null
	stride.stamina = 5.0
	advance(90)
	hud.phone = true
	await process_frame
	await process_frame
	check(quiet(), "phone overlay even if main skips tick")
	hud.phone = false
	advance(90)
	check(dread._heart.playing and dread._air.playing, "resume from overlay")
	changing = true
	await process_frame
	await process_frame
	check(quiet() and light.warm.light_color == original, "chapter transition even if main skips tick")
	changing = false
	advance(90)
	var actor_air: int = sound.play_at("breath", Vector3(0, 1.5, 3))
	advance(1)
	check(quiet() and actor_air >= 0 and sound.slots[actor_air].player.playing, "protect actor breath")
	sound.stop_all()
	advance(90)
	check(dread._heart.playing and dread._air.playing, "restart after actor breath")
	stride.reset()
	var limit := Time.get_ticks_msec() + 3500
	while Time.get_ticks_msec() < limit and not quiet():
		await process_frame
		dread.tick(root.get_process_delta_time(), false)
	check(quiet(), "dummy audio playback drains after recovery")
	advance(180)
	check(quiet() and light.warm.light_color == original, "recovery restores lamp and silence")
	dread.free()
	sound.free()
	cam.free()
	light.warm.free()
	check(AudioServer.bus_count == bus_count, "bus teardown")
	print("DREAD checks=", total, " failures=", failures)
	quit(1 if failures else 0)
