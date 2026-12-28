extends Node3D
const Driver=preload('res://dawn_driver.gd')
const DOOR=Vector3(1.45,1.05,9.78)
var g
var riding=false
var motor:AudioStreamPlayer
var car:Node3D
var cabin:Node3D
var road:Node3D
var dad
var child
var changed=false
var t=0.
var last_t=0.
var yaw=.22
var tilt=-.086
var pitch_goal=0.
var wheel:Node3D
var sun:DirectionalLight3D
var mat={}
var segments=[]
var miles=0.
var grain=RandomNumberGenerator.new()
var bun:Node3D
var bead:Node3D
var was_asked=false
var busy=false
var exit_door:StaticBody3D
var trim=preload('res://dawn_trim.gd').new()
func setup(host,_chapter:int):
	g=host
	changed=g.trace.get('replaced',false)
	grain.seed=19880716
	g.light.set_process(false)
	g.light.hide()
	g.incense.hide()
	g.sound.stop_all()
	g.ambient=false
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color('487387');sky.sky_horizon_color=Color('e8d2af')
	sky.ground_horizon_color=sky.sky_horizon_color;sky.ground_bottom_color=Color('665740')
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('a3b5bb');env.ambient_light_energy=.556
	env.fog_enabled=true;env.fog_light_color=Color('d5c7b3');env.fog_light_energy=.62;env.fog_density=.018
	env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=g.light.brightness
	env.ssao_enabled=true;env.ssao_radius=.5
	env.adjustment_enabled=true;env.adjustment_saturation=.79
	g.cam.environment=env
	sun=DirectionalLight3D.new();add_child(sun)
	sun.light_color=Color('ffd7a1');sun.light_energy=1.43;sun.shadow_enabled=true
	sun.rotation_degrees=Vector3(-19,-151,0);sun.directional_shadow_max_distance=36.
	g.place(Vector3(.03,.025,4.05),Vector3(.45,1.14,9.8))
	_exterior()
	g.hud.say('爸　「起来啦？上车吧，路上吃。」',4.1)
	g.sound.play('bird',-3.,Vector3(2,2,7))
func _group(p,pos:Vector3):
	var n=Node3D.new();p.add_child(n);n.position=pos;return n
func _mesh(p,pos,mesh,key:String):
	var n=MeshInstance3D.new();n.mesh=mesh
	if not mat.has(key):
		var m=StandardMaterial3D.new();var bits=key.split('/')
		m.albedo_color=Color(bits[0]);m.roughness=.74
		if bits.size()>1:
			m.albedo_texture=load('res://assets/homestead_'+bits[1]+'.jpg')
			m.uv1_triplanar=true;m.uv1_world_triplanar=false;m.uv1_scale=Vector3.ONE*.52
		if key=='efcd85' or key=='aa412b':
			m.emission_enabled=true;m.emission=Color(key);m.emission_energy_multiplier=1.15
		mat[key]=m
	n.material_override=mat[key];p.add_child(n);n.position=pos
	return n
func _box(p,pos,d,key:String):
	var mesh=BoxMesh.new();mesh.size=d;return _mesh(p,pos,mesh,key)
func _bar(p,a:Vector3,b:Vector3,r:float,key:String,top=1.):
	var m=CylinderMesh.new();m.radial_segments=12;m.rings=1;m.height=a.distance_to(b);m.bottom_radius=r;m.top_radius=r*top
	var n=_mesh(p,(a+b)*.5,m,key);n.quaternion=Quaternion(Vector3.UP,a.direction_to(b));return n
func _exterior():
	car=_group(self,Vector3(1.42,0,10.59));car.rotation.y=PI*.5
	trim.outside(self)
	exit_door=StaticBody3D.new();add_child(exit_door)
	var shape=CollisionShape3D.new();shape.shape=BoxShape3D.new();shape.shape.size=Vector3(4.26,1.48,1.78)
	exit_door.add_child(shape);shape.position=car.position+Vector3.UP*.74
func guide():
	if riding:g.hud.say('鼠标环顾。留意爸伸过来的手。' if t>130 else '鼠标环顾　　F　略过沿途的车程',3.2)
	else:g.hud.say('穿过院门，到路边的车旁。',3.)
