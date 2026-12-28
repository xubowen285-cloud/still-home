# 第四章 • 只持有本章现场。存档和第五章的选择仍由原宿主管理。
extends RefCounted

const ITEMS := ['photo', 'bed', 'bracelet']
const NAMES := ['相背', '红绳', '银镯']
const NOTES := ['谁勾了小指', '哪只手空悬在床边', '哪只戴镯的手托住了我']
const IMAGE := Vector2(640,480)
const FRAME := Vector2(1024,768)
const PORCH := Vector3(1.79,.18,.54)
const DOOR := Vector3(.34,.18,-.41)
const DECK := Vector3(-2.48,.18,-2.2)
const LIMIT := 5.1
var p
var g:
	get: return p.g
var played := false
var furthest := 0.0
var compared := false
var reverse_from := -1.0
var pins := {}
var pointer := IMAGE*.5
var heat := 0.0
var solved := false
var note := ''
var until := 0.0
var actor
var feet := PORCH
var facing := Vector3.LEFT
var mode := 'still'
var age := 0.0
var path := PackedVector3Array()
var lead := DECK
var stride := 0.0
var exposure := 0.0
var blind := 0.0
var crouch := false
var next_route := 0.0
var footsteps := Vector3.INF
var mistakes := 0
var retries := 0

func _init(chapter):
	p=chapter

func _say(text:String, span:=3.3):
	note=text
	until=p.elapsed+span

func guide() -> bool:
	if p.state=='voice' or mode=='caught':return true
	if _danger():
		g.hud.say('往供桌那边绕，蹲低，紧贴电视和墙的夹角。',3.6)
	elif p.state=='film':
		if not played:g.hud.say('相片只写了哄睡的手势。看看我的手是怎么回到被子上的。',4.)
		elif not compared:g.hud.say('从托起以后往前倒，一直退到手还悬着的时候。',3.8)
		else:g.hud.say('停住画面，准星对准手，按对应旧物的数字。三处可以随时重标。',4.)
	elif p.state=='hall' and p.film:
		g.hud.say('靠近西墙电视，E 继续核对，Q 回屋看旧物。',3.2)
	else:return false
	return true

func _at_tv() -> bool:
	return p.state=='hall' and p._target()=='tv'

func handle(e:InputEvent) -> bool:
	if mode=='caught':
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_R and age>=.55:_retry()
		return true
	if p.state=='film' and e is InputEventMouseMotion and p.paused:
		pointer=(pointer+e.relative*IMAGE.x/FRAME.x*g.sensitivity).clamp(Vector2.ZERO,IMAGE)
		return true
	if not e is InputEventKey or not e.pressed or e.echo:return false
	if e.keycode==KEY_C and p.state=='hall' and _danger():
		crouch=not crouch
		return true
	if e.keycode==KEY_Q:
		if p.state=='film':_stand();return true
		if _at_tv() and not _danger():_bedroom();return true
	if p.state!='film':return false
	if e.keycode==KEY_F:
		if p.paused and not p.rewind:_verify()
		else:_say('先停住画面。')
		return true
	if not p.paused or p.rewind:return false
	match e.keycode:
		KEY_1,KEY_2,KEY_3:_pin(e.keycode-KEY_1)
		KEY_LEFT,KEY_RIGHT:
			p.seconds=clampf(p.seconds+(.04 if e.keycode==KEY_RIGHT else -.04),0.,19.5)
			p.film.seek(p.seconds,false)
		_:return false
	return true

func use() -> bool:
	if _danger():return true
	if p.state=='after':return not solved
	if p.state=='film' and p.seconds>=19.5 and not p.rewind:
		_say('带子到底了。按住 R 往回找。')
		return true
	if p.state!='hall' or not p.film:return false
	if _at_tv():
		p.state='film'
		p.from_view=g.cam.global_transform
		p.origin_fov=g.cam.fov
		g.locked=true
		p.player.play()
		p.paused=true
		p.rewind=false
		g.hud.hint=''
	return true

func _stand():
	p.rewind=false
	p.paused=true
	p.player.stop()
	p.film.seek(p.seconds,false)
	g.cam.global_transform=p.from_view
	g.cam.fov=p.origin_fov
	g.locked=false
	p.state='hall'
	p.aim=''
	p.idle=0.

func _bedroom():
	g.sound.play('door_open',-6.)
	g.light.hide()
	g.house.hide()
	g.incense.hide()
	g.ambient=false
	p.room.show()
	p.state='bedroom'
	p.idle=0.
	if actor:actor.hide()
	g.physics.stalk_enable(false)
	g.place(p.ORIGIN+Vector3(.19,.025,1.32),p.POINTS.glass)
	g.hud.say('柜里的东西、床边的红绳，都可以再看一次。',3.)

