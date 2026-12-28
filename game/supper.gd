extends 'res://supper_room.gd'
# Second and third chapters share the same table, rebuilt for direct chapter loads.
const STEPS=[
	['把饭碗递给奶奶','夹一块菜给她','看着她吃一口','按电视开关','弯腰捡起筷子','按住 E　勾住她的小指','把碗筷收在一起','帮奶奶抬桌避风'],
	['给奶奶添香','给长明灯续油','扣紧东边的窗','试一试堂屋门','按住 E　推开棺盖','俯身看她的右手','回到饭桌前','接过铜钥匙']]
const GUIDES=[
	['饭桌上靠右的蓝花碗，还没递给奶奶。','看向桌心那碗热菜。','她把筷子送到嘴边了。靠近，看看她。','转身去按西墙那台老电视。','筷子掉在桌子靠门那一边的地上。','看着她伸来的手，按住 E，别急着松开。','收起靠门一侧的饭碗。','扶住靠门这侧的桌沿，一起往里挪。'],
	['遗像下面的香快燃完了。','长明灯在香炉右手边。','背对遗像，左手那扇窗在响。','去堂屋门口摸一摸门扇。','遗像右边的棺盖，还没钉。一直按住 E。','靠近棺材，低头看她右手手背。','那边又响起了筷子声。回电视旁的饭桌。','她把钥匙递到了桌子上方。']]
const DURATIONS=[[1.65,1.65,4.2,2.15,5.6,1.3,1.6,5.15],[1.65,1.58,1.14,1.36,1.12,3.55,4.52,4.62]]
const DROP=Vector3(-1.11,.196,-1.61)
const FACE=Vector3(-1.38,1.265,-2.49)
const HAND=Vector3(-1.38,.986,-2.18)
const INCENSE=Vector3(0,1.37,-4.061)
const OIL=Vector3(.32,1.215,-4.027)
const WINDOW=Vector3(1.94,1.65,.021)
const DOOR=Vector3(.69,1.29,-.47)
const SCAR=Vector3(2.27,.963,-3.59)
const BOWL=Vector3(-.156,0,-.218)
const MOUTHFUL=Vector3(0,.083,0)
var step:int=0
var busy:float=0.
var wake:=false
var escape
var trial

func _physics_process(dt:float):
	if escape:escape.tick(dt)

func cleanup():
	if escape:escape.cleanup()
	if trial:trial.suspend()
	super.cleanup()

var chapter_index:=0
var elapsed:=0.
var anim:=0.
var wait:=0.
var held:=false
var hold:=0.
var old_view:Transform3D
var old_fov:float
var events:={}
var tv_on:=false
var turn_to_tv:=0.
var threshold:=1.35
var eating:=0.
var bottle:Node3D
var oil_light:OmniLight3D

func setup(host,chapter:int):
	g=host
	wake=chapter==3
	chapter_index=1 if wake else 0
	threshold=1.55 if wake else 1.35
	build_room(wake)
	granny.food_point=T+BOWL+MOUTHFUL
	granny.sticks_rest=T+Vector3(-.329,.004,-.228)
	granny.take_food=1. if wake else 0.
	if wake:
		rice.position=BOWL
		bottle=Node3D.new()
		add_child(bottle)
		tube(bottle,Vector3(0,.077,0),.036,.145,'58311c',.029)
		tube(bottle,Vector3(0,.158,0),.026,.038,'876134',.013)
		tube(bottle,Vector3(0,.199,0),.012,.046,'4a2f1b')
		bottle.position=Vector3(.782,1.082,-4.17)
		oil_light=OmniLight3D.new()
		add_child(oil_light)
		oil_light.position=OIL+Vector3(0,.125,.046)
		oil_light.light_color=Color('ff9f55')
		oil_light.light_energy=0
		oil_light.omni_range=1.4
		g.place(Vector3(-.032,.192,-1.84),INCENSE)
		g.hud.say('灯芯快烧干了。得添一炷香，守到天亮。',3.5)
	else:
		trial=preload('res://supper_trial.gd').new()
		trial.begin(self)
		g.place(Vector3(-.41,.192,-.962),T)
		g.hud.say('那张小饭桌，又摆到了电视机旁。',3.2)
	granny.pose(0,0,0,0,0,0,0,0)

