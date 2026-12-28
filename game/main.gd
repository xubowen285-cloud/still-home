extends Node3D

const HUD = preload('res://hud.gd')
const Physics = preload('res://collision.gd')
const Lighting = preload('res://lighting.gd')
const Sound = preload('res://sound.gd')
const Cast = preload('res://grandma.gd')
const FACE:=Vector3(-3.08,1.49,2.12)
const PHOTO:=Vector3(0,1.53,-4.61)
const GATE:=Vector3(0,1.32,8.11)
const MEMORIES:={
	'coffin':[Vector3(2.12,1.05,-3.36),'看棺木','棺盖还没钉上。'],
	'radio':[Vector3(-3.02,1.19,-4.31),'看收音机','那盘磁带上，是奶奶写的两个字。　「回家」'],
	'tv':[Vector3(-2.91,1.16,-2.2),'看老电视','屏幕上，还留着小时候我拿钥匙划的印子。'],
	'well':[Vector3(3.2,1.02,2.55),'看压水井','我小时候够不着，奶奶总要搬个小凳子来。'],
	'window':[Vector3(-2.04,1.43,1.96),'听窗里面','有人在里面切菜。']
}
var mode:='title'
var back:='title'
var world:=Node3D.new()
var body:=CharacterBody3D.new()
var head:=Node3D.new()
var cam:=Camera3D.new()
var hud:=HUD.new()
var light:=Lighting.new()
var sound:=Sound.new()
var cast:=Cast.new()
var incense:=preload('res://incense.gd').new()
var physics:=Physics.new()
var house:Node3D
var village=preload('res://village.gd').new()
var memory_chain
var supper_called=false
var arrival:=preload('res://old_house.gd').new()
var leaf_l:Node3D
var leaf_r:Node3D
var east_pane:Node3D
var east_rest:=0.0
var chapter_models:={}
var volume:=0.8
const MIX_KEYS=['amb','fx','voice','music']
var channels:=[1.,1.,1.,1.]
var calm:=false
var quality:=2
var sensitivity:=1.0
var sway:=true
var action:=''
var elapsed:=0.0
var walk:=0.0
var step_dist:=0.0
var roll:=0.0
var pitch:=0.0
var gate_open:=false
var opening:=false
var seen:=false
var prayed:=false
var greeted:=false
var can_call:=false
var calling:=false
var dialing:=false
var attempt:=0
var secret
var test_sprint=false
var stride=preload('res://stride.gd').new()
var shop_shock=preload('res://shop_shock.gd').new()
var shock=preload('res://shock_stage.gd').new()
var dread=preload('res://dread_mix.gd').new()
var answered:=false
var in_yard:=false
var bow:=0.0
var last_hint:=0.0
var photo_time:=0.0
var after_call:=0.0
var window_time:=0.0
var lifted:=false
var blade_down=false
var visited:={}
var title_time:=0.0
var testing:=false
var test_motion:=Vector2.ZERO
var helped:={}
var read_once:=false
var active:=false
var start_time:=0
var freeze_look:=false


const TITLES=['','回家','陪她吃饭','守灵','旧录像','装睡','天亮']
const SCRIPTS=['','','supper','supper','tape','sleep','dawn']
var book=preload('res://night_book.gd').new()
var part
var chapter_id=1
var trace={'suspicion':0}
var locked=false
var ambient=true
var changing=false
var history_page=0
var save_error=false
var cross=0.0
func chapter_title():
	return '第'+ '〇一二三四五六'[chapter_id]+'章　'+TITLES[chapter_id]
func title_choices():
	var items=[]
	if not book.entry.is_empty():items.append('继续　·　'+TITLES[book.entry.chapter])
	if not book.extra.is_empty():items.append('续玩　·　'+TITLES[book.extra.chapter])
	items.append_array(['推门回家','从晚饭开始'])
	if not book.history.is_empty():items.append('重玩装睡')
	items.append_array(['设　　置','离　　开'])
	return items
