extends Node3D
# Matching two marks on a repair slip is optional. A mistaken choice leaves all three torches available.
const TICKET=Vector3(7.86,1.112,35.54)
const ROW=Vector3(-8.68,1.16,16.49)
var g
var light:SpotLight3D
var tools=[]
var cursor=''
var open=false
var claimed=false
func _tube(parent,loc:Vector3,r:float,h:float,color:String,metal:=.63):
	var n=MeshInstance3D.new();var mesh=CylinderMesh.new();mesh.radial_segments=20;mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h
	var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.metallic=metal;m.roughness=.46;mesh.material=m;n.mesh=mesh;n.position=loc;n.rotation.x=PI*.5;parent.add_child(n)
func build(v):
	g=v.g
	var paper=StandardMaterial3D.new();paper.albedo_texture=preload('res://assets/homestead_paper.jpg');paper.albedo_color=Color('efd3a0')
	v.materials['repair_paper']=paper
	v._piece(TICKET,Vector3(.41,.008,.262),'repair_paper')
	var slip=Label3D.new();slip.font=v.font;slip.font_size=55;slip.pixel_size=.00064;slip.outline_size=0;slip.position=TICKET+Vector3.UP*.006;slip.rotation.x=-PI*.5;slip.modulate=Color('57291e');slip.text='修  理  存  根\n────────\n手电筒　　壹 支\n红线缠钮　尾刻月牙';slip.shaded=true;add_child(slip)
	for i in 3:
		var t=Node3D.new();add_child(t);tools.append(t);t.position=ROW+Vector3((i-1)*.32,.002,0.)
		_tube(t,Vector3.ZERO,.048,.28,'6a6f66');_tube(t,Vector3(0,0,-.13),.061,.075,'373937');_tube(t,Vector3(0,0,.146),.051,.023,'292724')
		for j in 6:_tube(t,Vector3(0,0,-.093+j*.011),.051,.004,'96917e')
		for j in 4:_tube(t,Vector3(0,0,.011+j*.009),.052,.008,'99271a' if i!=2 else '3f493f',.02)
		var l=Label3D.new();l.text='☾' if i!=0 else '×';l.font_size=56;l.pixel_size=.00104;l.outline_size=0;l.shaded=true;l.modulate=Color('e4dfb8');l.position.z=.159;t.add_child(l)
		v._letters(str(i+1),Vector3(t.position.x,1.017,16.703),.064,'f3d397')
	if not g.get('cam'):return
	light=SpotLight3D.new();g.cam.add_child(light);light.position=Vector3(.13,-.11,-.17);light.light_color=Color('ffdda2');light.spot_angle=23.;light.spot_angle_attenuation=1.38;light.spot_range=8.3;light.light_energy=2.1;light.shadow_enabled=true;light.light_volumetric_fog_energy=.55;light.hide()
func hint()->String:
	cursor=''
	var p=g.cam.global_position
	if p.distance_to(TICKET)<1.93 and g.faces(TICKET,.91):cursor='ticket';return 'E　读柜台上的修理存根'
	if not claimed and p.distance_to(ROW)<1.97 and g.faces(ROW,.89):
		cursor='row'
		if open:return '1　红线 ×　　 2　红线 月牙　　 3　黑线 月牙　　 E　放下'
		return 'E　比对待领的手电筒'
	open=false
	return ''
func use():
	var previous=cursor
	hint()
	if cursor!=previous:return
	if cursor=='ticket':
		g.trace.repair_slip=true;g.hud.say('是奶奶的字。去修车铺取手电。开关上缠着红线，筒尾刻着月牙。',5.8)
	elif cursor=='row':
		open=not open
		if open:g.hud.say('还记得商店柜台上那张存根吗？' if g.trace.get('repair_slip',false) else '哪一支是家里的？纸签上写着，存根留在便民商店。',3.6)
func input(key:int)->bool:
	if g.chapter_id!=1 or g.calling or g.locked or (g.secret and g.secret.mode=='caught'):return false
	if key==KEY_L and claimed:
		light.visible=not light.visible;g.sound.play('radio_key',-7,g.cam.global_position);return true
	if not open or key not in [KEY_1,KEY_2,KEY_3] or g.action!='lane' or cursor!='row':return false
	hint()
	if cursor!='row':return false
	if key!=KEY_2 or not g.trace.get('repair_slip',false):
		g.sound.play('bowl',-7,ROW)
		if g.secret:g.secret.noise(ROW,11.,'repair')
		g.hud.say('不对，得同时对上两个记号。' if g.trace.get('repair_slip',false) else '不能随便拿。先去便民商店看看存根。',2.6);return true
	claimed=true;open=false;tools[1].hide();g.trace.borrowed_lamp=true;light.show();g.sound.play('radio_key',-3,ROW);g.hud.say('是这一支。电不太足，回家路上还能用。　L　开关手电',4.);return true
