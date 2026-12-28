extends SceneTree
const Mix=preload('res://sound.gd')
var cam=Camera3D.new()
var cap=AudioEffectCapture.new()
var rows=[]
var bad=[]
func _initialize(): run.call_deferred()
func run():
	root.add_child(cam);cam.current=true
	var before=AudioServer.bus_count
	cap.buffer_length=3;AudioServer.add_bus_effect(0,cap)
	for cycle in 3:
		var a=Mix.new();cam.position=Vector3(0,1.6,9.6);root.add_child(a)
		await create_timer(1).timeout
		var row={'round':cycle,'samples':[],'requests':0,'dropped_scheduler':0,'max_ms':0.0,'voices':0,'frames':0,'max_peak':0.0,'missing_voice':0}
		a.rng.seed=7880+cycle
		a.play('gate',-4,Vector3(0,1.32,8.11))
		cap.clear_buffer()
		var start=Time.get_ticks_msec();var last=start;var when=0.0;var next=3
		while Time.get_ticks_msec()-start<40000:
			await process_frame
			var now=Time.get_ticks_msec();var t=(now-start)/1000.0
			row.max_ms=maxf(row.max_ms,now-last)
			cam.position=Vector3(-1.44+1.7*sin(t*.44),1.61,3.6+4.5*cos(t*.31));cam.rotation.y=t*.46
			a.space(cam.position,false,(now-last)/1000.0);last=now
			if t>=when:
				when=t+.19
				a.step(false)
				if int(t)%10==6:
					for i in 32:
						var z=a.play_at('step_cement',Vector3(i%5-2,0,3+i*.1),{'db':-26,'priority':5})
						row.requests+=1
						if z<0:row.dropped_scheduler+=1
					if int(10*t)%10<=1:
						var f=a.play_at(a.aliases.father,Vector3.ZERO,{'group':'voice','local':true,'db':-10})
						row.voices+=1
						if f<0:row.missing_voice+=1
				else: a.chop()
			if cap.get_frames_available()>=4096:
				var pcm=cap.get_buffer(cap.get_frames_available());row.frames+=pcm.size()
				for v in pcm:row.max_peak=maxf(row.max_peak,maxf(absf(v.x),absf(v.y)))
			if t>=next:
				row.samples.append([next,Performance.get_monitor(Performance.MEMORY_STATIC),a.slots.size(),a.clips.size(),AudioServer.bus_count,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]);next+=3
		row.discard=cap.get_discarded_frames();row.clock_ms=Time.get_ticks_msec()-start
		a.queue_free();await create_timer(.23).timeout
		row.buses_after=AudioServer.bus_count;row.static_after=Performance.get_monitor(Performance.MEMORY_STATIC)
		if row.buses_after!=before or row.discard or row.missing_voice or row.max_peak>=1 or row.frames<1400000 or row.voices==0:bad.append(cycle)
		rows.append(row)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	var file=FileAccess.open('res://stress.json',FileAccess.WRITE);file.store_string(JSON.stringify({'rounds':rows,'failed':bad},'  '));file.close();quit()