func start_from(ch:int,data:Dictionary):
	set_mode('play')
	start_time=Time.get_ticks_msec()
	active=true
	trace=data.duplicate(true)
	if not trace.has('suspicion'):trace.suspicion=0
	read_once=true
	_enter(ch)
func place(feet:Vector3,at:Vector3):
	locked=false
	body.position=feet
	body.velocity=Vector3.ZERO
	cam.transform=Transform3D.IDENTITY
	cam.fov=66
	cam.current=true
	head.position=Vector3(0,1.61,0)
	var v=cam.global_position.direction_to(at)
	body.rotation=Vector3(0,atan2(-v.x,-v.z),0)
	pitch=asin(v.y)
	head.rotation=Vector3(pitch,0,0)
	roll=0.
	bow=0.
func _enter(ch:int,continuous:=false):
	var feet=body.global_transform
	var eyes=head.transform
	var view=cam.transform
	var lens=cam.fov
	var tilt=pitch
	var prior_gate=gate_open
	secret=null
	if not continuous:stride.reset()
	else:stride.sprint=false
	physics.stalk_enable(false)
	if is_instance_valid(part):
		if part.has_method('cleanup'):part.cleanup()
		part.free()
		part=null
	if has_node('HorrorDirector'):get_node('HorrorDirector').free()
	if ch>=5 and is_instance_valid(arrival):arrival.reset()
	preload('res://horror_director/home_bridge.gd').restore_props(house,physics,trace)
	chapter_id=ch
	if physics.has_method('set_cover_active'):physics.set_cover_active(ch==1)
	village.visible=ch<5 or ch==6
	if village.switch:village.toggle(trace.get('yard_power',true),false)
	calling=false
	can_call=false
	answered=false
	gate_open=true
	leaf_l.rotation.y=PI*.495
	leaf_r.rotation.y=-PI*.495
	physics.set_gate_open(true)
	cast.hide()
	cast.set_process(false)
	house.show()
	incense.show()
	light.show()
	light.phone=false
	light.dusk=0.
	light.set_process(true)
	cam.environment=null
	ambient=ch<5
	if ambient:sound.space(body.position,false,0.)
	if not ambient:sound.stop_all()
	place(Vector3(0,.05,4.6),Vector3(0,1.37,-1.5))
	if east_pane and trace.has('window_angle'):east_pane.rotation.y=trace.window_angle
	if trace.get('prayed',false) and not incense._offered:incense.offer()
	hud.phone=false
	hud.hint=''
	hud.call=''
	hud.sub_left=0
	hud.sub=''
	hud.chapter=5.5
	hud.show_help=0
	hud.fade=1
	changing=false
	action=''
	cross=0
	part=load('res://'+SCRIPTS[ch]+'.gd').new()
	world.add_child(part)
	part.setup(self,ch)
	if continuous:
		body.global_transform=feet;head.transform=eyes;cam.transform=view;cam.fov=lens;pitch=tilt;hud.fade=0.
		gate_open=prior_gate;physics.set_gate_open(gate_open)
		leaf_l.rotation.y=PI*.495 if gate_open else 0.;leaf_r.rotation.y=-leaf_l.rotation.y
		if testing:print('SEAM ',ch,' feet=',body.position,' rotation=',body.rotation,' fade=',hud.fade)
	else:world.create_tween().tween_property(hud,'fade',0.,.95)
	if testing:print('CHAPTER ',ch,' ',TITLES[ch])
func next_chapter():
	if changing or mode!='play':return
	if chapter_id==1:
		if has_node('HorrorDirector'):get_node('HorrorDirector').retain_props(trace)
		trace.seen=seen
		trace.prayed=prayed
		trace.visited=visited.duplicate(true)
		if east_pane:trace.window_angle=east_pane.rotation.y
	changing=true
	cross=0.
	hud.hint=''
	if part and part.has_method('suspend'):part.suspend()
