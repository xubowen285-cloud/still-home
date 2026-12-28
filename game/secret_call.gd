extends RefCounted
# Chapter 1. Only a grounded sound or an unobstructed view may change the last lead.
const HOME=Vector3(-3.12,.081,2.035)
const COURT=Vector3(-.74,0,3.28)
var g
var mode='home'
var feet=HOME
var facing=Vector3(.05,0,-1).normalized()
var lead=HOME
var sight=Vector3.INF
var goal=Vector3.INF
var path=PackedVector3Array()
var elapsed=0.
var age=0.
var confidence=0.
var lost=0.
var contact=0.
var stride=0.
var cooldown=0.
var next_round=22.
var check_dir=0.
var alert=false
var crouch=false
var sprint=false
var exposure=false
var discovered=false
var retries=0
var escapes=0
var cancelled=0
var warning=0.
var dial_time=0.
var ringing=false
var signal_cooldown=0.
var lure_time=0.
var lure_pos=Vector3.ZERO
var gate_note=''
var gate_time=0.
var tried=false
var last_foot=-5.
var last_source=''
var log_rows=[]
func begin(host):
	g=host
	g.cast.stalk_at(HOME,facing,0.,"listen",0.)
	g.cast.stalk_end()
	g.physics.stalk_set(feet)
	_log('checkpoint')
func _log(note):
	if not g.testing:return
	var row='%.3f %s %s actor=%s player=%s lead=%s call=%s exposed=%s'%[elapsed,mode,note,feet.snapped(Vector3.ONE*.01),g.body.position.snapped(Vector3.ONE*.01),lead.snapped(Vector3.ONE*.01),g.calling,exposure]
	log_rows.append(row);print('SECRET ',row)
func _state(next:String,why:String):
	if mode==next:return
	if next=='search' and mode in ['inspect','lost'] and elapsed-last_foot>.12 and elapsed-last_foot<.55:
		g.sound.play('sole_brake',-3.,feet+Vector3.UP*.09)
	mode=next;age=0.;goal=Vector3.INF;cooldown=0.;path.clear()
	if next=='search':check_dir=atan2(facing.x,facing.z)
	_log(why)
func _flat(p:Vector3):return Vector3(p.x,0,p.z)
func visible_player()->bool:
	var p:Vector3=g.body.position
	var v:Vector3=_flat(p-feet);var dist=v.length()
	if dist> (10. if g.calling or alert else 7.4 if not crouch else 4.7):return false
	if dist>.85 and v.normalized().dot(facing)<(.19 if alert else .43):return false
	var eye=feet+Vector3.UP*1.395
	var head=p+Vector3.UP*(.78 if crouch else 1.52)
	return g.physics.stalk_clear(eye,head) or g.physics.stalk_clear(eye,head-Vector3.UP*(.23 if crouch else .46))
func noise(pos:Vector3,radius:float,source:String):
	if mode=='caught' or g.answered:return
	var ear=feet+Vector3.UP*1.33
	var cut=not g.physics.stalk_clear(ear,pos+Vector3.UP*1.12)
	var distance=feet.distance_to(pos)
	if distance>radius*(.54 if cut else 1.):return
	if mode=='chase' and lost<.41:return
	if mode=='listen' and source=='step':return
	lead=pos;last_source=source
	if mode in ['home','return']:
		_state('listen',source);warning=1.72
	elif mode=='search' or mode=='lost':_state('inspect',source)
	if source!='step':_log('heard '+source+' wall='+str(cut))
func footstep():
	if sprint:noise(g.body.position,8.5,'run')
	elif not crouch and mode!='home':noise(g.body.position,2.55,'step')
