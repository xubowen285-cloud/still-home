extends Node3D
## 堂屋门框。宿主转发 tick、hint 和 use，不接管输入、任务或存档。
const MARK := 'house_height_mark'
# A03_Porch, right jamb, outer face. The floor is 0.18 m above the yard.
const LOW := Vector3(.804,1.31,.254)
const HIGH := Vector3(.804,1.88,.254)
const AGAIN := Vector3(.804,1.913,.254)
const SOUND_ORIGIN := Vector3(.804,.18,.54)
var g
var old_lines := Node3D.new()
var today := Node3D.new()
var extra := Node3D.new()
var inspected := false
var echoed := false
var thought := false
var echo_left := 0.
var previous_chapter := 0
var pause_time := 0.
var studied := false
var look_time := 0.

func setup(host):
	g=host
	if not get_parent():g.world.add_child(self)
	if not old_lines.get_parent():
		add_child(old_lines)
		add_child(today)
		add_child(extra)
		for i in 4:
			_cut(old_lines,LOW+Vector3(0,[-.196,-.083,0.,.142][i],0),[.038,.06,.047,.054][i],-.04+.027*i,false)
		_cut(today,HIGH,.066,-.043,true)
		_cut(extra,AGAIN,.066,.043,true)
	if not g.hud.draw.is_connected(_edge):g.hud.draw.connect(_edge)
	_sync()

func _cut(parent:Node3D, at:Vector3, width:float, slope:float, fresh:bool):
	var line:=Node3D.new()
	parent.add_child(line)
	line.position=at
	line.rotation.z=slope
	# The lower lip catches the porch light. Leave the jamb material untouched.
	for i in 3:
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(width,.004,.0014) if i==0 else Vector3(width*.93,.00175,.001)
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color('291909') if i==0 else Color('e6bd87' if fresh else 'a68c68')
		material.roughness=.93
		mesh.material=material
		var n:=MeshInstance3D.new()
		n.mesh=mesh
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.add_child(n)
		if i==1:n.position=Vector3(-.001,-.0024,.0006)
		if i==2:
			mesh.size=Vector3(.012,.002,.001)
			n.position=Vector3(width*.35,.002,.0007)
			n.rotation.z=-.9

func _marked() -> bool:
	return g.trace.get(MARK,false)==true

func _sync():
	global_transform=g.house.global_transform
	visible=g.house.is_visible_in_tree() and g.chapter_id in [1,2,3,4]
	today.visible=_marked()
	extra.visible=today.visible and g.chapter_id>=2

func _free() -> bool:
	return g.mode=='play' and not g.changing and not g.hud.phone and not g.calling and g.hud.sub_left<=0. and g.hud.fade<.06

func _target() -> String:
	if not g or g.chapter_id not in [1,2] or not _free() or g.locked or not g.house.is_visible_in_tree():return ''
	if g.chapter_id==1:
		if g.answered or (g.greeted and not g.can_call) or (g.secret and g.secret.mode in ['chase','caught']):return ''
	elif g.part and (g.part.busy>0. or g.part.held):return ''
	var eye:Vector3=g.house.to_local(g.cam.global_position)
	# Only the porch side exposes the cut. The door leaf occludes it indoors.
	if eye.z<.32 or eye.z>1.67 or eye.x>1.05 or eye.x<-.34:return ''
	var aim:Vector3=g.house.global_basis.inverse()*(-g.cam.global_basis.z)
	if aim.z>=-.05:return ''
	var hit:=eye+aim*((LOW.z-eye.z)/aim.z)
	if absf(hit.x-LOW.x)>.105:return ''
	if absf(hit.y-LOW.y)<.26:return 'old'
	if absf(hit.y-HIGH.y)<.125:
		if _marked():return 'paired' if g.chapter_id==2 else 'new'
		if inspected and g.chapter_id==1:return 'cut'
	return ''

func hint() -> String:
	match _target():
		'old':return 'E　摸摸门框上的旧刻痕'
		'cut':return 'E　刻下现在的身高，会出声　　 移开视线放弃'
		'new':return 'E　摸摸刚刻的那一道'
		'paired':return 'E　比一比两道新痕'
	return ''

func use() -> bool:
	match _target():
		'old':
			inspected=true
			var invite:bool=g.chapter_id==1 and not _marked()
			g.hud.say('小时候，奶奶每年都给我量一次。抬头还能再刻一道。' if invite else '最下面那一道，只到我腰间。',3.)
		'cut':
			g.trace[MARK]=true
			_sync()
			g.sound.play('wood_tick',-1.,g.house.to_global(HIGH),.72)
			if g.secret:g.secret.noise(g.house.to_global(SOUND_ORIGIN),9.2,'height_mark')
			g.hud.say('只刻了一道。木屑还扎在指甲里。',2.4)
		'new':g.hud.say('木茬还是白的。',1.8)
		'paired':
			studied=true
			g.hud.say('下面那道是我刚刻的。上面那道，木屑也没掉。',3.)
		_:return false
	return true

func _paused_tape() -> bool:
	return g.chapter_id==4 and g.part and g.part.state=='film' and g.part.paused and not g.part.rewind and g.part.seconds>=.6 and g.part.seconds<=19.15

func tick(dt:float):
	if g.chapter_id!=previous_chapter:
		previous_chapter=g.chapter_id
		echo_left=0.
		pause_time=0.
		if g.chapter_id==1:inspected=false
		if g.chapter_id==2:
			studied=false
			look_time=0.
		if g.chapter_id==4:echoed=false
		if g.chapter_id==5:thought=false
	_sync()
	if not _marked() or g.mode!='play' or g.changing:return
	echo_left=maxf(0.,echo_left-dt)
	if g.chapter_id==2 and not studied:
		# Supper consumes E itself. Looking at the fresh pair also works.
		look_time=look_time+dt if _target()=='paired' else 0.
		if look_time>=.55:use()
	elif g.chapter_id==4 and not echoed:
		pause_time=pause_time+dt if _paused_tape() and _free() else 0.
		if pause_time>=.34:
			echoed=true
			echo_left=3.4
			g.sound.play('wood_tick',-3.,g.house.to_global(AGAIN),.72)
	elif g.chapter_id==5 and not thought and _free() and g.part and g.part.phase=='phone' and not g.part.replay_sms:
		thought=true
		g.hud.say('一闭眼，还是门框上那道新刻痕。',2.6)

# These two lines live in today's HUD margin, outside the 1988 SubViewport.
# Drawing via the HUD keeps the menu, actual tape texture and rewind clean.
func _edge():
	if echo_left<=0. or not _marked() or not _free() or not _paused_tape():return
	var h=g.hud
	var start:Vector2=h.size*.5+Vector2(-670,72)
	var alpha:=smoothstep(0.,.55,echo_left)
	var progress:=smoothstep(0.,.63,3.4-echo_left)
	h.draw_line(start,start+Vector2(92,4),Color(.83,.67,.46,alpha),3.,true)
	h.draw_line(start+Vector2(0,-21),start+Vector2(92*progress,-21-4*progress),Color(.98,.86,.68,alpha),3.,true)
	h.text('堂屋门边 · 此刻',start+Vector2(35,53),23,Color(h.PAPER,alpha),h.serif,true)