func target()->Vector3:
	if wake:return [INCENSE,OIL,WINDOW,DOOR,GRAVE+Vector3(0,.19,.27),corpse.mark.global_position,FACE,HAND][mini(step,7)]
	return [T+Vector3(.265,.09,.195),T+Vector3(-.212,.07,.058),FACE,SCREEN,DROP,HAND,T+Vector3(.047,.1,.254),T+Vector3(0,0,.36)][mini(step,7)]

func spot()->Vector3:
	if wake:
		match step:
			0,1:return Vector3(0,.19,-3.08)
			2:return Vector3(1.86,.19,-.951)
			3:return Vector3(.11,.19,-1.19)
			4,5:return Vector3(2.21,.19,-2.81)
	elif step==3:return Vector3(-2.514,.19,-1.413)
	return Vector3(-1.344,.19,-1.32)

func hold_step():return step==(4 if wake else 5)

func sees(point:Vector3,reach:float,cosine:float)->bool:
	var delta:Vector3=point-g.cam.global_position
	return delta.length()<reach and -g.cam.global_basis.z.dot(delta.normalized())>cosine

func available():
	if escape:return false
	if wake and step==5:return busy<=0 and g.body.position.z> -3.3 and sees(corpse.mark.global_position,1.79,.94)
	if busy>0 or step>=8:return false
	if trial and step==4:return trial.focus()!=''
	if not wake and step==5 and g.locked:return true
	if g.body.position.z>.04:return false
	return sees(target(),2.1 if step!=4 else 2.32,.66 if not wake and step==4 else .78)

func extra():
	if busy>0 or g.locked:return ''
	if not wake and step>=4 and not g.trace.get('tv_shadow',false) and sees(SCREEN,1.6,.94):return '细看荧屏反光'
	if not g.trace.get('rouge',false) and sees(BASIN,1.75,.91):return '查看盆边的毛巾'
	return ''

func guide():
	if escape:escape.guide();return
	if trial and step==4 and busy<=0:trial.guide();return
	if step<8 and busy<=0:g.hud.say(GUIDES[chapter_index][step],3.3)

func use():
	if escape:return
	if busy>0 or step>=8:return
	if trial and step==4 and trial.focus()!='':
		trial.update(0.,true)
		return
	if not available():
		match extra():
			'细看荧屏反光':
				g.trace.tv_shadow=true
				g.trace.suspicion=int(g.trace.get('suspicion',0))+1
				g.hud.say('屏幕里，桌边只映着我一个人。')
			'查看盆边的毛巾':
				g.trace.rouge=true
				g.trace.suspicion=int(g.trace.get('suspicion',0))+1
				g.hud.say('毛巾上有两抹胭脂。给奶奶上寿妆那天，用的就是这个颜色。',4.1)
			_:guide()
		return
	if hold_step():
		held=true
		if wake and hold<=0:audio('coffin',target(),-4)
		return
	start_action()