func handle(e:InputEvent)->bool:
	if not riding:return false
	if e is InputEventMouseMotion:
		yaw=clampf(yaw-e.screen_relative.x*.0022*g.sensitivity,-1.38,1.89)
		tilt=clampf(tilt-e.screen_relative.y*.0022*g.sensitivity,-1.07,.41)
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F and t<131.:
		t=132.;last_t=131.9;motor.seek(t);g.hud.sub_left=0.;miles=trim.distance_at(t);_view()
	return true
func use():
	if riding or busy or not _near():return
	busy=true;g.locked=true
	g.hud.hint=''
	var tw=create_tween();tw.tween_property(g.hud,'fade',1.,.48);tw.tween_callback(_ride);tw.tween_property(g.hud,'fade',0.,.82)
func _near():return g.body.position.z>8.34 and g.cam.global_position.distance_to(DOOR)<2.95 and g.faces(DOOR,.5)
func _ride():
	car.hide();g.house.hide();g.village.hide();g.sound.stop_all()
	cabin=_group(self,Vector3(60,0,0));road=_group(self,cabin.position)
	_interior()
	_build_road()
	trim.mirror(self)
	riding=true;t=0.;last_t=-.1
	g.cam.fov=70.;g.cam.far=185.
	g.cam.environment.fog_density=.016
	motor=AudioStreamPlayer.new();add_child(motor)
	motor.bus=g.sound.buses.amb
	motor.stream=load('res://mix/generated/car_01.wav');motor.volume_db=-3.;motor.play()
	g.hud.say('爸　「安全带系上。前头还有一段土路。」',4.)
	_view()
func _interior():
	trim.build(self)
	dad=Driver.new();cabin.add_child(dad)
	child=Driver.new();child.passenger=true;cabin.add_child(child)
	var indoor=OmniLight3D.new();cabin.add_child(indoor);indoor.position=Vector3(.11,1.25,-.48);indoor.light_color=Color('ffe2c0');indoor.omni_range=1.45;indoor.light_energy=.24
func _build_road():
	_box(road,Vector3(0,-.13,-48),Vector3(300,.2,275),'958971/soil')
	for i in 8:
		var band=_group(road,Vector3(0,0,-26.*i))
		segments.append(band)
		_box(band,Vector3(0,-.065,0),Vector3(5.42,.13,26.01),'b6b8af/cement')
		for side in [-1.,1.]:
			_box(band,Vector3(side*2.52,.002,0),Vector3(.06,.005,26.),'b8ab89')
			_box(band,Vector3(side*3.38,-.021,0),Vector3(1.32,.044,26.),'a28f71/soil')
			for j in 6:
				var x=side*(5.1+j*3.32)
				_box(band,Vector3(x,-.02,0),Vector3(3.29,.05,25.99),['a0956c','948866','ad996d','af9f74'][grain.randi_range(0,3)]+'/soil')
			if side<0:
				_bar(band,Vector3(-3.72,0,0),Vector3(-3.72,6.6,0),.107,'544c42',.64)
				_box(band,Vector3(-3.72,6.38,0),Vector3(1.3,.09,.11),'292b25')
				for x in [-4.25,-3.24]:
					for z in [-13.,13.]:_bar(band,Vector3(x,6.47,0),Vector3(x,6.03,z),.014,'1c1c1a')
			_landscape(band,'E03_Poplar',Vector3((11.6+.81*sin(i*2.24))*side,0,0),Vector3(.51*side,.91+.09*sin(i*1.45),.94))
			_landscape(band,'D03_Grass',Vector3(5.38*side,0,-13+3.8*sin(i*side*1.22)),Vector3(.37*side,1.11,3.1))
			_landscape(band,'E06_FieldEdge',Vector3(10.81*side,0,-18.),Vector3(.48*side,.79,2.36))
			if i%2==0:_landscape(band,'D04_Persimmon',Vector3(2.67*side,0,-2),Vector3(.94*side,.89,.95))
			if (i+int(side))%3!=0:
				var village=_group(band,Vector3(side*grain.randf_range(11.,30.),0,grain.randf_range(-6.,6.)))
				village.rotation.y=side*1.105
				_box(village,Vector3(0,1.63,0),Vector3(9.5,3.26,6.6),'c7bdaa/limewall')
				_box(village,Vector3(0,.47,0),Vector3(9.6,.94,6.7),'80726b/bluebrick')
				for s in [-1.,1.]:
					_box(village,Vector3(0,3.81,s*1.86),Vector3(10.3,.28,4.14),'444545/bluebrick').rotation.x=s*.36
					for x in [-3.2,0,3.2]:_box(village,Vector3(x,1.84,3.32*s),Vector3(1.17,1.57,.08),'1d2323')
					for x in [-3.2,0,3.2]:
						_box(village,Vector3(x,1.84,3.367*s),Vector3(.055,1.56,.05),'625848/wood')
						_box(village,Vector3(x,2.14,3.367*s),Vector3(1.176,.045,.05),'766550/wood')
						_box(village,Vector3(x,1.042,3.389*s),Vector3(1.27,.087,.218),'9d9083/cement')
				_box(village,Vector3(3.5,4.3,-1.8),Vector3(.52,1.76,.52),'a39078/redbrick')