func end_first_play():
	played=true
	p.seconds=19.5
	_stand()
	_state('return',PORCH)
	_say('她说话时，带子已经停了。再看一次，找出托住我的手。',4.8)

# All coordinates are in the film's native viewport. Differentiate two silver
# wrists in ONE frame using the recorded pose, not a rectangular screen zone.
func _points(i:int) -> PackedVector2Array:
	var f=p.film
	var world:Array[Vector3]=[]
	var t:float=p.seconds
	match i:
		0:
			if t<4.16 or t>6.95:return []
			for bone in ['finger5-3.L','finger5-1.L','hand.L']:
				var at:Vector3=f.granny.sk.get_bone_global_pose(f.granny.joints[bone]).origin
				world.append(f.granny.sk.to_global(at))
		1:
			if t<8.0 or t>11.2 or f.other.visible:return []
			world.append(f.child.hand.global_position)
			world.append(f.child.hand.to_global(Vector3(0,-.058,0)))
		2:
			if t<13.2 or t>15.55 or not f.other.visible:return []
			world.append(f.other.to_global(Vector3(0,.015,0)))
			world.append(f.child.to_global(f.child.support_point))
	var pixels:=PackedVector2Array()
	for at in world:
		if not f.camera.is_position_behind(at):pixels.append(f.camera.unproject_position(at))
	return pixels

func _pin(i:int):
	if not p.found.has(ITEMS[i]):
		_say('还没看过这件东西。离开画面，在电视旁按 Q 回屋。')
		return
	if p.seconds<.6 or p.seconds>19.15:
		_say('雪花里看不清手。')
		return
	var hit:=false
	for pixel in _points(i):
		if pixel.distance_to(pointer)<=42.:hit=true
	pins[i]={'at':p.seconds,'pixel':pointer,'hit':hit}
	g.sound.play('radio_key',-12.,p.TV)
	_say('记下了。再按同一个数字可以改。',1.65)

func _verify():
	if not played:_say('带子还没放完。镜头最后转向了哪里？');return
	if not compared:_say('从托起后倒回到手悬空时，看看床面上还剩几只手。');return
	if pins.size()<3:_say('三件旧物，各有一处要对照。');return
	for i in 3:
		if not pins[i].hit:
			mistakes+=1
			var reason:String=['相背写的是勾小指的那只手。','红绳旁，手还悬着，没人托它。','镯子不止一处。哪只手碰着了我的手腕？'][i]
			_alarm(reason)
			return
	solved=true
	_stand()
	p.state='after'
	g.hud.say('她的两只手一直都在被子上。托住我的那只手，从床底伸了出来。',4.7)
	g.hud.hint='E　去童年卧室'

func tick(dt:float) -> bool:
	if not p.film:return false
	if not actor:_build_actor()
	var inside:bool=p.state=='bedroom'
	actor.visible=not inside
	if not inside:g.physics.stalk_enable(true)
	if p.state=='film':
		furthest=maxf(furthest,p.seconds)
		if not p.paused and not p.rewind:reverse_from=-1.
		if not played and mode=='still' and p.seconds>=15.:_state('arrive',DOOR)
		if p.rewind and p.seconds>0.:
			# Require a reverse traversal through the lift, even when the player
			# pauses to inspect intermediate frames. A tap at zero never counts.
			if p.seconds>=15.48:reverse_from=p.seconds
			if reverse_from>=15.48 and p.seconds-3.25*dt<=10.64:compared=true
			if played:heat+=dt
		else:heat=maxf(0.,heat-dt*.85)
		if heat>=LIMIT:_alarm('倒带太久，机芯打滑了。')
	else:heat=maxf(0.,heat-dt*.85)
	if mode!='still':_actor_tick(dt)
	if p.state!='hall':return false
	p.aim=p._target()
	if _danger():
		g.hud.hint=''
		if crouch:g.head.position.y=move_toward(g.head.position.y,.79,8.5*dt)
	elif p.aim=='tv':g.hud.hint='E　接着看带子　　 Q　回屋对照旧物'
	else:g.hud.hint='回到西墙的电视旁' if p.idle>8. else ''
	return true

