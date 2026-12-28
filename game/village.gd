extends Node3D
# Godot metres. All fixtures share the same physics and sight lines as the house.
const ENTRANCE=Vector3(0,.035,55.)
const BREAKER=Vector3(1.87,1.41,8.42)
const NOTICE=Vector3(-2.16,1.49,52.7)
const NORTH=Vector3(6.47,1.36,2.56)
var g
var physics
var materials={}
var batches={}
var switch:Node3D
var lamp:OmniLight3D
var cursor=''
var circuit=true
var clock=0.
var day=false
var triggered=false
var repair=preload('res://repair.gd').new()
var bus_ticket=preload('res://bus_ticket.gd').new()
var court_sound=preload('res://court_sound.gd').new()
var linen=preload('res://linen.gd').new()
var rural_sound=preload('res://village_sound.gd').new()
var font:=SystemFont.new()
var addresses=[]
func _material(key:String):
	if materials.has(key):return materials[key]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(key.trim_prefix('+'))
	m.roughness=.82
	if key.begins_with('+'):
		m.emission_enabled=true;m.emission=m.albedo_color;m.emission_energy_multiplier=1.6
	materials[key]=m
	return m
func _piece(at:Vector3,size:Vector3,key:String,angle:=Vector3.ZERO):
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(Basis.from_euler(angle).scaled_local(size),at))
func _solid(at:Vector3,size:Vector3,key:String):
	_piece(at,size,key);physics.add_village_box(at,size)
func _flush():
	for key in batches:
		var batch=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D
		var mesh=BoxMesh.new();mesh.material=_material(key);batch.mesh=mesh
		batch.instance_count=batches[key].size()
		for i in batch.instance_count:batch.set_instance_transform(i,batches[key][i])
		var node=MultiMeshInstance3D.new();node.multimesh=batch;add_child(node)
		if key in ['path','soil','cement','1b1a15'] or key.begins_with('+'):node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batches.clear()
func _letters(s:String,pos:Vector3,height:float,color:String,angle:=0.):
	var label=Label3D.new();label.font=font;label.text=s;label.font_size=66;label.pixel_size=height/66.;label.outline_size=1
	label.modulate=Color(color);label.rotation.y=angle;label.position=pos;label.shaded=true;label.double_sided=false;add_child(label)
func _glow(pos:Vector3,tint:String,energy:float,reach:float):
	var l=OmniLight3D.new();l.position=pos;l.light_color=Color(tint);l.omni_range=reach;l.light_energy=energy
	l.light_volumetric_fog_energy=.4;l.light_specular=.36;l.distance_fade_enabled=true;l.distance_fade_begin=24;l.distance_fade_length=9;add_child(l);return l
func _lamp(x:float,z:float,side:float):
	var p=Vector3(x,0,z)
	_solid(p+Vector3.UP*2.64,Vector3(.132,5.38,.132),'cement')
	_piece(p+Vector3(side*.56,4.38,0),Vector3(1.28,.06,.066),'iron',Vector3(0,0,.16*side))
	_piece(p+Vector3(side*.48,4.13,0),Vector3(1.21,.04,.042),'iron',Vector3(0,0,.53*side))
	_piece(p+Vector3(side*1.12,4.42,0),Vector3(.62,.12,.24),'iron')
	_piece(p+Vector3(side*1.12,4.35,0),Vector3(.46,.033,.19),'+ffe5bb')
	var spot=SpotLight3D.new();add_child(spot);spot.position=p+Vector3(side*1.12,4.27,0);spot.look_at(p+Vector3(side*1.64,0,0),Vector3.RIGHT)
	spot.light_color=Color('ffd499');spot.light_energy=4.5;spot.spot_range=9.;spot.spot_angle=53.;spot.light_volumetric_fog_energy=2.1
	spot.distance_fade_enabled=true;spot.distance_fade_begin=27.;spot.distance_fade_length=11.
	_glow(p+Vector3(side*1.12,4.1,0),'ffbe77',.58,5.2)
