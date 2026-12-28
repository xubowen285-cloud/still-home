extends SceneTree
const Sound=preload('res://sound.gd')
const Call=preload('res://secret_call.gd')
class Hud extends Node:
	var sub_left=0.
	var call=''
	var hint=''
	var fade=0.
	var lines=[]
	func say(text,sec):lines.append([text,sec])
class Host:
	var sound
	var hud=Hud.new()
	var body={'position':Vector3(0,0,6),'velocity':Vector3.ZERO}
	var testing=false
	var can_call=true
	var calling=false
	var dialing=false
	var opening=false
	var attempt=0
	var light={'phone':false}
	var answered=false
	var after_call=0.
	var trace={}
	var last_hint=0.
	var elapsed=0.
	var stride
	func reset():pass
	var physics
	var cast
	var world
	var gate_open=false
	var leaf_l=Node3D.new()
	var leaf_r=Node3D.new()
	var window_time=0.
	var test_motion=Vector2.ZERO
	func stalk_clear(_a,_b):return false
	func stalk_set(_a):pass
	func stalk_end():pass
	func set_gate_open(_a):pass
	func place(p,_b):body.position=p
var h=Host.new()
var a=Sound.new()
var c=Call.new()
var cap=AudioEffectCapture.new()
var report={'checks':{},'failed':[],'routes':[]}
func _initialize():run.call_deferred()
func check(key,value):
	report.checks[key]=value
	if not value:report.failed.append(key)
func voices():
	var now=[]
	for s in a.slots:
		if s.spec.get('group')=='voice' and s.player.playing:now.append(s.spec.id)
	return now
func full(label,seen):
	h.hud.lines.clear();var active=[];var loud={};var last='';var overlap=false;var near=true
	cap.clear_buffer();var started=Time.get_ticks_msec()
	while h.calling and Time.get_ticks_msec()-started<23000:
		await process_frame
		var at=(Time.get_ticks_msec()-started)*.001
		c._phone(at-c.dial_time)
		var current=voices()
		if current.size()>1:overlap=true
		var id='' if current.is_empty() else current[0]
		if id!=last and id!='':
			active.append([id,at]);loud[id]=0.
			for s in a.slots:
				if s.spec.get('id')==id:near=near and s.spec.local and s.lp.cutoff_hz>15000 and s.spec.pitch==1.
		last=id
		var n=cap.get_frames_available()
		if n>0:
			var block=cap.get_buffer(n)
			if id!='':
				for sample in block:loud[id]=maxf(loud[id],maxf(absf(sample.x),absf(sample.y)))
	var ids=[]
	for item in active:ids.append(item[0])
	check(label+'_keys',ids==['vo_v17_023','vo_v02_023','vo_v27_seen_023' if seen else 'vo_v27_023','vo_v18_023'])
	check(label+'_render',loud.size()==4 and loud.values().min()>.001 and loud.values().max()<1.)
	check(label+'_subtitle',h.hud.lines.size()==4 and h.hud.lines[2][0]==('「她刚才看见了……」' if seen else '「没有。」'))
	check(label+'_trace',h.answered and h.trace.phone_seen==seen and not h.calling)
	check(label+'_overlap',not overlap and near and voices().is_empty())
	report.routes.append({'label':label,'events':active,'peak':loud,'seconds':c.dial_time,'trace':h.trace.duplicate(),'subs':h.hud.lines.duplicate()})
func run():
	var cam=Camera3D.new();root.add_child(cam);cam.current=true;root.add_child(a)
	h.stride=h;h.world=root;h.cast=h;h.physics=h;h.sound=a;root.add_child(h.hud);root.add_child(h.leaf_l);root.add_child(h.leaf_r);c.g=h
	await create_timer(.2).timeout
	check('aliases',a.aliases.father=='vo_v02_023' and a.aliases.father2=='vo_v18_023')
	cap.buffer_length=2.;AudioServer.add_bus_effect(0,cap)
	for k in [3.45,8.10,11.20,13.31]:
		c.start_call();c._phone(k);await create_timer(.055).timeout
		var count=voices().size();c.hangup('player');check('cancel_'+str(k),count>0 and voices().is_empty() and not a.seen.has('c1.father') and not a.seen.has('c1.father2') and h.can_call and not h.answered)
	c.start_call();c._phone(3.7);c._spotted();check('spotted',c.exposure and voices().is_empty() and not h.calling)
	c.start_call();check('chase_lock',not h.calling)
	c._caught();c.age=.7;c.retry();check('reset',not c.exposure and c.retries==1 and h.can_call and not h.answered)
	c.start_call();await full('retry_safe',false)
	h.answered=false;h.can_call=true;h.trace.clear();a.stop_all();a.seen.clear();c=Call.new();c.g=h
	c.start_call();c._phone(11.15);c._spotted();c.mode='lost';c.escapes=1;c.start_call()
	check('redial',h.calling and c.exposure and c.dial_time==0. and voices().is_empty())
	await full('escaped_seen',true)
	check('no_discard',cap.get_discarded_frames()==0);AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	a.stop_all();await create_timer(.25).timeout;a.queue_free();await create_timer(.18).timeout
	h.stride=null;h.cast=null;h.physics=null;var file=FileAccess.open('res://out.json',FileAccess.WRITE);file.store_string(JSON.stringify(report));file.close();quit()