func start_call():
	if not g.can_call or mode in ['caught','chase'] or g.opening:return
	for slot in g.sound.slots:
		if slot.spec.get('id','')=='hangup':g.sound._drop(slot)
	tried=true
	g.calling=true;g.dialing=true;g.can_call=false;g.attempt+=1;g.light.phone=true
	g.hud.sub_left=0.;dial_time=0.;ringing=true
	g.hud.call='正在拨号　·　爸　　　　Tab 挂断'
	g.sound.play('dial',-7);noise(g.body.position,5.95,'dial');_log('dial')
func hangup(why:String):
	if not g.calling:return
	g.attempt+=1;g.calling=false;g.dialing=false;g.can_call=true;g.light.phone=false
	g.hud.call='';g.hud.sub_left=0.;g.last_hint=g.elapsed;ringing=false;cancelled+=1
	for slot in g.sound.slots:
		if slot.spec.get('id','') in ['dial','connect','hangup','vo_v17_023','vo_v27_023','vo_v27_seen_023',g.sound.aliases.father,g.sound.aliases.father2]:g.sound._drop(slot)
	for key in ['c1.father','c1.father2']:g.sound.seen.erase(key)
	if why!='caught':g.sound.play('hangup',-14.)
	_log('cancel '+why)
func _phone(dt:float):
	var prev=dial_time;dial_time+=dt
	var connect=g.sound.length('dial')+.55
	var ask=connect+5.18;var reply=ask+g.sound.length('father')+1.54
	var second=reply+2.05;var close=second+g.sound.length('father2')+1.24
	if prev<connect and dial_time>=connect:
		g.dialing=false;g.sound.play('connect',-10);g.hud.call='通话中　·　爸　　　　Tab 挂断';_log('connected')
	if prev<connect+.66 and dial_time>=connect+.66:
		g.sound.play('vo_v17_023');g.hud.say('「爸……你不是说奶奶走了吗？」',3.4);noise(g.body.position,5.15,'whisper')
	if prev<ask and dial_time>=ask:
		g.sound.play('father');g.hud.say('爸　「她看见你打电话了吗？」',g.sound.length('father')+1.1);_log('question')
	if prev<reply and dial_time>=reply:
		g.sound.play('vo_v27_seen_023' if exposure else 'vo_v27_023');g.hud.say('「她刚才看见了……」' if exposure else '「没有。」',1.80 if exposure else 1.62);_log('reply');noise(g.body.position,3.75,'answer')
	if prev<second and dial_time>=second:
		g.sound.play('father2');g.hud.say('爸　「先别让她知道。你就当……什么都没看见。」',g.sound.length('father2')+.63)
	if prev<close and dial_time>=close:
		g.sound.play('hangup',-8);g.hud.call='通话结束';ringing=false;g.light.phone=false
	if dial_time>=close+1.39:
		g.calling=false;g.hud.call='';g.answered=true;g.after_call=0.
		g.trace.phone_seen=exposure;g.trace.phone_retries=retries;g.trace.phone_escapes=escapes
		_log('complete')
func _face(direction:Vector3,dt:float):
	if direction.length_squared()<.0001:return
	var a=rotate_toward(atan2(facing.x,facing.z),atan2(direction.x,direction.z),dt*(4.8 if mode=='chase' else 2.75))
	facing=Vector3(sin(a),0,cos(a))
func _walk(to:Vector3,v:float,dt:float)->bool:
	if cooldown<=0. and (not goal.is_finite() or to.distance_to(goal)>.29 or path.is_empty()):
		goal=to;path=g.physics.stalk_route(feet,to);cooldown=.22 if mode=='chase' else .45
	if path.is_empty():return true
	var budget=v*dt
	while budget>.0001 and path.size()>0:
		var delta=path[0]-feet;var move=minf(budget,delta.length())
		if delta.length_squared()>.000001:_face(_flat(delta),dt)
		var next=feet.move_toward(path[0],move)
		if next.distance_to(g.body.position)<.48 and next.distance_to(g.body.position)<feet.distance_to(g.body.position):return false
		feet=next;stride+=move;budget-=move
		if feet.distance_to(path[0])<.001:path.remove_at(0)
	if stride>.49:
		stride-=.49;last_foot=elapsed;g.sound.play('slipper_fast' if mode=='chase' or v>=1.3 else 'slipper',-.5 if alert else -4.,feet+Vector3.UP*.09,.93+.055*sin(elapsed*4.))
	return path.is_empty()
