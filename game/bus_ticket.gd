extends Node3D
## 村口末班车。先读取棚内画出来的线段，再由终点牌倒排时刻。
## 不接管输入或摄像机。以 game/village.gd 的局部坐标为准。
const MAP := Vector3(-4.187,1.737,53.19)
const KEY := 'bus_stamp_compared'
const TIMES := [17*60+20,17*60+15]
const FLAT := 5
const SLOPE := 10
const GREEN := Color('243f37')
const RED := Color('8a3528')
const PAPER := Color('e1d6b9')
const FIBRE := preload('res://assets/homestead_paper.jpg')
var g
var v
var board:Label3D
var end_time := -1
var stops := PackedVector2Array()
var schedule := PackedInt32Array()
var ready_to_play := false
var seen_sign := false
var unfolded := false
var face := 0
var flipped := false
var pins := [0,7]
var note := ''
var errors := 0
var click_rest := 0.
var turn_rest := 0.
var came_from_stop := false
var ordinary := false
var punched := false
var echo_delay := -1.
var hint_time := 0.

static func clock_text(minutes:int) -> String:
	return '%02d:%02d'%[floori(minutes/60.),minutes%60]

static func timetable(points:PackedVector2Array, arrival:int) -> PackedInt32Array:
	var out:=PackedInt32Array()
	if points.size()<2 or arrival<0:return out
	out.resize(points.size())
	out[-1]=arrival
	for i in range(points.size()-2,-1,-1):
		out[i]=out[i+1]-(SLOPE if absf(points[i].y-points[i+1].y)>.01 else FLAT)
	return out

func _read_scene() -> bool:
	# station_detail builds its 7 narrow green bars before village._flush().
	# Convert +Z (left of the map when viewed from the road) to paper -X.
	for item in v.get_children():
		if item is Label3D and item.position.distance_to(v.NOTICE)<.10 and item.text.contains('末班车'):
			board=item
			var parts:=board.text.get_slice('末班车',1).strip_edges().split(':')
			if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():return false
			end_time=parts[0].to_int()*60+parts[1].to_int()
	if not board:return false
	var bars:Array[Transform3D]=[]
	for tr:Transform3D in v.batches.get('344b40',[]):
		if tr.origin.distance_to(MAP)<.92 and absf(tr.basis.x.length()-.014)<.001 and tr.basis.z.length()>.1:
			bars.append(tr)
	bars.sort_custom(func(a,b):return a.origin.z>b.origin.z)
	for tr in bars:
		var half:Vector3=tr.basis.z*.5
		if half.z<0.:half=-half
		var a:=tr.origin+half-MAP
		var b:=tr.origin-half-MAP
		var start:=Vector2(-a.z,-a.y)
		if stops.is_empty():stops.append(start)
		if stops[-1].distance_to(start)>.002:return false
		stops.append(Vector2(-b.z,-b.y))
	schedule=timetable(stops,end_time)
	return stops.size()==8 and schedule.has(TIMES[0]) and schedule.has(TIMES[1])

func build(village):
	v=village
	g=v.g
	ready_to_play=_read_scene()
	if not ready_to_play:
		push_warning('Bus comparison inactive. Check terminal lettering and route bars before _flush().')
		return
	# Existing line map has a blank lower right margin beside the queue notice.
	v._letters('平段五分　斜段十分',MAP+Vector3(.006,-.375,-.45),.044,'823d2c',PI/2)
	if g.get('hud') and not g.hud.draw.is_connected(_draw_ticket):g.hud.draw.connect(_draw_ticket)

func _solved() -> bool:
	return g.trace.get(KEY,false)==true

func _available() -> bool:
	return ready_to_play and g.chapter_id==1 and g.mode=='play' and not g.changing and not g.locked and not g.hud.phone and not g.calling and not g.answered and v.is_visible_in_tree() and not (g.secret and (g.secret.alert or g.secret.mode=='caught'))

func _near_map() -> bool:
	if not _available():return false
	var eye:Vector3=g.cam.global_position
	var p:Vector3=v.to_local(eye)
	if p.x< -3.54 or p.x> -2.39 or absf(p.z-MAP.z)>1.59:return false
	var at:Vector3=v.to_global(MAP)
	return g.faces(at,.79) and g.physics.stalk_clear(eye,at)

func can_read_notice() -> bool:
	if not _available() or not board:return false
	var p:Vector3=v.to_local(g.cam.global_position)
	if p.x<=board.position.x or p.distance_to(board.position)>2.4 or not g.faces(board.global_position,.82):return false
	return g.physics.stalk_clear(g.cam.global_position,board.global_position)