func handle(e:InputEvent)->bool:
	if escape:return escape.handle(e)
	if (e is InputEventKey and e.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
		if not e.pressed:held=false
	return false

func suspend():
	held=false
	hold=0
	if trial and step==4 and busy<=0:trial.suspend()
	if wake and step==4 and busy<=0:open_lid(0.)

func paint(h,c:Vector2):
	if escape:escape.paint(h,c);return
	if hold>0 and busy<=0:h.draw_arc(c,19,-PI/2,-PI/2+TAU*hold/threshold,40,Color('edcf92'),3,true)

func audio(id:String,at:Vector3,db:float=-5):
	g.sound.play(id,db,at)

func start_action():
	held=false
	busy=DURATIONS[chapter_index][step]
	anim=0
	wait=0
	events.clear()
	if not g.locked or wake:
		old_view=g.cam.global_transform
		old_fov=g.cam.fov
	g.locked=true
	g.hud.hint=''
	if wake:
		match step:
			0:audio('incense',INCENSE)
			1:audio('oil',OIL)
			2:audio('window',WINDOW)
			3:audio('wood_tick',DOOR)
			5:
				g.trace.burn=true
				step=6
				busy=0.
				g.locked=false
				escape=preload('res://wake_escape.gd').new()
				escape.begin(self)
				return
			6:audio('chopsticks',HAND)
			7:audio('keys',HAND)
	else:
		match step:
			0,6:audio('bowl',T)
			1:audio('chopsticks',T)
			3:
				audio('tv',SCREEN)
				start_tv()
				tv_on=true
			4,5:audio('sleeve',HAND)
			7:audio('table_drag',T)

func once(id:String,at:float)->bool:
	if anim<at or events.has(id):return false
	events[id]=true
	return true

func focus(pos:Vector3,at:Vector3,fov:float,stay:=false):
	var mix:=smoothstep(0,.56,anim)*(1.0 if stay else smoothstep(0,.48,busy))
	if not wake and step==5:mix=smoothstep(0,.71,busy)
	var shot:=Transform3D(Basis.looking_at((at-pos).normalized()),pos)
	g.cam.global_transform=old_view.interpolate_with(shot,mix)
	g.cam.fov=lerpf(old_fov,fov,mix)

func tick(dt:float):
	if escape:return
	elapsed+=dt
	if step>=8:return
	if tv_on:
		var signal_time:=0. if g.calm else floorf(elapsed*25.)/25.
		var lum:=1.+.16*sin(signal_time*17.)+.09*sin(signal_time*37.)
		screen.material_override.set_shader_parameter('signal_time',signal_time)
		screen.material_override.set_shader_parameter('luminance',lum)
		screen.material_override.set_shader_parameter('parallax',clampf((g.cam.global_position.z-SCREEN.z)*.083,-.13,.13))
		tv_light.light_energy=.135*lum
	if busy<=0:
		wait+=dt
		if trial and step==4:
			trial.update(dt)
			supper(dt)
			var clue:String=trial.hint()
			if clue=='' and extra()!='':clue='E　'+extra()
			g.hud.hint=clue
			if wait>10:
				guide()
				wait=-10
			return
		var can:bool=available()
		if hold_step():
			if held and can:hold=minf(threshold,hold+dt)
			else:hold=maxf(0,hold-dt*2.2)
			if wake:open_lid(hold/threshold)
			else:finger.set_blend_shape_value(0,hold/threshold)
			if hold>=threshold:start_action()
		if busy<=0:
			var option=extra()
			if can:g.hud.hint=('' if hold_step() else 'E　')+STEPS[chapter_index][step]
			elif option!='':g.hud.hint='E　'+option
			else:g.hud.hint=''
			if wait>10:
				guide()
				wait=-10
	else:
		anim+=dt
		busy=maxf(0,busy-dt)
	if wake:vigil(dt)
	else:supper(dt)
	if busy==0 and anim>0:
		if wake or step!=4:
			g.cam.global_transform=old_view
			g.cam.fov=old_fov
			g.locked=false
		hold=0
		anim=0
		step+=1
		if step>=8:g.next_chapter()

func place_arm(wrist_pos:Vector3,rot:Vector3,grasp:float,reach:float):
	hand.visible=reach>.015
	if not hand.visible:return
	var base:Vector3=g.cam.global_position+g.cam.global_basis*Vector3(.29,-.44,-.053)
	hand.global_position=base.lerp(wrist_pos,reach)
	hand.rotation=rot
	finger.set_blend_shape_value(1,grasp*reach)
	var wrist:=hand.to_global(Vector3(0,0,.008))
	var elbow:Vector3=g.cam.global_position+g.cam.global_basis*Vector3(.34,-.58,.037)
	sleeve.global_position=(wrist+elbow)*.5
	sleeve.global_basis=Basis.looking_at(elbow-wrist)*Basis(Vector3.RIGHT,-PI/2)
	sleeve.scale.y=wrist.distance_to(elbow)/.504
	for i in folds.size():
		folds[i].global_basis=sleeve.global_basis
		folds[i].global_position=wrist+sleeve.global_basis.y*(.017+i*.022)

func carry_bowl():
	var reach:=smoothstep(0,.21,anim)*(1.-smoothstep(1.22,1.57,anim))
	# Palm faces inwards along the bowl, thumb on the rim, fingers below.
	finger.set_blend_shape_value(0,0.)
	place_arm(rice.global_position+Vector3(.088,.034,.073),Vector3(.03,.04,1.63),.32,reach)

func serve_bite():
	var reach:=smoothstep(.0,.16,anim)*(1.-smoothstep(1.42,1.65,anim))
	var take:=smoothstep(.16,.56,anim)
	var pass_food:=smoothstep(.56,1.095,anim)
	var put:=smoothstep(1.095,1.42,anim)
	picked.show()
	picked.position=T+Vector3(-.212,.101,.058).lerp(BOWL+MOUTHFUL,pass_food)+Vector3.UP*.118*sin(PI*pass_food)
	var at_rest:=T+REST_STICKS+Vector3.FORWARD*.119
	var tip:=at_rest.lerp(picked.position,take*(1.-put))+Vector3.UP*.133*(sin(PI*take)+sin(PI*put))
	var dir:=Vector3.FORWARD.lerp(Vector3(-.72,-.62,-.45),take*(1.-put)).normalized()
	var across:=dir.cross(Vector3.UP).normalized()
	loose.basis=Basis(across,dir,across.cross(dir))
	loose.position=tip-dir*.119
	var pinch:=tip-dir*.169
	var rot:=Vector3(.01,.57*take*(1.-put),lerpf(2.40,1.05,take*(1.-put)))
	place_arm(pinch-Basis.from_euler(rot)*Vector3(.032,.043,-.096),rot,.94,reach)

func over_edge(progress:float):
	# Clear the entire table lip before the tips descend. Also used in
	# reverse when picking up the fallen chopsticks.
	var slide:=smoothstep(0.,.44,progress)
	var fall:=clampf((progress-.44)/.56,0.,1.)
	loose.position=(T+REST_STICKS).lerp(Vector3(DROP.x,T.y+.004,DROP.z),slide)
	loose.position.y+=.048*sin(PI*slide)
	loose.position.y=lerpf(loose.position.y,DROP.y,fall*fall)
	loose.rotation=Vector3(-PI/2,.94*slide,0)

func supper(dt:float):
	var eating_now=0.
	var turning:=0.
	var reach:=0.
	var leave:=0.
	var tap:=0.
	var talk:=0.
	if step==2:
		eating_now=smoothstep(.55,1.64,anim)*(1-smoothstep(2.68,3.44,anim))
	if step==3 and anim>0:turning=1.
	granny.door_glance=(1.-smoothstep(0.,.96,anim)) if step==0 and trial.state.opening=='door' else 0.
	granny.glance_roll=0.
	granny.trial_dip=0.
	if step==0:
		granny.glance_roll=.16*sin(PI*smoothstep(.38,1.38,anim))
		granny.trial_dip=(.28 if trial.state.opening=='wrist' else (-.11 if trial.state.opening=='door' else .14))*(1.-smoothstep(0.,.96,anim))
	if step==4:
		if trial.state.phase=='tv' or (busy>0 and trial.state.route=='tv' and anim<.51):turning=1.
		if trial.state.phase in ['lift','rim']:granny.glance_roll=.14 if trial.state.phase=='lift' else .045
		if busy>0 and trial.state.route=='bowl':trial._hold(dt)
	turn_to_tv=move_toward(turn_to_tv,turning,dt*1.6)
	if step==4:
		reach=smoothstep(.48,1.57,anim)
		if trial.state.phase=='blocked' and trial.home:reach=smoothstep(.0,.37,trial.arm_age)
		tap=exp(-pow((anim-4.32)/.11,2))+exp(-pow((anim-4.76)/.11,2))
		talk=smoothstep(1.32,1.65,anim)*(1-smoothstep(3.27,3.62,anim))
	elif step==5:reach=1.-smoothstep(.54,1.29,anim)
	if step==7:leave=smoothstep(1.24,4.14,anim)
	granny.take_food=smoothstep(.09,.55,anim)*(1.-smoothstep(3.45,4.12,anim)) if step==2 else 0.
	granny.release_sticks=smoothstep(3.80,4.18,anim) if step==2 else float(step>2)
	granny.pose(dt,eating_now,turn_to_tv,reach,tap,leave,talk,0.)
	if anim<=0:return
	var t:=smoothstep(.21,1.22,anim)
	match step:
		0:
			rice.position=Vector3(.265,0,.195).lerp(BOWL,t)+Vector3.UP*.122*sin(PI*t)
			focus(Vector3(-1.12,1.49,-1.64),T+Vector3(0,.12,-.04),48)
			carry_bowl()
		1:
			focus(Vector3(-1.59,1.47,-1.62),T+Vector3(-.07,.12,-.04),47)
			serve_bite()
		2:
			focus(Vector3(-1.16,1.326,-1.904),granny.eyes-Vector3.UP*.071,37)
			if once('mouth',.64):audio('chopsticks',HAND)
			if anim>=.55:
				picked.position=granny.sticks.global_position+granny.sticks.global_basis.y*.119
				picked.visible=anim<1.73
			if once('notice',2.34):g.hud.say('筷子放下来了。她喉咙一下也没动。',2.65)
		3:
			focus(Vector3(-2.013,1.43,-1.94),SCREEN,38)
			over_edge(clampf((anim-1.22)/.67,0.,1.))
			if once('clatter',1.89):
				audio('chopsticks',DROP)
				g.hud.say('筷子掉了。',2.)
		4,5:
			var lift:=smoothstep(.48,1.4,anim) if step==4 else 1.
			var shot:=Vector3(-1.12,.864,-1.205).lerp(Vector3(-1.172,1.28,-1.82),lift)
			focus(shot,DROP.lerp(HAND,lift),43,step==4)
			var meet:Vector3=granny.pinky+Vector3(.036,-.035,.109)
			if step==4:
				over_edge(1.-lift)
				var turn:=smoothstep(1.4,1.92,anim)
				var rot:=Vector3(.0,loose.rotation.y,2.40)
				var pickup:=loose.position-Basis.from_euler(rot)*Vector3(.027,.038,-.056)
				place_arm(pickup.lerp(meet,turn)+Vector3.UP*.064*sin(PI*turn),rot*(1.-turn),.95*(1.-turn),smoothstep(.05,.48,anim))
				if once('touch',1.21):
					audio('vo_v04',FACE,0)
					g.hud.say('奶奶　怎么这么凉。',2.6)
				for i in 2:
					if once('fold'+str(i),2.06+i*.57):
						folds[i].show()
						audio('cloth',HAND,-8)
				if once('ridge',3.19):audio('sleeve',HAND)
				if once('tap',4.24):
					audio('palm',HAND)
					g.hud.say('她把我的右袖折了两道，刮平折痕，又在掌心点了两下。',3.65)
			else:
				place_arm(meet,Vector3.ZERO,0.,reach)
				finger.set_blend_shape_value(0,reach)
				g.trace.hooked=true
		6:
			focus(Vector3(-1.14,1.44,-1.57),T,47)
			var dest:=Vector3(-.108,0,.275)
			rice.position=BOWL.lerp(dest,t)+Vector3(.057,.147,0)*sin(PI*t)
			carry_bowl()
		7:
			var slide:=smoothstep(.084,1.53,anim)
			table.position=T+Vector3(-.297*slide,.055*sin(PI*slide),-.069*slide)
			granny.sticks.global_position=table.position+(granny.sticks_rest-T)
			loose.position=table.position+REST_STICKS
			focus(Vector3(-.833,1.56,-1.068),T.lerp(BASIN,smoothstep(.45,4.,anim)),51,true)
			if once('wash',3.68):
				audio('wash',BASIN)
				g.hud.say('她去洗脸了。盆里的水，很快就红了。',2.25)
			if anim>3.81:tray.get_child(2).material_override.albedo_color=Color('6d685b').lerp(Color('813d31'),smoothstep(3.81,4.91,anim))

func open_lid(amount:float):
	lid.transform=lid_rest
	lid.rotation.x-=1.25*smoothstep(.0,1.,amount)
	lamp.light_energy=.73*smoothstep(.13,.82,amount)
	# Reach under the near lip. The sleeve follows the forearm rather than
	# hinging into the lid as it swings away. Release as the weight tips back.
	var reach:=smoothstep(0,.14,amount)*(1.-smoothstep(.62,.84,amount))
	hand.visible=reach>.025
	if not hand.visible:return
	var x:=clampf(g.cam.global_position.x-GRAVE.x+.136,-.63,.63)
	var contact:=lid.to_global(Vector3(x,-.034,.77))
	var base:Vector3=g.cam.global_position+g.cam.global_basis*Vector3(.227,-.43,-.136)
	hand.global_position=base.lerp(contact,reach)
	hand.rotation=Vector3(-.25*amount,-.14,-.11)
	var wrist:=hand.to_global(Vector3(0,0,.012))
	var elbow:Vector3=g.cam.global_position+g.cam.global_basis*Vector3(.36,-.61,-.063)
	sleeve.global_position=(wrist+elbow)*.5
	sleeve.global_basis=Basis.looking_at(elbow-wrist)*Basis(Vector3.RIGHT,-PI/2)
	sleeve.scale.y=wrist.distance_to(elbow)/.504
	for fold in folds:fold.visible=g.trace.get('hooked',false)
	finger.set_blend_shape_value(0,.26*reach)

func vigil(dt:float):
	var talk:=0.
	var offer:=0.
	var lift:=.5-.5*cos(elapsed*1.65)
	if step==6 and anim>0:
		lift*=1-smoothstep(0,.25,anim)
		talk=smoothstep(.49,.75,anim)*(1.-smoothstep(2.9,3.35,anim))
		offer=smoothstep(3.42,4.46,anim)
	elif step==7:
		lift=0
		offer=1.-smoothstep(.94,1.84,anim)
		talk=smoothstep(.24,.47,anim)*(1.-smoothstep(3.77,4.13,anim))
	eating=move_toward(eating,lift,dt*2.7)
	granny.release_sticks=smoothstep(2.95,3.4,anim) if step==6 else float(step==7)
	granny.pose(dt,eating,0,0,0,0,talk,offer)
	keyring.visible=offer>.05 and (step!=7 or anim<1.11)
	keyring.position=granny.right+Vector3(.006,-.014,.036)
	if anim<=0:return
	match step:
		0:
			g.trace.prayed=true
			for i in sticks.size():
				var t:=smoothstep(0,.91,anim-.037*i)
				sticks[i].visible=true
				sticks[i].transform=sticks_rest[i][0]
				sticks[i].position+=Vector3(0,.13*sin(PI*t),.526*(1-t))
			focus(Vector3(-.23,1.62,-3.32),INCENSE,43)
		1:
			var fill:=smoothstep(.04,.55,anim)*(1.-smoothstep(.996,1.48,anim))
			bottle.position=Vector3(.782,1.082,-4.17).lerp(OIL+Vector3(.184,.156,.015),fill)
			bottle.rotation.z=2.041*fill
			flame.visible=anim>.64
			oil_light.light_energy=.245*smoothstep(.59,.91,anim)
			focus(Vector3(.486,1.55,-3.487),OIL,43)
		2:
			pane.transform=pane_rest
			pane.rotation.y=g.east_rest+.37*(1.-smoothstep(.09,.92,anim))
			if once('window',.741):
				g.trace.window_angle=g.east_rest
				g.hud.say('窗闩扣紧了。风还从门口往里钻。',2.85)
		3:
			door.transform=door_rest
			door.rotation.y+=.35*sin(PI*smoothstep(.1,1.16,anim))
			if once('creak',.61):g.hud.say('门底下卡住了。身后传来一声木头响。',3.1)
			if once('lid',1.02):audio('wood_tick',GRAVE,-3)
		4:
			open_lid(1)
			if once('breath',.42):g.hud.say('先看见的，是她搭在身上的那只手。',2.7)
		6:
			focus(Vector3(-1.214,1.386,-1.638),FACE.lerp(HAND,offer*.59),40)
			if once('ask',.39):
				audio('vo_v06',FACE,0)
				g.hud.say('奶奶　你刚才去看我了？',3.46)
			if once('key',3.83):audio('keys',HAND,-7)
		7:
			focus(Vector3(-1.231,1.378,-1.673),HAND.lerp(FACE,smoothstep(.64,1.71,anim)),41,true)
			var receive:=smoothstep(.0,.45,anim)
			var withdraw:=smoothstep(.62,1.12,anim)
			finger.set_blend_shape_value(0,0.)
			place_arm(keyring.position+Vector3(.006,-.029,.118),Vector3.ZERO,withdraw*.55,receive*(1.-withdraw))
			if anim>.62 and hand.visible:keyring.position=hand.to_global(Vector3(-.006,.029,-.118))
			if once('offer',.126):
				g.trace.key=true
				audio('vo_v08',FACE,0)
				g.hud.say('奶奶　你小时候那几盘，在我屋玻璃柜里。',4.3)
