# 第四章。把旧带作为可操控的 3D 录像输出到堂屋的显像管上。
extends Node3D
const ORIGIN := Vector3(24,0,0)
const TV := Vector3(-2.948,1.26,-2.20)
const POINTS := {
	'glass':Vector3(24.30,1.30,-1.66),'photo':Vector3(23.91,1.39,-1.78),
	'bracelet':Vector3(24.32,1.27,-1.74),'tape':Vector3(24.73,1.30,-1.75),
	'bed':Vector3(23.04,.77,-.13),'door':Vector3(24,1.3,1.92),'tv':TV}
const NAMES := {'glass':'推开玻璃柜门','photo':'翻看旧照','bracelet':'拿起银镯','tape':'取出录像带','bed':'摸一摸床沿的红绳','door':'回堂屋','tv':'放入录像带'}
const CLUES := ['photo','bracelet','tape','bed']
const FILM = preload('res://tape_film.gd')
var g
var state := 'bedroom'
var found := {}
var aim := ''
var room: Node3D
var cabinet: Node3D
var glass: Node3D
var cassette: Node3D
var open := false
var opening := 0.0
var mat := {}
var elapsed := 0.0
var idle := 0.0
var film
var screen: MeshInstance3D
var previous: Material
var from_view := Transform3D.IDENTITY
var origin_fov := 66.0
var seconds := 0.0
var rewind := false
var paused := false
var player: AudioStreamPlayer
var tvglow: OmniLight3D
var peek := 0.0
var focus := Vector3.ZERO
var checked := false
var puzzle = preload("res://tape_puzzle.gd").new(self)

func setup(host, _chapter:int):
	g=host
	room=Node3D.new()
	add_child(room)
	room.position=ORIGIN
	_show_hall(false)
	_bedroom()
	g.place(ORIGIN+Vector3(.19,.025,1.32),POINTS.glass)
	g.hud.say('奶奶的房间。玻璃柜里还收着一盘旧录像。',4.1)

func _show_hall(hall:bool):
	room.visible=not hall
	g.house.visible=hall
	g.incense.visible=hall
	g.light.visible=hall
	if 'village' in g and is_instance_valid(g.village):g.village.visible=hall
	g.ambient=hall
	if is_instance_valid(tvglow):tvglow.visible=hall