func read_notice() -> bool:
	if not can_read_notice():return false
	seen_sign=true
	hint_time=7.
	return true

func hint() -> String:
	if not _near_map():return ''
	if unfolded:return 'E　收起车票'
	return 'E　复看车票和线路图' if _solved() else 'E　拿出车票，对照棚里的线路图'

func use() -> bool:
	if not _near_map():return false
	unfolded=not unfolded
	if unfolded:
		if _solved():
			pins=[schedule.find(TIMES[0]),schedule.find(TIMES[1])]
			flipped=true
			seen_sign=true
			note=_result()
		elif not seen_sign:note='终点的时刻印糊了。路边那块绿牌上还有。'
		else:note='把每面票戳移到它在时刻表上对应的站。'
		g.sound.play('ticket_flip',-8.)
	return true

func input(key:int) -> bool:
	if not unfolded or not _near_map():return false
	if key not in [KEY_LEFT,KEY_RIGHT,KEY_T,KEY_ENTER,KEY_KP_ENTER]:return false
	if key==KEY_T:
		face=1-face
		flipped=true
		if turn_rest<=0.:
			g.sound.play('ticket_flip',-10.,Vector3.ZERO,1.08 if face else .96)
			turn_rest=.26
	elif not _solved():
		if key==KEY_LEFT or key==KEY_RIGHT:
			pins[face]=clampi(pins[face]+(1 if key==KEY_RIGHT else -1),0,stops.size()-1)
		elif click_rest<=0.:_compare()
	return true

func _result() -> String:
	return '同一天，同一台打票机。下车戳竟比上车戳早了%d分钟。'%(TIMES[0]-TIMES[1])

func _compare():
	if not seen_sign:
		note='还缺终点到站时刻。收票后去看绿牌正面。'
		return
	if not flipped:
		note='纸背上还有一道湿印。'
		return
	var first:int=schedule[pins[0]]
	var second:int=schedule[pins[1]]
	if first==TIMES[0] and second==TIMES[1]:
		g.trace[KEY]=true
		note=_result()
		g.sound.play('ticket_punch',-7.)
		return
	# Do not reveal the correct stops. A failed punch snaps this face back to
	# the paper edge. The other clip stays exactly where the player left it.
	errors+=1
	click_rest=.55
	if first==second:note='两枚戳相差五分钟，不能夹在同一个站。'
	elif first<TIMES[0] and second>TIMES[1]:note='顺着图往终点走，时刻只会越来越晚。再看两枚戳的先后。'
	else:note='夹子滑了。终点往回倒算，每条斜线要多算五分钟。'
	var wrong:int=face if schedule[pins[face]]!=TIMES[face] else 1-face
	pins[wrong]=0 if wrong==0 else stops.size()-1
	g.sound.play('ticket_punch',-5.,v.to_global(MAP),.83)
	if g.secret:g.secret.noise(v.to_global(Vector3(-3.04,0,MAP.z)),6.,'bus_clip')

func tick(dt:float):
	if not ready_to_play:return
	if not _available():
		unfolded=false
		return
	if unfolded and not _near_map():unfolded=false
	click_rest=maxf(0.,click_rest-dt)
	turn_rest=maxf(0.,turn_rest-dt)
	hint_time=maxf(0.,hint_time-dt)
	var pos:Vector3=v.to_local(g.body.global_position)
	if pos.z>49.:came_from_stop=true
	if not came_from_stop or pos.z>44. or pos.z<31. or absf(pos.x)>2.1:return
	if g.hud.sub_left>0. or g.hud.fade>.03 or g.shock.busy or (g.secret and g.secret.mode!='home'):return
	if _solved():
		if punched:return
		if echo_delay<0.:
			g.sound.play('ticket_flip',-9.,Vector3.ZERO,.82)
			echo_delay=.46
			return
		echo_delay=maxf(0.,echo_delay-dt)
		if echo_delay>0.:return
		punched=true
		g.sound.play('ticket_punch',-6.,Vector3.ZERO,.76)
		g.hud.say('隔着衣袋，打票钳又响了。票边多了一个孔。',3.6)
	elif not ordinary:
		ordinary=true
		g.sound.play('sleeve',-14.)
		g.hud.say('口袋里那张车票，边角硌着手。',2.5)