func _lost():
	lead=sight;_state('lost','last seen');contact=0.
func _spotted():
	if g.calling and ringing:exposure=true
	discovered=true;alert=true;lost=0.;contact=0.;sight=g.body.position;lead=sight
	_state('chase','saw phone' if g.calling else 'recognised');hangup('spotted')
	g.sound.play('breath',-1.,feet+Vector3.UP*1.43);warning=0.
func _caught():
	hangup('caught');_state('caught','contact');g.test_motion=Vector2.ZERO;g.body.velocity=Vector3.ZERO
	g.hud.sub_left=0.;g.hud.call='';g.sound.play('sleeve_fold',-1.,feet+Vector3.UP*1.23)
func retry():
	if mode!='caught' or age<.55:return
	for slot in g.sound.slots:
		if slot.spec.get('id','') in ['slipper','slipper_fast','sole_brake','sleeve_fold','blade_rest','gate_draw','gate_meet']:g.sound._drop(slot)
	last_foot=-5.
	dial_time=0.;last_source='';lure_pos=Vector3.ZERO;tried=false;gate_time=0.
	retries+=1;alert=false;discovered=false;exposure=false;confidence=0.;lost=0.;contact=0.;g.stride.reset()
	crouch=false;sprint=false;warning=0.;lure_time=0.;signal_cooldown=0.;stride=0.
	feet=HOME;lead=HOME;sight=Vector3.INF;facing=Vector3(.05,0,-1).normalized();next_round=elapsed+22.
	g.hud.fade=1.;g.world.create_tween().tween_property(g.hud,"fade",0.,.72)
	g.physics.stalk_set(feet);g.cast.stalk_end();g.place(Vector3(-.71,.015,3.24),Vector3(-.1,1.34,6.4))
	g.gate_open=true;g.leaf_l.rotation.y=PI*.495;g.leaf_r.rotation.y=-PI*.495;g.physics.set_gate_open(true)
	g.can_call=true;g.answered=false;g.after_call=0.;g.window_time=0.;g.last_hint=g.elapsed;g.hud.call='';g.hud.hint=''
	g.hud.say('刚才那通电话还没打。先离开她的视线。',3.2)
	_state('home','retry '+str(retries))
func _sense(dt:float):
	var clear=visible_player();var obvious=(g.calling and ringing) or sprint or alert
	if g.calling and not ringing:return
	if clear and obvious:
		confidence+=dt*(1.65 if g.calling else 1.23)
		if mode!='chase' and confidence>=1. and not g.answered and (mode!='listen' or age>=1.65):_spotted()
		confidence=minf(confidence,1.08)
	else:confidence=maxf(0.,confidence-dt*1.5)
	if mode!='chase':return
	if clear:
		sight=g.body.position;lead=sight;lost=0.
		if feet.distance_to(sight)<.795 and age>.75:
			contact+=dt
			if contact>.31:_caught()
		else:contact=0.
	else:
		lost+=dt;contact=0.
		if lost>.42:_lost()