func _view():
	var speed=trim.speed(t)
	var bob=(.0018*sin(t*32.)+speed*.0043*sin(t*8.4)) if g.sway else 0.
	g.cam.global_position=cabin.position+Vector3(.348,1.256+bob,.014)
	g.cam.global_rotation=Vector3(tilt+.001*sin(t*3.),yaw+.009*sin(t*.72)*speed,bob*.58) if g.sway else Vector3(tilt,yaw,0.)
	wheel.rotation.z=.048*sin(t*.8)+.012*sin(t*4.)
	bead.rotation.z=.05*sin(t*3.1)+speed*.085*sin(t*1.3)
	dad.pose(t,changed);child.pose(t,changed)
	trim.update(self)
	for i in segments.size():segments[i].position.z=fposmod(miles-i*26.+165.,208.)-165.
func beat(at:float)->bool:return last_t<at and t>=at
func tick(dt:float):
	g.cam.environment.tonemap_exposure=g.light.brightness
	if not riding:
		t+=dt
		if not busy:g.hud.hint='E　拉开车门' if _near() else ('穿过院门，到路边上车' if t>7.5 else '')
		if t>10.:t=0.;g.sound.play('bird',-6.,Vector3(-2,2,10),1.09)
		return
	last_t=t;t+=dt
	_view()
	g.hud.call='鼠标环顾　　 F　略过车程' if t>5. and t<131. and (t<13. or fmod(t,38.)<4.) else ''
	if beat(6.6) or beat(42.) or beat(101.):g.sound.play('bird',-8.)
	if beat(21.):g.hud.say('爸　「这条路，你小时候总说坐得头晕。」',4.)
	if beat(54.):g.hud.say('爸　「你再眯一会儿。到了我叫你。」',4.)
	if beat(107.) and g.hud.sub_left<=0.:
		if g.trace.get('bus_stamp_compared',false)==true:
			g.sound.play('ticket_punch',-10.,Vector3.ZERO,.76)
			g.hud.say('票背多了行小字。「早到五分钟的那个，也喊我奶奶。」',5.5)
		else:
			g.hud.say('路边那排树，已经长得这么高了。',4.)
	if beat(135.):g.hud.say('爸　「前面靠一下。早上买了包子。」',3.8)
	if beat(141.35):g.sound.play('bag',-5.,cabin.position+Vector3(-.15,.685,-.27))
	if beat(143.):g.hud.say('爸　「手上还有油，袖子别……」' if changed else '爸　「手上还有油，袖子别沾上了。」',3.)
	if beat(145.):
		var wrist:Vector3=dad.wrist if changed else child.wrist
		g.sound.play('car_cuff' if changed else 'cloth',-2.,cabin.position+wrist)
	if beat(160.):
		g.sound.play('vo_v15_b' if changed else 'vo_v15_a')
		g.hud.say('「爸，你是什么时候知道奶奶被换掉的？」',4.4)
	if beat(171.):
		g.sound.play('vo_v16',0.,dad.glasses.global_position-Vector3.UP*.065);g.hud.say('爸　「她比我早来这个家几年。」',4.2)
	if t>=171. and t<174.:g.sound.move_voice(['vo_v16'],dad.glasses.global_position-Vector3.UP*.065)
	if t>=182.1:g.next_chapter()

func _landscape(band,name_,pos,sz):
	var source=g.house.find_child(name_,true,false)
	if not source:return
	var piece=MeshInstance3D.new();piece.mesh=source.mesh;band.add_child(piece)
	piece.position=pos;piece.scale=sz