func _material(id:String, hex:String, tex: String='', scale_uv:=1.0, shine:=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=.87-shine*.59
	m.metallic=shine
	if tex!='':
		m.albedo_texture=load('res://assets/'+tex)
		m.uv1_triplanar=true
		m.uv1_scale=Vector3.ONE*scale_uv
	mat[id]=m
	return m

func _node(parent:Node3D,pos:Vector3) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n

func _put(parent:Node3D,pos:Vector3,mesh:Mesh,key:String) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.position=pos
	n.material_override=mat[key]
	parent.add_child(n)
	return n

func _box(parent:Node3D,pos:Vector3,size:Vector3,key:String) -> MeshInstance3D:
	if key=='photo':
		var picture:=QuadMesh.new()
		picture.size=Vector2(size.x,size.y)
		return _put(parent,pos,picture,key)
	var b:=BoxMesh.new()
	b.size=size
	return _put(parent,pos,b,key)

func _ring(parent:Node3D,pos:Vector3,r:float,width:float,key:String) -> MeshInstance3D:
	var m:=TorusMesh.new()
	m.inner_radius=r-width*.5
	m.outer_radius=r+width*.5
	m.rings=32
	m.ring_segments=10
	return _put(parent,pos,m,key)

func _disk(parent:Node3D,pos:Vector3,r:float,h:float,key:String) -> MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	return _put(parent,pos,m,key)

func _block(p:Vector3,sz:Vector3):
	var b:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=sz
	c.shape=shape
	b.add_child(c)
	room.add_child(b)
	b.position=p

func _light(pos:Vector3,color:String,power:float,radius:float,shadow:=false) -> OmniLight3D:
	var l:=OmniLight3D.new()
	room.add_child(l)
	l.position=pos
	l.omni_range=radius
	l.light_color=Color(color)
	l.light_energy=power
	l.shadow_enabled=shadow
	l.shadow_bias=.03
	l.shadow_normal_bias=.53
	l.light_volumetric_fog_energy=.12
	return l

func _bedroom():
	_material('wall','c7c4b4','homestead_limewall.jpg',.5)
	_material('stain','617276','homestead_limewall.jpg',.66)
	_material('floor','e3e1d7','homestead_cement.jpg',.68)
	_material('wood','baa181','homestead_wood.jpg',1.15)
	_material('edge','92694a','homestead_fine_grained_wood_col_2k.jpg',1.78)
	_material('pine','e6caa1','homestead_fine_grained_wood_col_2k.jpg',2.12)
	_material('bedding','998d82','grandma_calico.png',2.4)
	_material('linen','e3d6b9','homestead_linen.jpg',3.04)
	_material('wine','9f3d2c','homestead_linen.jpg',3.2)
	_material('tape','151517')
	_material('plastic','35363a')
	_material('paper','dfcaa1')
	_material('brass','c28e4f','',1.,.67)
	_material('silver','dad8c9','',1.,.82)
	_material('red','c03120')
	var m:=_material('window','24445a')
	m.emission_enabled=true
	m.emission=Color('517695')
	var gmat:=_material('pane','7795a2')
	gmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color=Color(.45,.6,.65,.21)
	gmat.roughness=.1
	var bulb:=_material('bulb','ffe7b2')
	bulb.emission_enabled=true
	bulb.emission=Color('ffdd96')
	bulb.emission_energy_multiplier=3.7
	_box(room,Vector3(0,-.064,0),Vector3(4.6,.128,4.3),'floor')
	_block(Vector3(0,-.09,0),Vector3(4.7,.18,4.4))
	_box(room,Vector3(0,2.835,0),Vector3(4.6,.1,4.35),'wall')
	for i in 7:_box(room,Vector3(0,2.73,-1.83+i*.605),Vector3(4.54,.134,.122),'wood')
	for j in 4:
		var wall:=_node(room,Vector3.ZERO)
		wall.rotation.y=j*PI/2.
		var d:=2.08 if j%2==0 else 2.22
		_box(wall,Vector3(0,1.40,-d),Vector3(4.58,2.83,.12),'wall')
		_box(wall,Vector3(0,.506,-d+.066),Vector3(4.58,1.012,.016),'stain')
		for y in [.061,1.014]:_box(wall,Vector3(0,y,-d+.081),Vector3(4.56,.049,.023),'wood')
		_block(wall.basis*Vector3(0,1.4,-d),Vector3(4.58,2.8,.18) if j%2==0 else Vector3(.18,2.8,4.58))
	for x in [-.56,.56]:_box(room,Vector3(x,1.11,1.953),Vector3(.114,2.22,.113),'wood')
	_box(room,Vector3(0,2.183,1.953),Vector3(1.22,.113,.113),'wood')
	for i in 6:_box(room,Vector3(-.426+i*.17,1.088,1.976),Vector3(.167,2.165,.08),'edge')
	for y in [.241,1.108,1.93]:_box(room,Vector3(0,y,1.912),Vector3(1.012,.113,.05),'wood')
	_disk(room,Vector3(.39,1.098,1.86),.036,.047,'brass').rotation.x=PI/2
	_box(room,Vector3(.12,1.9,1.88),Vector3(.37,.018,.011),'bulb')
	# Moonlit transom, sash and two half-drawn curtains.
	_box(room,Vector3(2.124,1.58,-.21),Vector3(.027,1.55,1.67),'window')
	for i in 5:_box(room,Vector3(2.085,1.58,-1.04+i*.417),Vector3(.078,1.64,.045),'wood')
	for y in [.796,1.42,1.976,2.366]:_box(room,Vector3(2.086,y,-.212),Vector3(.078,.066,1.77),'wood')
	for side in [-1.,1.]:
		for i in 11:
			var pos:=Vector3(1.98+.032*cos(i*2.5),1.51,-.21+side*(.48+.048*i))
			_disk(room,pos,.056,1.855+.013*cos(i*1.8),'bedding')
	_light(Vector3(1.92,1.75,-.32),'92bbff',1.12,4.4)
	_light(Vector3(.34,2.11,-.52),'ffd198',2.5,4.9,true)
	_light(Vector3(-.9,1.12,.619),'ffb55c',.86,2.36,true)
	_disk(room,Vector3(.34,2.531,-.52),.004,.39,'tape')
	_disk(room,Vector3(.34,2.317,-.52),.031,.07,'plastic')
	_disk(room,Vector3(.34,2.286,-.52),.164,.017,'linen')
	_disk(room,Vector3(.34,2.233,-.52),.041,.085,'bulb')
	_bed()
	_cabinet()

func _bed():
	var bed:=_node(room,Vector3(-1.51,0,-.08))
	_block(bed.position+Vector3(0,.37,0),Vector3(1.18,.74,2.2))
	for x in [-.525,.525]:
		for z in [-1.0,1.0]:_box(bed,Vector3(x,.57,z),Vector3(.085,1.14,.084),'edge')
		_box(bed,Vector3(x,.501,0),Vector3(.088,.126,2.07),'wood')
	for z in [-1.,1.]:
		for j in 8:_box(bed,Vector3(-.41+j*.119,.809,z),Vector3(.07,.512,.04),'edge')
		_box(bed,Vector3(0,1.062,z),Vector3(1.1,.098,.064),'pine')
	_box(bed,Vector3(0,.578,0),Vector3(1.06,.116,2.02),'linen')
	_box(bed,Vector3(.015,.656,.167),Vector3(1.084,.089,1.565),'bedding')
	_box(bed,Vector3(.015,.693,-.477),Vector3(1.09,.063,.286),'linen')
	_box(bed,Vector3(0,.678,-.806),Vector3(.792,.095,.29),'wine').rotation.y=-.098
	_box(bed,Vector3(.533,.758,-.054),Vector3(.062,.39,.064),'pine')
	for i in 12:_ring(bed,Vector3(.533,.732+i*.007,-.054),.044,.008,'red').rotation.x=.037*sin(i*3.)
	for i in 2:_box(bed,Vector3(.579,.677,-.049+i*.02),Vector3(.005,.208,.005),'red').rotation.x=.081+i*.11
	for j in 4:_box(bed,Vector3(.577,.82+.017*j,-.058),Vector3(.004,.004,.045),'edge')
	var lamp:=_node(bed,Vector3(.537,0,.79))
	_box(lamp,Vector3(.138,.42,.011),Vector3(.24,.063,.3),'pine')
	_disk(lamp,Vector3(.13,.656,0),.057,.436,'brass')
	_disk(lamp,Vector3(.13,.914,0),.136,.172,'bulb')

func _cabinet():
	cabinet=_node(room,Vector3(.32,0,-1.799))
	_block(cabinet.position+Vector3(0,.96,0),Vector3(1.59,1.92,.53))
	_box(cabinet,Vector3(0,1.091,-.168),Vector3(1.55,1.91,.044),'wood')
	for x in [-.768,.768]:_box(cabinet,Vector3(x,1.05,0),Vector3(.046,2.096,.396),'edge')
	for y in [.117,.893,1.24,1.673,2.077]:_box(cabinet,Vector3(0,y,0),Vector3(1.565,.034,.4),'pine')
	for i in 3:
		for j in 2:
			var x:float=-.49+i*.49
			var y:float=.321+j*.38
			_box(cabinet,Vector3(x,y,.15),Vector3(.481,.367,.074),'edge')
			_box(cabinet,Vector3(x,y,.189),Vector3(.431,.309,.015),'wood')
			_disk(cabinet,Vector3(x,y,.217),.021,.041,'brass').rotation.x=PI/2.
	for i in 12:
		var pos:=Vector3(-.62+.105*i,1.817+.01*sin(i*4.),.014)
		_box(cabinet,pos,Vector3(.102,.252+.02*sin(i*4.),.237),'wine' if i%3==0 else ('linen' if i%2==0 else 'stain'))
		_box(cabinet,pos+Vector3(0,-.057,.122),Vector3(.079,.035,.007),'paper')
	for side in [-.43,0.,.43]:
		for i in 4:_box(cabinet,Vector3(side,.944+i*.069,0),Vector3(.38,.067,.254),'bedding' if i%2 else 'linen').rotation.y=.067*sin(3.6*i+side)
	glass=_node(cabinet,Vector3(0,0,.206))
	for y in [.935,2.034]:_box(glass,Vector3(0,y,0),Vector3(1.5,.042,.025),'edge')
	for x in [-.721,.721]:_box(glass,Vector3(x,1.486,0),Vector3(.045,1.139,.025),'edge')
	_box(glass,Vector3(0,1.485,0),Vector3(1.418,1.067,.01),'pane').cast_shadow=0
	_box(glass,Vector3(0,1.104,.027),Vector3(.226,.016,.035),'brass')
	var photo:=_node(cabinet,Vector3(-.412,1.39,.071))
	photo.rotation.x=-.135
	_box(photo,Vector3.ZERO,Vector3(.215,.27,.027),'edge')
	_box(photo,Vector3(0,0,.016),Vector3(.185,.245,.007),'paper')
	var pic:=_material('photo','e8cca6')
	pic.albedo_texture=load('res://assets/homestead_portrait.png')
	pic.uv1_scale=Vector3(.662,.598,1.)
	pic.uv1_offset=Vector3(.169,.029,0.)
	_box(photo,Vector3(0,.007,.022),Vector3(.164,.214,.005),'photo')
	_box(cabinet,Vector3(0,1.279,.073),Vector3(.196,.04,.142),'wine')
	_ring(cabinet,Vector3(0,1.344,.08),.056,.012,'silver').rotation.x=1.06
	for j in 3:_ring(cabinet,Vector3(.054,1.328+j*.009,.08),.009,.003,'brass')
	cassette=_node(cabinet,Vector3(.408,1.323,.073))
	cassette.rotation.x=-.188
	_box(cassette,Vector3.ZERO,Vector3(.214,.13,.028),'tape')
	_box(cassette,Vector3(0,.057,.015),Vector3(.213,.016,.006),'plastic')
	for x in [-.068,.068]:
		_box(cassette,Vector3(x,0,.016),Vector3(.061,.069,.003),'plastic')
		_disk(cassette,Vector3(x,0,.019),.026,.004,'tape').rotation.x=PI/2
		_ring(cassette,Vector3(x,0,.023),.013,.008,'paper').rotation.x=PI/2
	_box(cassette,Vector3(0,0,.019),Vector3(.068,.072,.004),'paper')
	var tag:=Label3D.new()
	cassette.add_child(tag)
	tag.text='1988\n七月'
	tag.font=g.hud.serif
	tag.font_size=36
	tag.outline_size=0
	tag.modulate=Color('34261c')
	tag.pixel_size=.000645
	tag.position=Vector3(0,0,.023)

func _target() -> String:
	if state not in ['bedroom','hall']:return ''
	var p:Vector3=g.cam.global_position
	var forward:Vector3=-g.cam.global_basis.z
	var best:=-1.0
	var key:=''
	for id in (['tv'] if state=='hall' else (['photo','bracelet','tape','bed','door'] if open else ['glass','bed','door'])):
		if id=='tape' and found.has('tape'):continue
		var d:Vector3=POINTS[id]-p
		var score:=forward.dot(d.normalized())
		var small:bool=id in ['photo','bracelet','tape']
		if d.length()>(1.62 if small else 2.15):continue
		if score>(.972 if small else .84) and score>best:
			key=id
			best=score
	return key

func _need() -> String:
	if state=='hall':return '堂屋西墙，老电视。'
	if found.has('tape'):return '可带回堂屋放映，也可以先翻看床边和柜里的旧物。'
	if not open:return '靠窗的木柜。握着铜把手，向上推。'
	for id in CLUES:
		if not found.has(id):return {'photo':'看看玻璃柜左侧的小相框。','bracelet':'玻璃柜正中，红绒盒上的银镯。','tape':'玻璃柜右侧，贴着纸条的黑色录像带。','bed':'床沿上系着一截红绳。'}[id]
	return '从木门回堂屋，去老电视那里。'

func guide():
	if puzzle.guide():return
	if state=='film':g.hud.say('空格暂停或继续，按住 R 倒带。',2.7)
	elif state=='after':g.hud.say('去小时候睡的床边。',2.4)
	else:g.hud.say(_need(),3.3)

func handle(e:InputEvent) -> bool:
	if puzzle.handle(e):return true
	if e is InputEventKey and e.keycode==KEY_R and state=='film':
		if e.pressed and not rewind:g.sound.play('radio_key',-7.,TV)
		rewind=e.pressed
		return true
	return false

func suspend():rewind=false

func use():
	if puzzle.use():return
	if state=='after':
		state='done'
		g.trace['old_tape']=true
		g.trace['rewatched']=checked
		g.next_chapter()
		return
	if state=='film':
		paused=not paused
		g.sound.play('radio_key',-7.,TV)
		return
	var id:=_target()
	idle=0.
	if id=='':return
	match id:
		'glass':
			open=true
			g.sound.play('cupboard',-5.,POINTS.glass)
			g.hud.say('一张相片，一只银镯。还有那盘带子。',3.)
		'photo','bracelet','bed','tape':
			found[id]=true
			if id=='tape':cassette.hide()
			var words:={'photo':'这张照片后来做了遗像。背面是她的字：小拇指勾一下，就睡着了。','bracelet':'镯子上有三道金箍。奶奶怕我弄丢，从来不肯摘。','bed':'床柱上这截红绳还在。那年夏天，我的手总垂在床外。','tape':'一九八八年，七月。好像是爸拍的。'}
			g.hud.say(words[id],4.25)
			g.sound.play({'photo':'sleeve','bracelet':'bracelet','bed':'wood_tick','tape':'pickup'}[id],-5.,POINTS[id])
			if id!='tape':
				focus=POINTS[id]
				if id=='bracelet':focus.y+=.067
				if id=='photo':focus.z+=.07
				peek=2.15
		'door':
			if not found.has('tape'):g.hud.say('录像带还在玻璃柜里。',2.6);return
			g.sound.play('door_open',-6.)
			_show_hall(true)
			state='hall'
			peek=0.
			g.place(Vector3(-.82,.194,-1.16),TV)
			g.hud.say('电视旁按 E 接着看，按 Q 回屋。' if film else '电视下面的录像机还插着电。',3.)
		'tv':_start()

func _start():
	state='film'
	g.locked=true
	from_view=g.cam.global_transform
	origin_fov=g.cam.fov
	screen=g.house.find_child('H_CRT_screen',true,false)
	previous=screen.material_override
	film=FILM.new()
	add_child(film)
	film.setup(self)
	screen.material_override=film.crt
	tvglow=OmniLight3D.new()
	add_child(tvglow)
	tvglow.position=TV+Vector3(.14,0,0)
	tvglow.light_color=Color('bcd8f4')
	tvglow.omni_range=1.48
	g.sound.play('vhs_load',-3.,TV)
	player=AudioStreamPlayer.new()
	player.bus=g.sound.buses.fx
	add_child(player)
	var loop:=load('res://mix/generated/tape_01.wav').duplicate() as AudioStreamWAV
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=int(loop.get_length()*loop.mix_rate)
	player.stream=loop
	player.volume_db=-9.
	player.play()
	seconds=0.
	g.hud.say('那年夏天，还是爸在举着摄像机。',3.)

func tick(dt:float):
	elapsed+=dt
	idle+=dt
	if puzzle.tick(dt):return
	if state in ['hall','bedroom']:
		if open and opening<1.:
			opening=minf(1.,opening+dt*1.27)
			glass.position.y=.72*smoothstep(0.,1.,opening)
		aim=_target()
		g.hud.hint='E　'+NAMES[aim] if aim!='' else (_need() if idle>9. else '')
		if peek>0.:
			peek=maxf(0.,peek-dt)
			var facing:float=(-g.cam.global_basis.z).dot(g.cam.global_position.direction_to(focus))
			if facing<.94:peek=0.
			elif peek>.34:g.cam.fov=lerpf(g.cam.fov,31.,minf(1.,dt*17.))
	elif state=='film':
		g.hud.hint=''
		if rewind:
			seconds=maxf(0.,seconds-3.25*dt)
			checked=checked or seconds<puzzle.furthest
		elif not paused:seconds=minf(19.5,seconds+dt)
		player.pitch_scale=1.75 if rewind else 1.0
		player.stream_paused=paused and not rewind
		player.volume_db=-10.
		film.seek(seconds,rewind)
		film.crt.set_shader_parameter('calm',g.calm)
		var frame_time:=floorf(seconds*25.)/25.
		var lum:=1. if g.calm else 1.+.085*sin(frame_time*27.)+(.11 if rewind else 0.)
		film.crt.set_shader_parameter('luminance',lum)
		tvglow.light_energy=.006+.062*lum*(1.-smoothstep(19.17,19.38,seconds))
		var closeup:=Transform3D(Basis(Vector3.UP,PI*.5),TV+Vector3(.64,.016,0))
		var w:=smoothstep(0.,1.15,seconds)*(1.-smoothstep(19.25,20.52,seconds))
		g.cam.global_transform=from_view.interpolate_with(closeup,w)
		g.cam.fov=lerpf(origin_fov,39.,w)
		if seconds>=19.5:
			if puzzle.played:
				paused=true
				return
			player.stop()
			state='voice'
			# V09 is the living-room doorway, outside the recording.
			g.sound.play('vo_v09',0.,puzzle.mouth())
			g.hud.say('「长大了，就想起来了？」',3.4)
	elif state=='voice':
		seconds+=dt
		if g.locked:
			var w:=smoothstep(19.5,20.7,seconds)
			g.cam.global_transform=g.cam.global_transform.interpolate_with(from_view,w)
			g.cam.fov=lerpf(g.cam.fov,origin_fov,w)
			if seconds>=20.7:g.locked=false
		if seconds>=maxf(22.31,19.5+g.sound.length('vo_v09')):
			g.sound.play('scratch',-2.,g.body.position+Vector3(1.4,.63,-.6))
			puzzle.end_first_play()
	elif state=='after':g.hud.hint='E　去童年卧室'

func paint(h,c:Vector2):
	if puzzle.paint(h,c):return
	if state=='bedroom' and open and found.size()>0:
		var line:=''
		for id in CLUES:
			line+=('● ' if found.has(id) else '○ ')+{'photo':'相片','bracelet':'银镯','tape':'旧带','bed':'红绳'}[id]+'    '
		h.text(line,Vector2(82,1015),23,Color('c4b99f'),h.serif)

func cleanup():
	puzzle.cleanup()
	if is_instance_valid(screen):screen.material_override=previous
	if is_instance_valid(player):player.stop()
	g.locked=false
	g.cam.fov=66.
	_show_hall(true)

