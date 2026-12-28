extends Control
# Native canvas is 1920 x 1080. Lettering is drawn from the Windows system fonts.
const PAPER := Color('f2e8cf')
const MUTED := Color('b9b4aa')
const INK := Color('20241f')
const RED := Color('ba4938')
var brush := SystemFont.new()
var serif := SystemFont.new()
var ui := SystemFont.new()
var g
var sel := 0
var last_mouse := Vector2(-1,-1)
var sub := ''
var sub_left := 0.0
var sub_total := 0.0
var hint := ''
var caption := ''
var fade := 0.0
var chapter := 0.0
var phone := false
var call := ''
var credits := 0.0
var show_help := 0.0
var film := ColorRect.new()
var shade := GradientTexture2D.new()
var bank := 0.0

func setup(host):
	g=host
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	brush.font_names=PackedStringArray(['STXingkai','华文行楷','KaiTi','SimSun'])
	serif.font_names=PackedStringArray(['Noto Serif SC','Songti SC','SimSun'])
	ui.font_names=PackedStringArray(['Microsoft YaHei UI','Microsoft YaHei','SimHei'])
	var grad := Gradient.new()
	grad.colors=PackedColorArray([Color(0.008,0.016,0.024,0.93),Color(0.014,0.021,0.027,0.73),Color(0.025,0.03,0.04,0)])
	grad.offsets=PackedFloat32Array([0,0.43,1])
	shade.gradient=grad
	shade.width=512
	shade.height=4
	var shader := Shader.new()
	shader.code="""shader_type canvas_item;
	uniform float amount=1.0;
	void fragment(){
		vec2 pos=(UV-vec2(.5))*vec2(1.11,.97);
		float n=fract(52.982*fract(dot(floor(FRAGCOORD.xy)+floor(TIME*19.)*11.,vec2(.06711056,.00583715))));
		float edge=smoothstep(.14,.755,length(pos));
		COLOR=vec4(.007,.012,.021,clamp((edge*.38+.012+n*.021)*amount,0.,.85));
	}"""
	film.material=ShaderMaterial.new()
	film.material.shader=shader
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(film)
	film.show_behind_parent=true

func say(s,seconds=3.5):
	sub=s
	sub_total=seconds
	sub_left=seconds

func tick(dt):
	if g.mode=='play' and not phone:
		sub_left=maxf(0,sub_left-dt)
		show_help=maxf(0,show_help-dt)
		chapter=maxf(0,chapter-dt)
	if g.mode=='end': credits+=dt
	bank+=dt
	if bank>0.032:
		bank=0.0
		queue_redraw()

func text(s:String,at:Vector2,px:int,col:Color=PAPER,font:Font=serif,center:=false,shadow:=true):
	if center: at.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2.0
	if shadow: draw_string_outline(font,at+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(0.01,0.01,0.01,col.a*0.48))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func box(rect:Rect2,col:Color,r:int):
	var b=StyleBoxFlat.new()
	b.bg_color=col
	b.set_corner_radius_all(r)
	draw_style_box(b,rect)

func items():
	match g.mode:
		'title': return g.title_choices()
		'history':return g.history_choices()
		'restart_meal':return ['保留进度，返回','从第二章开始']
		'confirm':return ['保留进度，返回','从第一章开始']
		'pause': return ['继续守夜','设　　置','重新开始','回到标题','退出游戏'] if g.chapter_id==1 else ['继续守夜','设　　置','回到标题','退出游戏']
		'settings': return ['主音量','画面亮度','鼠标灵敏度','镜头晃动','全屏','环境声','动作音效','人物对白','背景音乐','减少闪烁','画面质量','返回']
		'end': return ['再走一遍','回到标题','退出游戏'] if credits>=2.0 else []
	return []

func row(i:int):
	match g.mode:
		'title': return Rect2(158,549+minf(74.,420./items().size())*i,624,60)
		'history','restart_meal','confirm':return Rect2(165,352+77*i,585,72)
		'pause': return Rect2(165,395+87*i,370,75)
		'settings': return Rect2(166,261+56*i,694,56)
	return Rect2(size.x/2.0-150,645+79*i,300,74)

func point(p:Vector2) -> int:
	for i in range(items().size()):
		if row(i).has_point(p): return i
	return -1