func _home(x:float,z:float,w:float,h:float,tone:String,open:bool,signtext:String):
	var c=Vector3(x,0,z);var depth=5.4
	addresses.append([x,z,w,depth,open,signtext])
	_solid(c+Vector3(0,h*.5,-2.62),Vector3(w,h,.19),tone)
	for d in [-1.,1.]:
		_solid(c+Vector3(d*(w/2.-.1),h*.5,0),Vector3(.2,h,depth),tone)
		var half=(w-1.54)*.5
		_solid(c+Vector3(d*(.77+half*.5),h*.5,2.61),Vector3(half,h,.19),tone)
		_piece(c+Vector3(d*(.77+half*.5),.27,2.72),Vector3(half,.55,.06),'bluebrick')
		var wp=c+Vector3(d*w*.286,1.58,2.74)
		_piece(wp,Vector3(1.49,1.24,.06),'272f30')
		for a in [-1,0,1]:
			for b in [-1,1]:_piece(wp+Vector3(a*.45,b*.28,.041),Vector3(.4,.49,.014),'+8a5b32' if open and d<0 else '354442')
		for dy in [-.66,.66]:_piece(wp+Vector3(0,dy,.06),Vector3(1.66,.09,.18),'wood')
		_piece(c+Vector3(0,h+.51,1.56*d),Vector3(w+.78,.16,3.49),'slate',Vector3(.36*d,0,0))
		for i in int(w/.19)+3:
			_piece(c+Vector3(-w*.5-.19+i*.19,h+.608,1.56*d),Vector3(.054,.052,3.5),'bluebrick',Vector3(.36*d,0,0))
		_piece(c+Vector3(0,h-.127,d*3.2),Vector3(w+.78,.15,.17),'wood')
		_piece(c+Vector3(d*.805,1.16,2.777),Vector3(.105,2.34,.151),'wood')
		_piece(c+Vector3(d*.924,1.41,2.716),Vector3(.12,1.69,.015),'7a3024')
	_piece(c+Vector3(0,h+1.16,0),Vector3(w+.98,.23,.36),'slate')
	_piece(c+Vector3(w*.38,h+.84,-1.46),Vector3(.43,1.63,.46),'redbrick')
	_piece(c+Vector3(0,h-.12,0),Vector3(w,.17,5.5),'wood')
	_piece(c+Vector3(0,(h+2.26)*.5,2.61),Vector3(1.59,h-2.26,.22),tone)
	if not open:
		_solid(c+Vector3(0,1.13,2.57),Vector3(1.53,2.29,.13),'wood')
		_piece(c+Vector3(0,1.13,2.641),Vector3(.024,2.24,.014),'171915')
	else:
		_piece(c+Vector3(0,-.016,0),Vector3(w,.03,5.47),'cement')
		_solid(c+Vector3(-.745,1.13,1.89),Vector3(.095,2.26,1.5),'wood')
		_solid(c+Vector3(1.,.52,-.65),Vector3(w*.42,1.04,.69),'wood')
		_piece(c+Vector3(1.,1.069,-.65),Vector3(w*.42+.09,.063,.78),'cement')
		for i in 4:
			_piece(c+Vector3(0,.42+i*.52,-2.22),Vector3(w-.56,.061,.43),'wood')
		_glow(c+Vector3(0,2.38,0),'ffcb8c',.77,4.2)
		_piece(c+Vector3(0,2.56,0),Vector3(.35,.05,.35),'+ffe6c2')
	if signtext!='':
		_piece(c+Vector3(0,2.596,2.888),Vector3(3.32,.57,.1),'663128')
		_letters(signtext,c+Vector3(0,2.59,2.949),.303,'f5db9b')
		_glow(c+Vector3(.28,2.81,3.45),'ffdd99',.61,2.86)
func _station():
	var p=Vector3(-3.42,0,53.)
	for z in [-2.2,2.2]:
		for x in [-.88,.88]:_solid(p+Vector3(x,1.38,z),Vector3(.089,2.79,.089),'iron')
	_solid(p+Vector3(-.865,1.35,0),Vector3(.09,2.22,4.32),'limewall')
	_piece(p+Vector3(0,2.77,0),Vector3(2.4,.098,5.12),'rust',Vector3(0,0,.061))
	for i in 23:_piece(p+Vector3(0,2.84,.22*i-2.42),Vector3(2.42,.04,.069),'iron',Vector3(0,0,.061))
	_solid(p+Vector3(-.36,.23,0),Vector3(.63,.46,3.42),'wood')
	_solid(NOTICE,Vector3(.09,1.47,.83),'214233')
	_piece(NOTICE+Vector3(0,-1.,0),Vector3(.056,1.,.056),'iron')
	_letters('终 点 站\n───\n末班车\n17:40',NOTICE+Vector3(.052,0,0),.144,'eadbb4',PI/2)
	_glow(p+Vector3(1.56,2.,-.32),'aaccbe',.69,3.91)
func _box_power():
	_piece(BREAKER,Vector3(.48,.68,.14),'iron')
	_piece(BREAKER+Vector3(0,.02,.082),Vector3(.39,.51,.04),'b7ad8c')
	for d in [-1,1]:_piece(BREAKER+Vector3(.105*d,.695,-.06),Vector3(.025,.84,.035),'171915')
	_letters('院 灯',BREAKER+Vector3(0,.174,.111),.071,'742d1e')
	switch=MeshInstance3D.new();add_child(switch);switch.position=BREAKER+Vector3(0,-.033,.14);switch.mesh=BoxMesh.new();switch.mesh.size=Vector3(.18,.046,.159);switch.material_override=_material('642013');switch.rotation.x=-.76
	lamp=_glow(BREAKER+Vector3(.155,.132,.154),'ff9941',.057,.53)
