extends SceneTree
## Record Master in the throwaway test project only.
func _initialize():
	run.call_deferred()

func run():
	var scene:=Node3D.new()
	root.add_child(scene)
	var cam:=Camera3D.new()
	scene.add_child(cam)
	cam.current=true
	cam.position=Vector3(0,1.56,55)
	var v=preload("res://village_sound.gd").new()
	var mixer=preload("res://home_audio.gd").new()
	scene.add_child(mixer)
	if not mixer.setup(cam,"res://mix/generated/"):
		quit(1)
		return
	mixer.enter("c1")
	mixer.portal("gate",0.)
	mixer.play_at("wind",mixer.anchor("tree"),{"group":"amb","loop":true,"db":-10,"priority":60})
	v.bus=mixer.buses.amb
	v.build(scene)
	v._rng.seed=56211
	v._wait=4.91
	var meter:=AudioEffectCapture.new()
	meter.buffer_length=2.0
	AudioServer.add_bus_effect(0,meter)
	var sr:=int(AudioServer.get_mix_rate())
	var track:=PackedVector2Array()
	var path:=[]
	var next:=0
	var frames:=0
	var begin:=Time.get_ticks_msec()
	var limit:=sr*20
	while track.size()<limit and Time.get_ticks_msec()-begin<36000:
		await process_frame
		var t:=track.size()/float(sr)
		var dt:float=scene.get_process_delta_time()
		cam.position.z=55.-minf(51.,maxf(0.,t-.52)*2.93)
		if t>14.7:mixer.portal("gate",smoothstep(14.7,16.08,t))
		v.update(cam.position,dt,1.)
		if frames==0 or track.size()>=next:
			path.append([t,cam.position.z,v._amount,v._dog.playing])
			next+=sr/4
		frames+=1
		var count:=meter.get_frames_available()
		if count>0:track.append_array(meter.get_buffer(count))
	var info={"sr":sr,"samples":track.size(),"driver":AudioServer.get_driver_name(),"frames":frames,"lost":meter.get_discarded_frames(),"path":path}
	mixer.stop_all()
	v.clear()
	await create_timer(.18).timeout
	AudioServer.remove_bus_effect(0,0)
	meter=null
	var dst:=FileAccess.open("res://take.bin",FileAccess.WRITE)
	dst.store_buffer(track.to_byte_array())
	dst.close()
	dst=FileAccess.open("res://capture.json",FileAccess.WRITE)
	dst.store_string(JSON.stringify(info))
	dst.close()
	print("capture ",track.size()," @ ",sr," discarded ",info.lost)
	scene.queue_free()
	await process_frame
	await create_timer(.35).timeout
	quit(0 if track.size()>=limit and info.lost==0 else 1)