func _cross(dt):
	if chapter_id in [1,2]:
		save_error=not book.checkpoint(chapter_id+1,trace)
		_enter(chapter_id+1,true)
		return
	cross+=dt
	hud.fade=minf(1.,cross/.68)
	if cross<.85:return
	if chapter_id==6:
		save_error=not book.finish(trace.get('replaced'))
		changing=false
		hud.fade=0.
		hud.credits=0
		set_mode('end')
	else:
		save_error=not book.checkpoint(chapter_id+1,trace)
		_enter(chapter_id+1)
func _title_pick(i):
	var label=title_choices()[i]
	if label.begins_with('续玩'):
		book.standalone=true
		start_from(book.extra.chapter,book.extra.state)
		return
	match label:
		'推门回家':
			if book.entry.is_empty():begin()
			else:set_mode('confirm')
		'从晚饭开始':
			if book.extra.is_empty():
				book.standalone=true
				start_from(2,{'prayed':true,'seen':true})
			else:set_mode('restart_meal')
		'重玩装睡':
			history_page=0
			set_mode('history')
		'设　　置':
			back=mode
			set_mode('settings')
		'离　　开':get_tree().quit()
		_:
			book.prior=book.entry.get('before',{}).duplicate(true)
			start_from(book.entry.chapter,book.entry.state)
func history_choices():
	var lines=[]
	var n=book.history.size()
	for i in range(history_page*5,mini(n,history_page*5+5)):
		lines.append('%s　 第 %d 轮'%[book.history[i].date,n-i])
	if n>5:lines.append('换页　 %d / %d'%[history_page+1,ceili(n/5.)])
	lines.append('返　　回')
	return lines

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	testing='--walk-test' in OS.get_cmdline_user_args() or '--night-test' in OS.get_cmdline_user_args()
	book.open(testing)
	if get_tree().has_meta('chapter_models'):
		chapter_models=get_tree().get_meta('chapter_models')
		get_tree().remove_meta('chapter_models')
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.setup(self)
	world.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.add_child(light)
	world.add_child(sound)
	load_prefs()
	house=load('res://assets/homestead.glb').instantiate()
	world.add_child(house)
	world.add_child(incense)
	incense.build(house)
	world.add_child(physics)
	physics.build(house)
	world.add_child(village)
	village.build(self)
	if ResourceLoader.exists('res://house_memory.gd'):
		memory_chain=load('res://house_memory.gd').new()
		world.add_child(memory_chain);memory_chain.setup(self)
	leaf_l=house.find_child('C03_Gate-1',true,false)
	leaf_r=house.find_child('C03_Gate1',true,false)
	east_pane=house.find_child('A05_Window1_Left',true,false)
	if east_pane:east_rest=east_pane.rotation.y
	# The interior bar is off the door when the child comes home.
	var bar=house.find_child('C04_SlideBolt',true,false)
	if bar:bar.visible=false
	world.add_child(body)
	var shell:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.radius=0.23
	cap.height=1.70
	shell.shape=cap
	shell.position.y=.85
	body.add_child(shell)
	body.floor_snap_length=0.25
	body.floor_constant_speed=true
	body.position=Vector3(0,0.04,11.84)
	body.add_child(head)
	head.position.y=1.61
	head.add_child(cam)
	cam.near=.031
	cam.far=100.0
	cam.current=true
	cam.fov=62
	world.add_child(cast)
	preload('res://wardrobe.gd').fit(cast.actor)
	cast.bind_kitchen(house)
	preload('res://supper_actor.gd').scar(cast)
	light.add_child(arrival)
	arrival.build(self)
	world.add_child(shock);shock.setup(self)
	world.add_child(dread);dread.setup(self)
	cast.chop.connect(on_chop)
	cast.speak.connect(on_speak)
	if not has_node('HorrorDirector'):
		var director=preload('res://horror_director/home_bridge.gd').new()
		director.name='HorrorDirector'
		add_child(director)
	if '--capture-frames' in OS.get_cmdline_user_args() and DisplayServer.get_name()!='headless':
		add_child(load('res://frame_trace.gd').new())
	set_mode('title')
	hud.fade=1.0
	create_tween().tween_property(hud,'fade',0.0,1.15)
	if get_tree().has_meta('again'):
		get_tree().remove_meta('again')
		begin()
	elif testing:
		var test=load('res://night_test.gd' if '--night-test' in OS.get_cmdline_user_args() else 'res://walk_test.gd').new()
		add_child(test)
		test.call_deferred('run',self)