func build(host):
	g=host;physics=g.physics
	font.font_names=PackedStringArray(['KaiTi','SimSun','Microsoft YaHei'])
	for node in g.house.find_children('*','MeshInstance3D',true,false):
		if str(node.name).left(3) in ['E01','E03','E04','E05','E06']:node.hide()
		for i in node.mesh.get_surface_count():
			var raw=node.get_active_material(i)
			if not raw is StandardMaterial3D or not raw.resource_name.begins_with('Y_'):continue
			var key=raw.resource_name.substr(2)
			if materials.has(key):continue
			var m=raw.duplicate();m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*(.47 if key!='path' else .31)
			materials[key]=m
	for key in ['slate','bluebrick','wood','redbrick','soil','iron','rust','limewall','path','cement']:
		if not materials.has(key):materials[key]=_material('635d50')
	if materials.path.albedo_texture and materials.path.normal_texture and materials.soil.albedo_texture:
		var damp=ShaderMaterial.new();damp.shader=preload('res://lane.gdshader')
		damp.set_shader_parameter('lane',materials.path.albedo_texture)
		damp.set_shader_parameter('earth',materials.soil.albedo_texture)
		damp.set_shader_parameter('grit',materials.path.normal_texture)
		damp.set_shader_parameter('concrete',preload('res://assets/homestead_cement.jpg'))
		damp.set_shader_parameter('dirt_n',preload('res://assets/homestead_soil_n.jpg'))
		materials.path=damp
	physics.add_village_box(Vector3(0,-.22,28.5),Vector3(84,.44,67))
	_piece(Vector3(0,-.155,29),Vector3(164,.235,154),'soil')
	_piece(Vector3(0,-.047,36.23),Vector3(4.3,.076,47.8),'path')
	_piece(Vector3(6.64,-.049,4.25),Vector3(2.54,.067,8.44),'cement')
	for z in [30.5,48.5]:_piece(Vector3(0,-.052,z),Vector3(84,.067,2.94),'path')
	for x in [-42.,42.]:_solid(Vector3(x,1.,28.5),Vector3(.27,2.15,67),'bluebrick')
	for z in [-5.,62.]:_solid(Vector3(0,1.1,z),Vector3(84,2.32,.25),'redbrick')
	for x in [-17.65,8.95,22.25]:physics.add_village_post(x,8.89,.15,7.5)
	for v in [[-11.,1.,8.,3.24,'limewall',false,''],[13.,2.,8.,3.3,'redbrick',false,''],[-24.,2.,9.,3.61,'redbrick',false,''],[-9.,17.,9.,3.45,'bluebrick',true,'修 车 铺'],[9.,16.,8.,3.17,'limewall',false,''],[-8.,24.,8.6,3.29,'redbrick',false,''],[10.4,24.,9.,3.78,'bluebrick',false,''],[7.5,36.,8.,3.32,'limewall',true,'便 民 商 店'],[-10.,36.,9.,3.12,'redbrick',false,''],[-9.,43.,8.,3.21,'limewall',false,''],[9.,43.,8.,3.61,'redbrick',false,''],[10.,54.,8.,3.38,'bluebrick',false,'']]:_home(v[0],v[1],v[2],v[3],v[4],v[5],v[6])
	for q in [[2.53,52.,-1.],[-2.47,39.6,1.],[2.53,28.,-1.],[-2.71,15.5,1.],[7.51,7.94,-1.]]:_lamp(q[0],q[1],q[2])
	_station();_box_power()
	# Old brick wash trough. A standing head clears its lip. A crouched player can break sight.
	var tub=Vector3(-2.88,0,10.78)
	_solid(tub+Vector3.UP*.519,Vector3(2.84,1.05,.74),'redbrick')
	for dz in [-.31,.31]:_piece(tub+Vector3(0,1.113,dz),Vector3(2.94,.157,.162),'cement')
	for dx in [-1.38,0.,1.38]:_piece(tub+Vector3(dx,1.11,0),Vector3(.16,.161,.64),'cement')
	_piece(tub+Vector3(0,1.067,0),Vector3(2.76,.024,.49),'293936')
	for i in 9:_piece(tub+Vector3(-1.27+i*.056,1.22,0),Vector3(.048,.032,.88),'wood',Vector3(.05,0,0))
	_piece(tub+Vector3(1.12,.79,-.33),Vector3(.05,1.61,.052),'iron')
	_piece(tub+Vector3(1.12,1.56,-.18),Vector3(.05,.05,.32),'iron')
	_piece(tub+Vector3(1.12,1.49,-.04),Vector3(.063,.16,.064),'rust')
	physics.add_village_box(tub+Vector3.UP*1.114,Vector3(2.9,.154,.74))
	_solid(Vector3(6.47,.68,2.56),Vector3(.123,1.47,.12),'wood')
	_piece(NORTH,Vector3(.87,.35,.071),'wood');_letters('老 巷',NORTH+Vector3(0,0,.041),.168,'e4d7af')
	_piece(Vector3(3.82,1.36,38.77),Vector3(.048,1.09,.65),'wood')
	_letters('夜\n间\n停\n业',Vector3(3.788,1.36,38.77),.182,'e7cd87',-PI/2)
	var props=preload('res://shop_props.gd').new();add_child(props);props.build(self)
	var street=preload('res://streetscape.gd').new();add_child(street);street.build(self)
	var verge=preload('res://verge.gd').new();add_child(verge);verge.build(self)
	var station=preload('res://station_detail.gd').new();add_child(station);station.build(self)
	add_child(bus_ticket);bus_ticket.build(self)
	add_child(repair);repair.build(self)
	_flush()
	var facades=preload('res://village_facades.gd').new();add_child(facades);facades.build(self)
	var roadside=preload('res://roadside_detail.gd').new();add_child(roadside);roadside.build(self)
	if ResourceLoader.exists('res://village_trees.gd'):
		var trees=load('res://village_trees.gd').new();add_child(trees);trees.build(physics)
	var courts=preload('res://village_courts.gd').new();add_child(courts);courts.build(self)
	linen.setup(g,courts._courts.get_node('West48_Quilt'))
	physics.rebuild_stalk()
	court_sound.build(self)
	rural_sound.build(self)
	if g.get('cam') and 'quality' in g:
		var air=preload('res://lane_air.gd').new();add_child(air);air.build(self)
		var dust=preload('res://court_dust.gd').new();add_child(dust);dust.build(self)