func tick(dt:float):
	gate_time-=dt
	elapsed+=dt;age+=dt;warning=maxf(0.,warning-dt);cooldown-=dt;signal_cooldown-=dt
	if mode=='caught':
		g.cast.stalk_at(feet,facing,0.,'caught',dt);return
	if lure_time>0.:
		lure_time-=dt
		if lure_time<=0.:
			g.sound.play('marble',-1.,lure_pos);noise(lure_pos,10.6,'stone')
	if g.calling:_phone(dt)
	_sense(dt)
	var before=feet
	match mode:
		'home':
			if elapsed>=next_round and not g.answered:
				lead=COURT;_state('listen','check doorway')
		'listen':
			_face(lead-feet,dt)
			if age>=1.72:_state('inspect','approach sound')
		'inspect','lost':
			if _walk(lead,1.34 if alert else .94,dt) or age>34.:_state('search','check lead')
		'search':
			if age>=.82 and age-dt<.82 and _flat(feet-g.GATE).length()<1.72:g.sound.play('sleeve_fold',-5.,feet+Vector3.UP*1.18)
			var a=check_dir+1.86*sin(age*1.47);_face(Vector3(sin(a),0,cos(a)),dt)
			if age>5.45 or g.answered:
				if alert:escapes+=1
				alert=false;_state('return','clear')
		'chase':
			if age>.52:_walk(sight,2.64,dt)
			else:_face(sight-feet,dt)
		'return':
			if (cooldown<=0. or not path.is_empty()) and _walk(HOME,1.04,dt):
				if feet.distance_to(HOME)<.18:
					feet=HOME;facing=Vector3(.05,0,-1).normalized();g.cast.stalk_end();_state('home','resume');next_round=elapsed+24.
				else:cooldown=.85
	if mode!='home':
		g.physics.stalk_set(feet);g.cast.stalk_at(feet,facing,before.distance_to(feet)/maxf(.001,dt),'inspect' if mode=='lost' else mode,dt)
	elif before!=feet:g.physics.stalk_set(feet)
func _at_gate()->bool:
	return absf(g.body.position.z-8.12)<2.27 and absf(g.body.position.x)<1.67 and g.faces(g.GATE,.45)
func _gate_block()->String:
	for p in [g.body.position,feet]:
		if absf(p.x)<1.32 and p.z>6.67 and p.z<8.55:
			if p==g.body.position:return '退开一步，给门扇让出位置。'
			return '门被抵住了，快沿墙跑！' if alert else '门边有动静，等脚步远了再试。'
	return ''
func _gate():
	_log('gate request open='+str(g.gate_open))
	if g.opening or not _at_gate():return
	gate_note=_gate_block()
	if gate_note!='':gate_time=1.75;return
	gate_time=0.
	g.opening=true
	var opening=not g.gate_open
	var t=g.world.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	g.sound.play('gate_draw',-3.,g.GATE);noise(Vector3(0,0,8.1),9.2,'gate')
	for leaf in [g.leaf_l,g.leaf_r]:t.tween_property(leaf,'rotation:y',(PI*.495 if leaf==g.leaf_l else -PI*.495) if opening else 0.,.51)
	t.finished.connect(func():
		if g.chapter_id!=1 or mode=='caught':g.opening=false;return
		gate_note=_gate_block()
		_log('gate motion blocked='+str(gate_note!=''))
		if gate_note!='':
			gate_time=1.75
			g.leaf_l.rotation.y=PI*.495 if g.gate_open else 0.;g.leaf_r.rotation.y=-g.leaf_l.rotation.y
		else:
			if not opening:g.sound.play('gate_meet',-4.,g.GATE)
			g.gate_open=opening;g.physics.set_gate_open(opening);goal=Vector3.INF;cooldown=0.;path.clear()
		g.opening=false
	,CONNECT_ONE_SHOT)
func _stone():
	if signal_cooldown>0. or g.calling or g.answered:return
	var origin:Vector3=g.cam.global_position
	var dir:Vector3=-g.cam.global_basis.z;dir.y=minf(-.08,dir.y)
	var query=PhysicsRayQueryParameters3D.create(origin,origin+dir.normalized()*5.9,1,[g.body.get_rid()])
	var hit=g.get_world_3d().direct_space_state.intersect_ray(query)
	lure_pos=hit.get('position',query.to)+Vector3.UP*.04
	if not hit.is_empty():lure_pos+=hit.normal*.19
	else:lure_pos.y=.19 if lure_pos.z<1. else .04
	lure_time=.31;signal_cooldown=12.;g.sound.play('cloth',-9.);_log('throw '+str(lure_pos))