func paint(h,c:Vector2) -> bool:
	if mode=='caught':
		h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.025,.015,.01,.84*smoothstep(0.,.6,age)))
		h.text('她把你的手按回了膝上。',c,40,h.PAPER,h.serif,true)
		h.text('R　从电视旁重试，保留标记',c+Vector2(0,72),26,h.MUTED,h.ui,true)
		return true
	if p.state=='hall' and _danger():
		var warning:String={'listen':'拖鞋声停了。离开电视，别留在亮处。','inspect':'脚步正往响声那边去。','search':'她在找人。','chase':'她看见了。绕开墙角，别在她眼前蹲下。','lost':'她在找最后看到你的地方。'}[mode]
		h.text(warning,Vector2(c.x,128),29,h.PAPER,h.serif,true)
		h.text('C　起身' if crouch else 'C　蹲下。电视靠供桌一侧，贴墙能藏身。',Vector2(c.x,h.size.y-55),25,h.MUTED,h.ui,true)
	elif p.state=='film':
		var freeze:bool=p.paused and not p.rewind and p.seconds>=.6 and p.seconds<=19.15
		if freeze:
			var rect:=Rect2(c-FRAME*.5,FRAME)
			h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.013,.016,.013,.93))
			h.draw_texture_rect(p.film.get_texture(),rect,false)
			for i in pins:
				if absf(pins[i].at-p.seconds)<.021:
					var spot:Vector2=rect.position+pins[i].pixel*FRAME/IMAGE
					h.draw_arc(spot,21.,0.,TAU,36,h.PAPER,2.)
					h.text(str(i+1),spot+Vector2(22,-12),21,h.PAPER,h.ui)
			var at:=rect.position+pointer*FRAME/IMAGE
			h.draw_arc(at,10.,0.,TAU,32,Color.WHITE,2.)
			h.draw_circle(at,2.,Color.WHITE)
			for i in 3:
				var pos:=c+Vector2(554,-210+160*i)
				var mark:='  %05.2f 秒'%pins[i].at if pins.has(i) else ''
				h.text(str(i+1)+'　'+NAMES[i]+mark,pos,29,h.PAPER,h.ui)
				h.text(NOTES[i] if p.found.has(ITEMS[i]) else '还没看过',pos+Vector2(0,43),24,h.MUTED,h.serif)
		var status:='倒带' if p.rewind else ('带尾' if p.seconds>=19.5 else ('暂停' if p.paused else '播放'))
		h.text('%s　%05.2f 秒'%[status,p.seconds],Vector2(c.x-504,112),25,Color('c5dcd5'),h.ui)
		if heat>=2.35:h.text('倒带声太响了，松开 R 歇一下。',Vector2(c.x+210,110),24,h.PAPER,h.ui,true)
		var keys:='空格　暂停 / 播放　　 按住 R　倒带　　 Q　离开电视'
		if freeze:keys='移动鼠标指向手　　1 / 2 / 3　标记　　F　核对　　← →　逐帧　　空格　播放　　R　倒带　　Q　离开'
		h.text(keys,Vector2(c.x,h.size.y-45),24,h.PAPER,h.ui,true)
	if p.state in ['film','hall'] and until>p.elapsed and h.sub_left<=0.:
		h.text(note,Vector2(c.x,h.size.y-112),28,h.PAPER,h.serif,true)
	return p.state=='film'

# The visitor is a chapter-owned instance. Never borrow Chapter 1's speaking,
# phone or kitchen state. Her blocking cylinder uses the existing house map.
func _build_actor():
	actor=preload('res://grandma.gd').new()
	p.add_child(actor)
	actor.set_process(false)
	preload('res://wardrobe.gd').fit(actor.actor)
	for item in actor.get_children():
		if item is Node3D and item!=actor.actor:item.hide()
	actor.stalk_at(feet,facing,0.,'listen',.6)
	g.physics.stalk_set(feet)

func mouth() -> Vector3:
	return feet+Vector3.UP*1.32

func _danger() -> bool:
	return mode in ['listen','inspect','search','chase','lost','caught']

func _state(next:String, target:Vector3):
	mode=next
	age=0.
	lead=target
	path.clear()
	next_route=0.
	if g.testing:print('TAPE %.2f '%p.elapsed,mode,' feet=',feet,' lead=',lead,' player=',g.body.position)

func _alarm(why:String):
	_stand()
	g.sound.play('radio_key',0.,p.TV,.77)
	g.sound.play('vhs_load',-1.,p.TV,1.2)
	heat=0.
	exposure=0.
	blind=0.
	footsteps=g.body.position
	_state('listen',DECK)
	_say(why,5.)

