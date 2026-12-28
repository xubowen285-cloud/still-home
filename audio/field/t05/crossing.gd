extends SceneTree
const Mix = preload('res://sound.gd')
var cam=Camera3D.new()
var a=Mix.new()
var cap=AudioEffectCapture.new()
var data={'path':[],'rooms':[],'lost':0,'samples':0,'peak':0.0,'silent_windows':0,'peak_step':0.0,'quietest':0.0}
var last=Vector2.ZERO
func _initialize():run.call_deferred()
func drain():
	while cap.get_frames_available()>=960:
		var e=0.0
		for v in cap.get_buffer(960):
			e+=v.length_squared()
			data.peak=maxf(data.peak,maxf(absf(v.x),absf(v.y)))
			data.peak_step=maxf(data.peak_step,(v-last).length())
			last=v
		var rms=linear_to_db(maxf(1e-12,sqrt(e/1920)))
		data.quietest=minf(data.quietest,rms)
		if rms< -90:data.silent_windows+=1
		data.samples+=960
func run():
	var points=[Vector3(0,1.61,9.55),Vector3(0,1.61,3.25),Vector3(0,1.79,-2.0),Vector3(0,1.61,3.25),Vector3(-3.0,1.69,3.25),Vector3(0,1.61,3.25),Vector3(0,1.61,9.55)]
	cam.position=points[0];root.add_child(cam);cam.current=true;root.add_child(a)
	await create_timer(.65).timeout
	a.portal('gate',1.0)
	for key in a.next_events:a.next_events[key]=500
	cap.buffer_length=1.0;AudioServer.add_bus_effect(0,cap)
	await create_timer(.35).timeout
	cap.clear_buffer()
	var t0=Time.get_ticks_msec();var prior='';var next=0.0
	var wind=a.yard;var fire=a.fire
	for i in range(1,points.size()):
		var start=Time.get_ticks_msec();var duration=points[i-1].distance_to(points[i])/1.45
		while true:
			await process_frame
			var x=minf(1,(Time.get_ticks_msec()-start)/1000.0/duration)
			cam.position=points[i-1].lerp(points[i],x);a.space(cam.position,false,cam.get_process_delta_time());drain()
			if not wind.playing or not fire.playing or a.yard!=wind or a.fire!=fire:data.lost+=1
			var sec=(Time.get_ticks_msec()-t0)*.001
			if sec>=next or a.room!=prior:
				data.path.append([sec,cam.position.x,cam.position.z,a.room,a.verb.wet,wind.volume_db,fire.volume_db]);next=sec+.05
			if a.room!=prior:data.rooms.append(a.room);prior=a.room
			if x>=1:break
	data.discarded=cap.get_discarded_frames();data.rate=AudioServer.get_mix_rate()
	data.ok=(data.rooms==['road','yard','hall','yard','kitchen','yard','road'] and data.peak<1 and data.samples>800000 and data.discarded==0 and data.silent_windows==0 and data.lost==0)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1);a.stop_all();await create_timer(.26).timeout;a.queue_free();await create_timer(.18).timeout
	var file=FileAccess.open('res://crossing.json',FileAccess.WRITE);file.store_string(JSON.stringify(data));file.close();quit()