func _draw_ticket():
	if not _available():return
	var h=g.hud
	var c:Vector2=h.size*.5
	if not unfolded:
		if hint_time>0. and g.hud.sub_left<=0. and v.to_local(g.body.position).z>49.:
			h.text('车票还在口袋里。棚里的线路图上写着每段要走多久。',c+Vector2(0,-302),26,h.PAPER,h.serif,true)
		return
	if not _near_map() or g.hud.fade>.03:return
	var origin:=c-Vector2(596,352)
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.008,.013,.013,.38))
	h.draw_set_transform(origin)
	h.box(Rect2(6,9,1192,612),Color(.025,.022,.016,.56),6)
	h.box(Rect2(0,0,1192,612),PAPER,5)
	h.draw_texture_rect(FIBRE,Rect2(0,0,1192,612),false,Color(1.,.97,.86,.43))
	for x in [395,795]:
		h.draw_line(Vector2(x,1),Vector2(x+3,611),Color(.19,.12,.03,.07),5.)
		h.draw_line(Vector2(x+3,1),Vector2(x+6,611),Color(1.,.98,.83,.25),2.)
	h.draw_rect(Rect2(16,16,1160,580),GREEN,false,2.)
	h.text('乡 村 班 车　·　末 班',Vector2(52,71),34,GREEN,h.serif,false,false)
	h.text('平段五分　斜段十分',Vector2(448,68),25,GREEN,h.serif,false,false)
	var end:=clock_text(end_time) if seen_sign else '— —'
	h.text('终点到站　'+end,Vector2(882,69),28,RED,h.ui,false,false)
	h.draw_line(Vector2(48,93),Vector2(1144,93),GREEN,2.)
	var points:=PackedVector2Array()
	for i in stops.size():
		var point:=Vector2(596,217)+stops[i]*Vector2(630,490)
		points.append(point)
		if i>0:h.draw_line(points[i-1],point,GREEN,5.,true)
	for i in points.size():
		var pos:=points[i]
		h.draw_circle(pos,12.,GREEN,true,-1.,true)
		h.draw_circle(pos,7.,PAPER,true,-1.,true)
		if i==0 or i==stops.size()-1:h.text('始发站' if i==0 else '终点站',pos+Vector2(0,49),23,GREEN,h.serif,true,false)
		if _solved() and not i in pins:h.text(clock_text(schedule[i]),pos+Vector2(0,80),21,GREEN,h.ui,true,false)
	for i in 2:
		if i==1 and not flipped:continue
		var spot:=points[pins[i]]
		var tint:=RED if face==i else GREEN
		var off:= -52. if i==0 else 54.
		var label:=spot+Vector2(0,off)
		if pins[i] in [0,stops.size()-1] and i==1:label.y+=32.
		h.draw_line(spot,label,tint,2.)
		h.box(Rect2(label-Vector2(44,19),Vector2(88,38)),tint,3)
		h.text(clock_text(TIMES[i]),label+Vector2(0,8),22,PAPER,h.ui,true,false)
	h.draw_line(Vector2(48,354),Vector2(1144,354),GREEN,1.)
	h.draw_set_transform(origin+Vector2(65,381),-.027)
	h.box(Rect2(4,5,458,184),Color(.18,.12,.06,.19),3)
	h.box(Rect2(0,0,458,184),Color('edd3a9'),3)
	h.draw_texture_rect(FIBRE,Rect2(0,0,458,184),false,Color(1.,.84,.68,.46))
	for y in range(6,183,12):
		h.draw_circle(Vector2(457,y),3.4,Color('ac9673'))
	h.draw_rect(Rect2(10,10,438,164),RED,false,1.5)
	h.text('乡村客票　　11 月 16 日　　末班',Vector2(28,49),24,RED,h.serif,false,false)
	h.draw_dashed_line(Vector2(22,64),Vector2(435,64),RED,1.,7.)
	h.text('上车' if face==0 else '下车',Vector2(29,118),28,GREEN,h.serif,false,false)
	h.text(clock_text(TIMES[face]),Vector2(212,123),46,RED,h.ui,false,false)
	h.text('随车机 07　　　正反两戳共用一钟',Vector2(28,158),20,GREEN,h.serif,false,false)
	for i in (2 if punched else 1):h.draw_circle(Vector2(413,98+i*30),9.,Color('493d31'),true,-1.,true)
	h.draw_set_transform(origin)
	h.text('票面　·　上车' if face==0 else '票背　·　下车',Vector2(569,412),28,RED,h.serif,false,false)
	h.text(note,Vector2(569,460),22,GREEN,h.serif,false,false)
	var controls:='T　翻面　　　 E　收起' if _solved() else '← →　移动票戳　　 T　翻面　　 回车　核对　　 E　收起'
	h.text(controls,Vector2(569,542),21,GREEN,h.ui,false,false)
	h.draw_set_transform(Vector2.ZERO)