func _retry():
	retries+=1
	feet=PORCH
	facing=Vector3.LEFT
	exposure=0.
	blind=0.
	stride=0.
	crouch=false
	g.physics.stalk_set(feet)
	actor.stalk_at(feet,facing,0.,'listen',.01)
	_state('still',PORCH)
	g.place(Vector3(-1.83,.19,-2.2),p.TV)
	g.hud.hint=''
	_say('标记还在，改过以后再核对。')

func _visible() -> bool:
	var pos:Vector3=g.body.position
	var dir:Vector3=(pos-feet).slide(Vector3.UP)
	if dir.length()>(4.8 if crouch else 7.5):return false
	if dir.length()>.87 and facing.dot(dir.normalized())<.42:return false
	var eyes:=feet+Vector3.UP*1.39
	var head:=pos+Vector3.UP*clampf(g.head.position.y-.09,.78,1.52)
	return g.physics.stalk_clear(eyes,head) or g.physics.stalk_clear(eyes,head-Vector3.UP*(.22 if crouch else .44))

func _turn(dir:Vector3,dt:float):
	if dir.length_squared()<.00001:return
	var angle:=rotate_toward(atan2(facing.x,facing.z),atan2(dir.x,dir.z),dt*(4.7 if mode=='chase' else 2.8))
	facing=Vector3(sin(angle),0,cos(angle))

func _advance(speed:float,dt:float) -> bool:
	next_route-=dt
	if next_route<=0.:
		path=g.physics.stalk_route(feet,lead)
		next_route=.19 if mode=='chase' else .75
	var budget:=speed*dt
	while not path.is_empty() and budget>0.:
		var dest:=path[0]
		var step:=feet.move_toward(dest,budget)
		_turn(dest-feet,dt)
		if step.distance_to(g.body.position)<.48 and feet.distance_to(g.body.position)>step.distance_to(g.body.position):return false
		var moved:=feet.distance_to(step)
		stride+=moved
		budget-=moved
		feet=step
		if feet.distance_to(dest)<.001:path.remove_at(0)
		elif moved<.00001:break
	if stride>=.53:
		stride-=.53
		g.sound.play('slipper',-3.,feet+Vector3.UP*.09)
	return path.is_empty() and feet.distance_to(lead)<.36

func _sense(dt:float):
	var pos:Vector3=g.body.position
	var seen:=_visible()
	if mode=='chase':
		if seen:
			lead=pos
			blind=0.
			if feet.distance_to(pos)<.82 and age>.55:
				_state('caught',lead)
				g.locked=true
				g.body.velocity=Vector3.ZERO
				g.hud.sub_left=0.
				g.sound.play('cloth',-2.,mouth())
		else:
			blind+=dt
			if blind>.45:
				exposure=0.
				_state('lost',lead)
		return
	exposure=clampf(exposure+(dt if seen else -dt*1.8),0.,1.)
	if exposure>=.72 and (mode!='listen' or age>=1.65):
		blind=0.
		_state('chase',pos)
		g.sound.play('breath',-4.,mouth())
		return
	if footsteps.distance_to(pos)>.6:
		footsteps=pos
		var clear:bool=g.physics.stalk_clear(mouth(),pos+Vector3.UP*.45)
		if mode!='listen' and not crouch and feet.distance_to(pos)<(2.25 if clear else 1.05):
			_state('inspect',pos)

func _actor_tick(dt:float):
	age+=dt
	var start:=feet
	if _danger() and mode!='caught':_sense(dt)
	match mode:
		'arrive':
			if _advance(1.05,dt):_state('door',DECK)
		'door':_turn(DECK-feet,dt)
		'listen':
			_turn(lead-feet,dt)
			if age>2.3:_state('inspect',lead)
		'inspect','lost':
			if _advance(.91,dt) or age>12.:_state('search',lead)
		'search':
			_turn(Vector3(sin(age*1.42),0.,cos(age*1.42)),dt)
			if age>4.7:
				_state('return',PORCH)
				crouch=false
				_say('拖鞋声远了。电视还停在刚才那一帧。',4.)
		'chase':
			if age>.48:_advance(1.43,dt)
			else:_turn(lead-feet,dt)
		'return':
			if _advance(1.05,dt):_state('still',PORCH)
	g.physics.stalk_set(feet)
	var pose:String={'arrive':'inspect','lost':'inspect','door':'listen','still':'listen'}.get(mode,mode)
	actor.stalk_at(feet,facing,start.distance_to(feet)/maxf(dt,.001),pose,dt)

func cleanup():
	g.physics.stalk_enable(false)
	if is_instance_valid(actor):actor.hide()