func load_prefs():
	var prefs=ConfigFile.new()
	if not testing and prefs.load('user://options.cfg')==OK:
		volume=clampf(prefs.get_value('play','volume',.8),0,1)
		sensitivity=clampf(prefs.get_value('play','mouse',1.0),.3,2.5)
		light.brightness=clampf(prefs.get_value('play','exposure',1.0),.6,1.8)
		sway=prefs.get_value('play','sway',true)
		calm=prefs.get_value('play','calm',false)
		quality=clampi(int(prefs.get_value('play','quality',2)),0,2)
		for i in MIX_KEYS.size():
			channels[i]=clampf(prefs.get_value('play',MIX_KEYS[i],1.),0.,1.)
		if not prefs.get_value('play','full',true): fullscreen(false)
	if testing:
		if '--medium' in OS.get_cmdline_user_args():quality=1
		if '--low' in OS.get_cmdline_user_args():quality=0
	apply_quality()
	for i in MIX_KEYS.size():sound.level(MIX_KEYS[i],channels[i])
	light.calm=calm
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.00001)))

func save_prefs():
	if testing:return
	var prefs=ConfigFile.new()
	prefs.set_value('play','calm',calm)
	prefs.set_value('play','quality',quality)
	for i in MIX_KEYS.size():prefs.set_value('play',MIX_KEYS[i],channels[i])
	for pair in [['volume',volume],['mouse',sensitivity],['exposure',light.brightness],['sway',sway],['full',get_window().mode!=Window.MODE_WINDOWED]]:
		prefs.set_value('play',pair[0],pair[1])
	prefs.save('user://options.cfg')

func apply_quality():
	# Keep all story lights, fog, reflections and actors. Only sampling changes.
	var vp:=get_viewport()
	vp.msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size=2048 if quality==0 else 4096
	if testing:print('QUALITY ',quality,' MSAA ',vp.msaa_3d,' shadow ',vp.positional_shadow_atlas_size,' scale ',vp.scaling_3d_scale)

func fullscreen(on):
	if on:get_window().mode=Window.MODE_FULLSCREEN
	else:
		get_window().mode=Window.MODE_WINDOWED
		var box=DisplayServer.screen_get_usable_rect(get_window().current_screen)
		get_window().size=Vector2i(1280,720).min(box.size-Vector2i(56,78))
		get_window().position=box.position+(box.size-get_window().size)/2

func value_text(i:int):
	if i>=5 and i<9:return str(roundi(channels[i-5]*100))+'%'
	if i==9:return '开' if calm else '关'
	if i==10:return ['低','中','高'][quality]
	return [str(roundi(volume*100))+'%',str(roundi(light.brightness*100))+'%','%.1f'%sensitivity,'开' if sway else '关','开' if get_window().mode!=Window.MODE_WINDOWED else '关'][i]

func set_mode(next:String):
	if next=='pause' and part and part.has_method('suspend'):part.suspend()
	mode=next
	hud.sel=0
	get_tree().paused=mode in ['pause','settings','end']
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=='play' and not testing else Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()

func reload(again):
	if again:get_tree().set_meta('again',true)
	get_tree().set_meta('chapter_models',chapter_models)
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