func input(key:int)->bool:
	if mode=='caught':
		if key==KEY_R:retry()
		return true
	if key==KEY_C:crouch=not crouch;return true
	if g.calling:
		if key==KEY_TAB:
			if ringing:hangup('player')
			return true
		return false
	if key==KEY_R and _at_gate():_gate();return true
	if key==KEY_Q:_stone();return true
	if key==KEY_F:start_call();return true
	if key==KEY_TAB and (alert or mode!='home'):
		g.hud.say('她还在外面。现在不能低头翻短信。',2.);return true
	return false
func hint()->String:
	if mode=='caught':return ''
	if gate_time>0.:return gate_note
	if _at_gate() and _gate_block()!='':return _gate_block()
	if mode=='chase':
		if g.opening:return 'Shift　跑　　别停在门口'
		if not g.gate_open:return 'Shift　跑　　绕开她的视线，找遮挡蹲下'
		if _at_gate() and g.gate_open:return 'R　掩门　　沿墙躲到一边'
		return 'Shift　跑　　出院门后回身按 R 掩门，或绕进堂屋'
	if mode=='lost' or alert:return '别再发出声音' if crouch else 'C　蹲下　　找东西挡住自己'
	if g.answered:
		if g.supper_called:return '进堂屋，去电视旁的饭桌'
		if not g.gate_open and _at_gate():return 'R　推开院门'
		return '回院里，看一眼灶房' if g.body.position.z<8.1 else '回到院里'
	if _at_gate():return ('R　掩上院门' if g.gate_open else 'R　推开院门')+'　　 F　给爸打电话'
	if elapsed<11. or mode=='listen':return 'F　给爸打电话　　 C　蹲下　　 Q　扔石子引开她'
	return ('F　重新拨号' if tried else 'F　给爸打电话')+('　　 C　起身' if crouch else '')
# Use the latest playing slipper after portal routing. No hidden actor coordinates.
func _step_caption()->String:
	var newest:=-1
	var offset:=Vector3.ZERO
	for s in g.sound.slots:
		if s.spec.get('id','') not in ['slipper','slipper_fast'] or not s.player.playing:continue
		if s.order<=newest or s.player.volume_db< -22. or s.lp.cutoff_hz<2200.:continue
		newest=s.order
		offset=s.player.global_position-g.cam.global_position
	if newest<0:return ''
	var right:Vector3=_flat(g.cam.global_basis.x).normalized()
	var front:=Vector3.UP.cross(right)
	var x:=offset.dot(right);var z:=offset.dot(front)
	if absf(x)+absf(z)<.20:return '脚步声就在近处。'
	var side:=('右侧' if x>0. else '左侧') if absf(x)>absf(z) else ('前方' if z>0. else '身后')
	return side+'有脚步声。'
func paint(h,c):
	if mode=='caught':
		var a=smoothstep(.06,.58,age);h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.01,.008,.007,.96*a))
		h.text('她抓住了你的手。',c,40,Color(h.PAPER,a),h.serif,true)
		h.text('R　从灶房门口重试',c+Vector2(0,77),26,Color(h.MUTED,a),h.ui,true)
		return
	var alarm=maxf(confidence*.56,1. if mode=='chase' else .0)
	if alarm>.02 and not g.calm:
		for j in 9:
			h.draw_rect(Rect2(Vector2.ZERO,h.size).grow(-4.-8.*j),Color(.38,.068,.025,(.112-.011*j)*minf(1.,alarm)),false,8.2)
	var line=''
	if warning>0.:line='她停下来了。'
	elif mode=='search' and alert:line='她在找你。'
	elif g.calling or alert or mode=='return':line=_step_caption()
	elif signal_cooldown>10.6 and lure_time<=0.:line='石子落地了。'
	if line!='':h.text(line,Vector2(c.x,147),25,h.MUTED,h.serif,true)