func menu_input(e):
	var list=items()
	if list.is_empty(): return
	if e is InputEventMouseMotion:
		var index=point(e.position)
		if index>=0: sel=index
	elif e is InputEventMouseButton and e.pressed:
		var index=point(e.position)
		if index<0: return
		sel=index
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var reverse=e.button_index==MOUSE_BUTTON_RIGHT or (g.mode=='settings' and e.position.x>475 and e.position.x<625)
			g.choose(sel,-1 if reverse else 1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_W,KEY_UP: sel=posmod(sel-1,list.size())
			KEY_S,KEY_DOWN: sel=posmod(sel+1,list.size())
			KEY_LEFT,KEY_A:
				if g.mode=='settings':g.choose(sel,-1)
			KEY_RIGHT,KEY_D:
				if g.mode=='settings':g.choose(sel,1)
			KEY_ENTER,KEY_SPACE,KEY_E:g.choose(sel,1)
	queue_redraw()

func _draw():
	if not g:return
	var c=size*0.5
	var full=Rect2(Vector2.ZERO,size)
	if g.mode in ['title','pause','settings','end','history','confirm','restart_meal']:
		if g.mode=='end':
			draw_rect(full,Color(0.018,0.024,0.026,clampf(credits*0.54,0,0.97)))
			if credits>0.9:
				text('一 夜　・　完',Vector2(c.x,340),30,MUTED,serif,true)
				text('她还在家',Vector2(c.x,475),106,PAPER,brush,true)
				text('「她比我早来这个家几年。」',Vector2(c.x,551),30,MUTED,serif,true)
		else:
			if g.mode!='title':draw_rect(full,Color(0.01,0.017,0.021,0.63))
			draw_texture_rect(shade,Rect2(0,0,1160,size.y),false)
			if g.mode=='title':
				text('皖 北　 ·　 深 秋',Vector2(173,227),25,Color('cfb999'),serif)
				draw_line(Vector2(178,263),Vector2(265,263),RED,3,true)
				for i in 4:
					text('她还在家'[i],Vector2(133+i*152,[439,428,443,447][i]),[177,161,170,192][i],PAPER,brush)
				draw_rect(Rect2(780,386,47,71),Color('a03429'))
				text('守',Vector2(788,416),29,PAPER,serif,false,false)
				text('夜',Vector2(788,449),29,PAPER,serif,false,false)
				text('回 家　 /　 十 一 月 十 六 日',Vector2(172,521),32,Color('cfc2aa'))
				var help='戴上耳机，循声音走。　换章时自动保存。'
				if items()[sel]=='从晚饭开始':help='从第二章试玩至天亮。另存进度，不计入完整通关。'
				if items()[sel].begins_with('续玩'):help='继续从第二章开始的那次试玩。'
				if items()[sel]=='重玩装睡':help='带着那一夜的经历，重新回到童年床边。'
				text(help,Vector2(176,size.y-75),23,MUTED,ui)
			elif g.mode in ['confirm','history','restart_meal']:
				text('装 睡' if g.mode=='history' else '重 回 老 宅',Vector2(151,220),94,PAPER,brush)
				text({'history':'选择一夜，回到床边。重玩不会改变原记录。','confirm':'进入第二章时，将替换上次未完成的主线进度。','restart_meal':'进入第三章时，将替换从晚饭开始的试玩进度。'}[g.mode],Vector2(174,292),26,MUTED,ui)
			else:
				text('暂 歇' if g.mode=='pause' else '设 置',Vector2(151,246),103,PAPER,brush)
				text(g.chapter_title()+'　　 H  线索　　Esc  返回',Vector2(171,size.y-84),24,MUTED,ui)
		var list=items()
		for i in range(list.size()):
			var rect=row(i)
			var a=rect.position+Vector2(17,48)
			var col=PAPER if sel==i else MUTED
			if g.mode=='end': a.x=c.x
			if sel==i:
				draw_colored_polygon(PackedVector2Array([rect.position+Vector2(0,36),rect.position+Vector2(9,27),rect.position+Vector2(18,36),rect.position+Vector2(9,45)]),RED)
				draw_line(rect.position+Vector2(-35,36),rect.position+Vector2(2,36),RED,2)
			if g.mode!='end': a.x+=22
			text(list[i],a,34 if sel==i else 30,col,serif,g.mode=='end')
			if g.mode=='settings' and i<11:
				text('〈    '+g.value_text(i)+'    〉',Vector2(657,a.y),28,col,ui,true)
		if g.mode=='settings':
			if sel==1:
				box(Rect2(952,363,750,316),Color('080909'),6)
				text('暗部校准',Vector2(1000,437),36,PAPER,serif)
				for i in 5:
					var v=clampf([.012,.047,.089,.144,.211][i]*g.light.brightness,0.,1.)
					draw_rect(Rect2(1000+i*130,473,120,89),Color(v,v,v))
				text('调到第二格勉强可见，后三格能分清。',Vector2(1000,626),26,MUTED,ui)
			elif sel==8:text('本次守夜没有背景音乐。',Vector2(975,804),26,MUTED,ui)
			elif sel==9:text('减弱灯泡明暗变化和录像噪闪，保留剧情画面。',Vector2(975,865),26,MUTED,ui)
			elif sel==10:text('调整边缘平滑和阴影精度，保持原生分辨率。',Vector2(975,865),26,MUTED,ui)
	elif g.mode=='play':
		if not phone:
			var showing_ticket:bool=g.chapter_id==1 and g.village.switch!=null and g.village.bus_ticket.unfolded
			if not g.locked and not (g.secret and g.secret.mode=='caught'):g.stride.paint(self)
			if g.secret:g.secret.paint(self,c)
			if g.part and g.part.has_method('paint'):g.part.paint(self,c)
			if g.save_error:text('进度未能写入磁盘',Vector2(86,size.y-66),24,PAPER,ui)
			if hint!='' and not showing_ticket:
				draw_arc(c,4,0,TAU,24,Color(PAPER,.5),1.15,true)
				if g.secret:
					var w=ui.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+48
					var y=size.y-64 if sub_left<=0. else size.y-224
					box(Rect2(c.x-w/2,y-32,w,49),Color(.004,.008,.012,.61),5)
					text(hint,Vector2(c.x,y),24,PAPER,ui,true)
				else:text(hint,Vector2(c.x,c.y+168),27,PAPER,ui,true)
			elif call=='' and not g.locked and not showing_ticket:draw_circle(c,2.0,Color(PAPER,0.53))
			if call!='':
				text(call,Vector2(c.x,96),26,PAPER,ui,true)
			if chapter>0:
				var alpha=clampf(minf(chapter,5.5-chapter)*1.6,0,1)
				text(g.chapter_title(),Vector2(97,139),44,Color(PAPER,alpha))
				draw_line(Vector2(100,164),Vector2(168,164),Color(RED,alpha),3)
			if show_help>0 and not showing_ticket:
				text('W A S D  走动　　Shift  奔跑　　鼠标  环顾　　右键  细看　　Tab  短信　　H  线索　　Esc  暂停',Vector2(c.x,size.y-55),24,Color(PAPER,minf(show_help,1)),ui,true)
			if sub_left>0:
				var a=clampf(minf(sub_left,sub_total-sub_left)*6.0,0,1)
				var w=serif.get_string_size(sub,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x+60
				box(Rect2(c.x-w/2,size.y-181,w,78),Color(0.004,0.008,0.012,0.56*a),6)
				text(sub,Vector2(c.x,size.y-128),35,Color(PAPER,a),serif,true)
		else: draw_phone(c)
	if g.mode=='end' and g.save_error:text('进度未能写入磁盘',Vector2(c.x,size.y-58),25,PAPER,ui,true)
	if fade>0: draw_rect(full,Color(0.007,0.008,0.01,minf(fade,1)))

func draw_phone(c:Vector2):
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.012,0.014,0.018,.64))
	draw_set_transform(Vector2(c.x-232,c.y-390),-.018)
	box(Rect2(-4,-5,471,808),Color('101113'),55)
	box(Rect2(0,0,462,790),Color('747670'),54)
	box(Rect2(5,6,452,780),Color('25282a'),51)
	box(Rect2(14,16,434,577),Color('101313'),44)
	box(Rect2(169,44,121,9),Color('373a38'),5)
	for i in range(11):draw_circle(Vector2(180+i*10,48),2.5,Color('101112'))
	box(Rect2(39,85,384,462),Color('bac3a4'),5)
	for y in range(90,540,4):draw_line(Vector2(40,y),Vector2(422,y),Color(0.04,0.16,0.1,0.06))
	for i in 4:draw_rect(Rect2(62+i*8,121-i*5,6,8+i*5),INK)
	draw_rect(Rect2(360,108,32,17),INK,false,2)
	draw_rect(Rect2(363,111,19,11),INK)
	text('短 信',Vector2(231,132),26,INK,ui,true,false)
	draw_line(Vector2(50,151),Vector2(410,151),INK,2)
	text('爸',Vector2(67,203),34,INK,ui,false,false)
	text('11/16   15:42',Vector2(233,201),23,INK,ui,false,false)
	var lines=['奶奶今早走了。','你先回去守一夜，','香别断。','明早我来接你。']
	for i in 4:text(lines[i],Vector2(68,270+49*i),31,INK,ui,false,false)
	draw_rect(Rect2(40,488,382,58),INK)
	text('收件箱',Vector2(67,528),26,Color('c3ceb4'),ui,false,false)
	text('返回',Vector2(337,528),26,Color('c3ceb4'),ui,false,false)
	box(Rect2(146,610,170,145),Color('6c716e'),32)
	box(Rect2(154,618,154,129),Color('25282a'),28)
	box(Rect2(188,643,86,78),Color('454948'),13)
	for x in [46,339]:
		box(Rect2(x,624,78,49),Color('414547'),13)
		draw_line(Vector2(x+23,648),Vector2(x+55,648),PAPER,3)
		draw_line(Vector2(x+19,712),Vector2(x+57,712),RED if x>100 else Color('709274'),7)
	draw_set_transform(Vector2.ZERO,0)
	text('E　收起手机',Vector2(c.x,size.y-84),27,PAPER,ui,true)