func choose(i:int,signum:int):
	match mode:
		'title':_title_pick(i)
		'restart_meal':
			if i==0:set_mode('title')
			else:
				book.standalone=true
				start_from(2,{'prayed':true,'seen':true})
		'confirm':
			if i==0:set_mode('title')
			else:begin()
		'history':
			var n=history_choices().size()
			if i==n-1:set_mode('title')
			elif i==n-2 and book.history.size()>5:
				history_page=(history_page+1)%ceili(book.history.size()/5.)
				hud.sel=0
			else:
				book.replay=true
				start_from(5,book.history[history_page*5+i].state)
		'pause':
			if i==0:set_mode('play')
			elif i==1:
				back=mode
				set_mode('settings')
			elif i==2:reload(chapter_id==1)
			elif i==3 and chapter_id==1:reload(false)
			else:get_tree().quit()
		'settings':
			match i:
				0:
					volume=clampf(volume+signum*0.1,0.0,1.0)
					AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.00001)))
				1:light.brightness=clampf(light.brightness+signum*0.1,0.6,1.8)
				2:sensitivity=clampf(sensitivity+signum*0.1,0.3,2.5)
				3:sway=not sway
				4:fullscreen(get_window().mode==Window.MODE_WINDOWED)
				5,6,7,8:
					channels[i-5]=clampf(channels[i-5]+signum*.1,0.,1.)
					sound.level(MIX_KEYS[i-5],channels[i-5])
				9:
					calm=not calm
					light.calm=calm
				10:
					quality=posmod(quality+signum,3)
					apply_quality()
				11:set_mode(back)
			save_prefs()
		'end':
			if i==2:get_tree().quit()
			else:reload(i==0)

func _gate_opened():
	physics.set_gate_open(true)
	gate_open=true
	opening=false

func begin():
	body.position=village.ENTRANCE
	body.velocity=Vector3.ZERO
	set_mode('play')
	cam.transform=Transform3D.IDENTITY
	body.rotation.y=0
	pitch=-.045
	head.rotation.x=pitch
	cam.fov=66
	hud.phone=true
	sound.play('buzz',-8)
	start_time=Time.get_ticks_msec()
	active=true

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=='play' and not testing and is_inside_tree():set_mode('pause')

func _input(e):
	if not is_node_ready():return
	var key=0
	if e is InputEventKey and e.pressed and not e.echo:key=e.keycode
	if key==KEY_F11:
		fullscreen(get_window().mode==Window.MODE_WINDOWED)
		save_prefs()
		return
	if key==KEY_ESCAPE:
		if mode in ['history','confirm','restart_meal']:set_mode('title')
		elif mode=='settings':set_mode(back)
		elif mode=='play' and hud.phone:close_phone()
		elif mode=='play':set_mode('pause')
		elif mode=='pause':set_mode('play')
		elif mode=='end':reload(false)
		return
	if mode!='play':
		hud.menu_input(e)
		return
	var interact=key in [KEY_E,KEY_ENTER,KEY_SPACE] or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed)
	if changing:return
	if part:
		if chapter_id==2 and interact and memory_chain and memory_chain.use():return
		if key==KEY_H:part.guide();return
		if part.handle(e):return
		if interact:part.use();return
		if locked or e is not InputEventMouseMotion:return
	if hud.phone:
		if interact or key==KEY_TAB:close_phone()
		return
	if key and village.switch and village.repair.input(key):return
	if key and village.switch and village.bus_ticket.input(key):return
	if secret and secret.input(key):
		if key==KEY_F and calling:
			village.bus_ticket.unfolded=false
			village.repair.open=false
		return
	if e is InputEventMouseMotion and not testing:
		var factor=.00205*sensitivity*cam.fov/66.0
		body.rotate_y(-e.screen_relative.x*factor)
		pitch=clampf(pitch-e.screen_relative.y*factor,-1.4,1.41)
	if key==KEY_TAB and not calling and (not greeted or can_call):hud.phone=true
	if key==KEY_H and not calling and (not greeted or can_call or (answered and hud.sub_left<=0.)):guide()
	if interact:use()

func close_phone():
	hud.phone=false
	if not read_once:
		read_once=true
		hud.show_help=6.0
		hud.chapter=5.5

func later(seconds:float):return get_tree().create_timer(seconds,false).timeout