func toggle(on:bool,record_change:=true):
	circuit=on;lamp.visible=on
	if record_change:g.trace.yard_power=on
	switch.rotation.x=-.76 if on else .76
func hint():
	cursor=''
	var linen_hint=linen.hint()
	if linen_hint!='':cursor='linen';return linen_hint
	var match_hint=repair.hint()
	if match_hint!='':cursor='repair';return match_hint
	var bus_hint=bus_ticket.hint()
	if bus_hint!='':cursor='route';return bus_hint
	var p=g.cam.global_position
	for data in [[BREAKER,'power','拉下院灯闸' if circuit else '合上院灯闸'],[NOTICE,'bus','读末班车时刻'],[Vector3(3.82,1.36,38.77),'shop','看停业牌'],[NORTH,'lane','看巷口路牌']]:
		if p.distance_to(data[0])<2.32 and g.faces(data[0],.84):
			if data[1]=='bus' and not bus_ticket.can_read_notice():continue
			cursor=data[1];return 'E　'+data[2]
	return ''
func use():
	if cursor=='linen':linen.use();return
	if cursor=='repair':repair.use();return
	if cursor=='route':bus_ticket.use();return
	if cursor=='bus' and not bus_ticket.read_notice():return
	if cursor=='power':
		toggle(not circuit);g.sound.play('radio_key',-3,BREAKER)
		if g.secret:g.secret.noise(BREAKER,8.3,'breaker')
		g.hud.say('院灯一灭，门边就看不清了。' if not circuit else '门廊又亮了。',2.38)
	elif cursor=='bus':g.hud.say('末班车，五点四十。车上从头到尾只有我。',4.2)
	elif cursor=='shop':g.hud.say('牌子说夜间停业。里面的灯怎么还亮着？',4.)
	elif cursor=='lane':g.hud.say('这条窄巷通到家里的柿子树。',3.45)
	g.visited['lane_'+cursor]=true
func tick(dt):
	clock+=dt
	bus_ticket.tick(dt)
	linen.tick(dt)
	court_sound.tick(dt)
	if g.chapter_id==6 and not day:
		day=true
		for node in get_children():
			if node is Light3D:node.hide()
	if g.sound.loaded and g.sound.buses.has('amb'):rural_sound.bus=g.sound.buses.amb
	var allow_bark:bool=not g.calling and g.hud.sub_left<=0. and g.sound.duck<=.01
	rural_sound.update(g.cam.global_position,dt,(.23 if g.calling else 1.) if visible and g.chapter_id in [1,2,3,6] else 0.,allow_bark)
	if g.chapter_id!=1:
		if repair.light.visible:repair.light.hide()
		return
	if not triggered and g.greeted and g.secret and g.body.position.z>8.9 and g.secret.mode!='chase':
		triggered=true
		if circuit:
			toggle(false);g.sound.play('radio_key',-3,BREAKER)
			if g.hud.sub_left<=0. and not g.calling:g.hud.say('只有我家的灯灭了。',2.25)
