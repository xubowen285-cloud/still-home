extends SceneTree
var mix=preload('res://sound.gd').new()
var cam=Camera3D.new()
var tests={}
var failures=[]
func _initialize():call_deferred('run')
func test(key,ok,value):
	tests[key]={'ok':ok,'observed':value}
	if not ok:failures.append(key)
func wait(t):await create_timer(t,true,false,true).timeout
func db(group):return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(mix.buses[group]))
func run():
	var baseline=AudioServer.bus_count
	root.add_child(cam);cam.current=true;cam.position=Vector3(60.348,1.26,.014)
	mix.level('voice',.75);mix.level('fx',.6)
	root.add_child(mix);await wait(.37)
	test('preboot',absf(db('voice')-linear_to_db(.75))<.02 and absf(db('fx')-linear_to_db(.6))<.02,[db('voice'),db('fx')])
	mix.level('voice',1);mix.level('fx',1)
	for k in mix.GROUPS:
		var original=mix.levels[k];var correct=true
		mix.level(k,0.)
		for other in mix.GROUPS:
			if AudioServer.is_bus_mute(AudioServer.get_bus_index(mix.buses[other]))!=(other==k):correct=false
		mix.level(k,.5)
		test('slider_'+k,correct and absf(db(k)+6.0206)<.005,db(k))
		mix.level(k,original)
	var failed=[];var count=0
	for key in mix.bank:
		if not mix.warm([key]):failed.append(key)
		count+=mix.bank[key].size()
	test('decode',failed.is_empty(),[count,failed])
	var wind=mix.yard;var fire=mix.fire
	for id in mix.bank:
		if id.begins_with('vo_v'):
			var j=mix.play_at(id,cam.position-Vector3(.7,.05,0),{'db':-2.})
			var s=mix.slots[j]
			test(id,j>=0 and s.spec.group=='voice' and s.spec.priority>=100 and AudioServer.get_bus_send(AudioServer.get_bus_index(s.bus))==mix.buses.voice,s.spec.group)
			mix._drop(s)
	var voice=mix.play('vo_v16',0.,Vector3(59.64,1.16,.025))
	for i in 120:mix.play('chop',-15.,Vector3(60.3,.87,-.19))
	test('pool',mix.yard==wind and mix.fire==fire and voice.playing and mix.slots.size()==20,[mix.ticket,mix.slots.size()])
	var at=Vector3(59.69,1.15,.014)
	mix.move_voice(['vo_v16'],at)
	await wait(.39)
	test('follow',voice.global_position.distance_to(at)<.005,str(voice.global_position))
	test('duck',absf(db('amb')+7.)<.05 and absf(db('fx')+3.5)<.05 and absf(db('voice'))<.05,[db('amb'),db('fx'),db('voice')])
	var rejects=0
	for key in ['dog','insect','wood_tick']:
		if mix.play_at(key,Vector3.ONE,{'group':'amb'})==-1:rejects+=1
	test('no_overlay',rejects==3,rejects)
	mix.stop_all();await wait(.2)
	test('release',absf(db('amb'))<.05 and absf(db('fx'))<.05,[db('amb'),db('fx')])
	var cap=AudioEffectCapture.new();cap.buffer_length=3.;AudioServer.add_bus_effect(0,cap)
	var player=AudioStreamPlayer.new();root.add_child(player);player.bus=mix.buses.amb
	player.stream=load('res://mix/generated/car_01.wav');player.volume_db=-3.;player.play(171.)
	var levels=[];var sides=[]
	for mode in ['motor','speech','mix']:
		mix.level('amb',0. if mode=='speech' else 1.)
		player.seek(171.)
		if mode!='motor':mix.play('vo_v16',0.,Vector3(59.64,1.16,.025))
		await wait(.15);cap.clear_buffer();await wait(1.56)
		var a=cap.get_buffer(cap.get_frames_available());var energy=Vector2.ZERO
		for v in a:energy+=v*v
		levels.append(linear_to_db(sqrt((energy.x+energy.y)/maxi(1,2*a.size()))))
		sides.append(linear_to_db(sqrt(energy.y/maxf(.00000001,energy.x))))
		mix.stop_all();await wait(.2)
	test('car_dialogue',levels[1]>levels[0]+6 and levels[2]<-3 and sides[1]<-2,[levels,sides])
	player.stop();player.queue_free()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	mix.queue_free();await wait(.14)
	test('cleanup',AudioServer.bus_count==baseline,AudioServer.bus_count)
	var file=FileAccess.open('res://../qa/声音专项/dialogue.json',FileAccess.WRITE)
	file.store_string(JSON.stringify({'checks':tests,'failures':failures},'  '));file.close()
	print('CHECKS ',tests.size(),' FAIL ',failures)
	quit(0 if failures.is_empty() else 1)