# Use room footprints independently of story triggers and sound loading.
func _outdoors(p:Vector3) -> bool:
	if chapter_id==4 and part and part.state=='bedroom':return false
	# Homestead wall centres in world X/Z. The porch and east passage are outside.
	if absf(p.x)<=3.72 and p.z>=-4.92 and p.z<=.12:return false
	if p.x>=-5.02 and p.x<=-2.05 and p.z>=1.0 and p.z<=5.5:return false
	# village._home records [x, z, width, depth, open, sign].
	for lot in village.addresses:
		if lot[4] and absf(p.x-lot[0])<=lot[2]*.5 and absf(p.z-lot[1])<=lot[3]*.5:
			return false
	return true

func _physics_process(dt):
	if mode!='play' or hud.phone or locked or changing:return
	var axis=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	if secret and secret.mode=='caught':return
	if testing:axis=test_motion
	var v=body.basis*Vector3(axis.x,0,axis.y)
	var crossing=part.get('escape') if chapter_id==3 and part else null
	var tape_low=chapter_id==4 and part and part.puzzle and part.puzzle.crouch
	var low=(secret and secret.crouch) or (crossing and crossing.crouch) or tape_low
	var outdoor=_outdoors(body.position)
	var run=test_sprint if testing else Input.is_physical_key_pressed(KEY_SHIFT)
	var zoom=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not testing
	var pace=stride.speed(axis,run and not zoom,low,outdoor,calling)
	if zoom:pace*=.55
	if crossing and crossing.crouch:pace=minf(pace,.54)
	if tape_low:pace=minf(pace,.73)
	var flat=Vector2(body.velocity.x,body.velocity.z).move_toward(Vector2(v.x,v.z)*pace,dt*(24. if axis.is_zero_approx() else 13.))
	body.velocity=Vector3(flat.x,-2.1 if body.is_on_floor() else body.velocity.y-12.0*dt,flat.y)
	var prev=body.position
	body.move_and_slide()
	var moved=Vector2(body.position.x-prev.x,body.position.z-prev.z).length()
	stride.commit(moved,dt)
	if secret:secret.sprint=stride.sprint
	step_dist+=moved
	walk+=moved*5.1
	if step_dist>.61:
		step_dist-=.61
		if crossing:crossing.footstep()
		elif tape_low:sound.play('step_wood',-21.,body.position+Vector3.UP*.11,.87)
		elif secret:
			secret.footstep()
			if secret.crouch:sound.play('step_wood' if body.position.z<.25 else 'step_cement',-21.,body.position+Vector3.UP*.11,.87)
			else:sound.step(body.position.z<.25)
		else:sound.step(body.position.z<.25)
	roll=lerpf(roll,clampf(moved/dt,0,1) if sway else 0.,minf(dt*6.,1.))

func _process(dt):
	hud.tick(dt)
	if mode=='title':
		title_time+=dt
		cam.global_position=Vector3(2.06+.045*sin(title_time*.31),1.51,12.08)
		cam.look_at(Vector3(-1.92,1.32,8.16))
		return
	if mode!='play':return
	if changing:_cross(dt);return
	if ambient:sound.space(body.position,chapter_id==1 and (calling or (greeted and not can_call)) and not answered,dt)
	if sound.loaded:
		sound.portal('gate',absf(leaf_l.rotation.y)/(PI*.495))
		if east_pane:sound.portal('east',absf(sin(east_pane.rotation.y-east_rest)))
	if hud.phone:return
	if village.switch:village.tick(dt)
	if memory_chain:memory_chain.tick(dt)
	elapsed+=dt
	if locked and part:
		stride.sprint=false
		part.tick(dt)
		shock.tick(dt);shop_shock.tick(dt,shock.busy);dread.tick(dt,shock.busy or shop_shock.busy)
		return
	var height=.805 if secret and secret.crouch else 1.61
	if chapter_id==3 and part and part.get('escape') and part.escape.crouch:height=.52
	head.position.y=move_toward(head.position.y,height+roll*.022*sin(walk*2.0)+.003*sin(elapsed*2.5)-bow*.08,3.6*dt)
	head.rotation.x=pitch-bow*.19
	cam.rotation.z=.005*roll*sin(walk)
	cam.position.x=.019*roll*cos(walk)
	var zoom=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not testing
	cam.fov=lerpf(cam.fov,39.0 if zoom else 66.0,1.0-exp(-dt*8.0))
	if part:
		part.tick(dt)
		if chapter_id==2 and memory_chain and memory_chain.hint()!='':hud.hint=memory_chain.hint()
	else:update_story(dt)
	shock.tick(dt);shop_shock.tick(dt,shock.busy);dread.tick(dt,shock.busy or shop_shock.busy)

func faces(at:Vector3,amount:float):return -cam.global_basis.z.dot(cam.global_position.direction_to(at))>amount

func update_story(dt):
	if secret:
		secret.tick(dt)
		if secret.mode=='caught':
			action='';hud.hint='';return
	var p=body.position
	in_yard=p.z>1.25 and p.z<7.85 and p.x> -1.42 and p.x<4.91 and Vector2(p.x+2.04,p.z-2.1).length()>2.65
	if p.z< -0.38 and absf(p.x)<3.55 and not seen and faces(PHOTO,.91):
		photo_time+=dt
		if photo_time>.65:
			seen=true
			last_hint=elapsed
			if not greeted and hud.sub_left<=0:hud.say('奶奶。　我回来了。',3.2)
	if not greeted and p.x> -4.9 and p.x< -1.96 and p.z>1.1 and p.z<5.6:
		if faces(FACE,.56):
			greeted=true
			hud.sub_left=0
			cast.greet()
	if not greeted and p.z<0.1 and absf(p.x)<3.55 and not visited.has('hall'):
		visited.hall=true
		last_hint=elapsed
	if in_yard and not visited.has('yard'):
		visited.yard=true
		last_hint=elapsed
	if not calling and elapsed-last_hint>32.0 and hud.sub_left<=0 and (not greeted or can_call) and not opening:
		var stage='phone' if can_call else 'kitchen' if seen else 'portrait' if visited.has('hall') else 'yard' if gate_open else 'gate'
		if not helped.has(stage):
			helped[stage]=true
			guide()
	if greeted and not blade_down and cast.turn>=.46:
		blade_down=true;sound.play('blade_rest',-6.,Vector3(-3.068,.942,1.55))
		if hud.sub_left<=0. and not calling and not hud.phone and cast.turn<1.:hud.say('灶房的切菜声停了。',1.4)
	if greeted and not lifted and cast.turn>1.23:
		lifted=true
		sound.play('bowl',-11,Cast.BOWL)
	if answered:
		after_call+=dt
		window_time=window_time+dt if in_yard and Vector2(body.velocity.x,body.velocity.z).length()<.34 and faces(Vector3(-2.04,1.6,2.0),.956) else 0.0
		if after_call>2.25 and window_time>.52 and not supper_called:
			supper_called=true
			sound.play('bowl',-4,Vector3(-1.32,1.,-2.41));hud.say('堂屋里传来碗筷声。该过去吃饭了。',3.45)
		if supper_called and p.z<-.68 and absf(p.x)<.55:
			end_chapter();return
	action=''
	hud.hint=''
	if calling:return
	if secret and (answered or secret.alert):
		if answered and village.hint()!='' and village.cursor=='power':action='lane';hud.hint=village.hint();return
		hud.hint=secret.hint();return
	if memory_chain:
		hud.hint=memory_chain.hint()
		if hud.hint!='':action='memory';return
	if village.switch:
		hud.hint=village.hint()
		if hud.hint!='':action='lane';return
	if not secret and not gate_open and not opening and absf(p.x)<1.64 and absf(p.z-8.1)<2.1 and faces(GATE,.57):
		action='gate'
		hud.hint='E　推开院门'
	elif p.z< -1.78 and absf(p.x)<1.38 and faces(PHOTO,.71) and not prayed and (not greeted or can_call):
		action='altar'
		hud.hint='E　上香祭拜'
	elif not greeted or can_call:
		for id in MEMORIES:
			var info=MEMORIES[id]
			if id=='window' and (p.x< -1.92 or greeted):continue
			if p.distance_to(info[0])<1.95 and faces(info[0],.86):
				action=id
				hud.hint='E　'+info[1]
				break
	if secret and can_call:
		if action=='':hud.hint=secret.hint()
		else:hud.hint+='　　 F　给爸打电话'

func guide():
	last_hint=elapsed
	if supper_called:hud.say('穿过院子，走进挂遗像的堂屋。',3.6)
	elif secret and answered:hud.say('回到院里，朝西边亮着灯的灶房看。',4.)
	elif secret and secret.alert:hud.say('穿过门洞立刻拐弯，按 C 蹲下。等脚步远了再拨。',4.5)
	elif secret:hud.say('躲到堂屋门后，或走到院门外。F 拨号，Tab 挂断。',4.5)
	elif body.position.z>13.:hud.say('沿路灯走过老槐树。前面挂红对联的院门就是家。',4.45)
	elif not gate_open and body.position.z>8.:hud.say('走到老宅的木门前，按 E 推门。')
	elif not greeted and body.position.x< -1.96 and body.position.z>1.1:hud.say('灶台前……有人。',3.6)
	elif not seen and not greeted and visited.has('hall'):hud.say('看看堂屋供桌上方的遗像。',4.0)
	elif not seen and not greeted:hud.say('正对院门的堂屋亮着灯。西边有人切菜。',4)
	elif not greeted:hud.say('切菜声……从院子西边亮灯的灶房里传出来的。',4.5)

func use():
	if mode!='play' or hud.phone or calling:return
	if greeted and not secret and hud.sub_left>0.:return
	if action!='':last_hint=elapsed
	match action:
		'lane':village.use()
		'memory':memory_chain.use()
		'gate':
			if opening or gate_open:return
			opening=true
			sound.play('gate',-4.0,GATE)
			var tw=world.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(leaf_l,'rotation:y',PI*.495,1.38)
			tw.tween_property(leaf_r,'rotation:y',-PI*.495,1.21).set_delay(.18)
			tw.finished.connect(_gate_opened,CONNECT_ONE_SHOT)
		'altar':
			if prayed:return
			seen=true
			prayed=true
			incense.offer()
			sound.play('incense',-5,Vector3(0,1.25,-4.1))
			var tw=world.create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_property(self,'bow',1.0,.72)
			tw.tween_interval(1.3)
			tw.tween_property(self,'bow',0.,.95)
			if not greeted:hud.say('奶奶，香给你续上了。',4.0)
		_:
			if MEMORIES.has(action):
				if not visited.has(action):
					var cue={'radio':'radio_key','tv':'tv','coffin':'coffin','well':'pump','window':'window'}
					sound.play(cue[action],-10,MEMORIES[action][0])
				hud.say(MEMORIES[action][2],4.0)
				visited[action]=true

func on_chop():
	if active and (gate_open or in_yard or body.position.distance_to(FACE)<5.):sound.chop()

func on_speak():
	cast.set_speaking(true)
	sound.play('grandma',0,FACE)
	hud.say('奶奶　「回来啦，饿不饿？」',sound.length('grandma')+.95)
	await later(sound.length('grandma'))
	cast.set_speaking(false)
	await later(2.25)
	if not seen:hud.say('爸明明说，奶奶今早走了。',3.7)
	else:hud.say('可堂屋里那张遗像……',3.7)
	await later(4.1)
	can_call=true
	last_hint=elapsed
	secret=preload('res://village_pursuit.gd').new()
	secret.begin(self)
	hud.say('得给爸打个电话。不能让她看见。',4.4)

func end_chapter():
	answered=false
	next_chapter()
