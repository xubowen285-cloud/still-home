extends Node3D

var g
var phase := "phone"
var room := preload("res://sleep_room.gd").new()
var visitor := preload("res://sleep_actor.gd").new()
var old_view: Transform3D
var old_env: Environment
var old_fov: float
var clock := 0.0
var age := 0.0
var yaw := 0.0
var pitch := 0.0
const NARROW := 0.21
var slit := NARROW
var wary := false
var replay := false
var coaxed := false
var opening := 0.0
var peeking := false
var inhale := false
var breath_hold := 0.0
var breathing := 0.0
var held := 0
var motion := 0.0
var roll := 0.0
var reaching := 0.0
var gaze_time := 0.0
var detected := false
var closed_test := false
var replay_sms := false
var door_open := 0.0
var distance := 0.0
var seat := 0.0
var lean := 0.0
var pat := 0.0
var reaching_down := 0.0
var tap := 0.0
var retreat := 0.0
var foot := 0
var next_breath := 0.0
var turned := false
const WRIST := Vector3(0.11,0.73,-0.26)


func setup(host, _chapter: int) -> void:
	g = host
	wary = int(g.trace.get("suspicion", 0)) > 0
	var book = g.get("book")
	replay = book != null and book.replay
	door_open = 0.21 if replay else 0.0
	g.locked = true
	g.ambient = false
	g.house.hide()
	g.incense.hide()
	g.light.hide()
	g.hud.hint = ""
	old_view = g.cam.transform
	old_fov = g.cam.fov
	old_env = g.cam.environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0e15")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93aac7")
	env.ambient_light_energy = 0.16
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = g.light.brightness
	env.ssao_enabled = true
	env.ssao_radius = 0.34
	g.cam.environment = env
	g.cam.fov = 68
	add_child(room)
	add_child(visitor)
	room.furnish(g.house,visitor.actor)
	g.sound.bed_test = true
	_play("wind",Vector3(-1.3,1.5,-2.8),-25)
	_pose(0.0)


func cleanup() -> void:
	g.sound.bed_test = false
	g.cam.transform = old_view
	g.cam.environment = old_env
	g.cam.fov = old_fov
	g.hud.hint = ""


func suspend() -> void:
	peeking = false
	slit = NARROW
	opening = 0.0
	inhale = false
	held = 0
	motion = 0.0


func handle(e: InputEvent) -> bool:
	if e is InputEventMouseMotion:
		if phase != "phone" and not replay_sms:
			yaw = clampf(yaw-e.relative.x*0.0023*g.sensitivity,-1.53,1.53)
			pitch = clampf(pitch-e.relative.y*0.0023*g.sensitivity,-0.92,1.09)
		return true
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			peeking = e.pressed
			if not peeking:
				slit = NARROW
				opening = 0.0
				g.hud.queue_redraw()
			return true
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and peeking:
				slit = clampf(slit + (0.12 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -0.12),0.065,1.0)
			return true
	if e is InputEventKey:
		if e.echo:
			return true
		if e.keycode == KEY_TAB:
			if e.pressed and phase not in ["phone","ending"]:
				replay_sms = not replay_sms
				suspend()
			return true
		if phase == "phone" or replay_sms:
			return false
		if e.keycode == KEY_SPACE:
			inhale = e.pressed
			if not inhale:
				breath_hold = 0.0
			return true
		if e.keycode in [KEY_Q,KEY_E]:
			if e.pressed:
				if phase == "choice" or (phase == "cover" and e.keycode == KEY_Q):
					held = e.keycode
					motion = 0.0
					_play("sleeve",WRIST,-7.0,0.92)
			elif held == e.keycode:
				held = 0
				motion = 0.0
			return true
	return false


func use() -> void:
	if replay_sms:
		replay_sms = false
	elif phase == "phone":
		_enter("approach")
		_play("sheet",WRIST,-4)
		g.hud.say("按住右键，睁开一条缝。滚轮调整，松开就闭眼。",5.6)


func guide() -> void:
	match phase:
		"phone": g.hud.say("按 E 收起手机，躺回枕头上。")
		"approach","watch": g.hud.say("右键偷看，滚轮调整眼缝。按住空格可以短暂屏息。",4.0)
		"cover": g.hud.say("趁她停下拍被子，按住 Q 翻身，把手藏进被窝。",4.0)
		"choice": g.hud.say("按住 Q 翻身收手，或按住 E 勾住小指。松手可以反悔。",4.0)


func _enter(next: String) -> void:
	phase = next
	age = 0.0
	held = 0
	motion = 0.0
	replay_sms = false
	g.hud.hint = ""


func _play(key: String, at: Vector3, db: float, speed := 1.0) -> void:
	if g.sound.play(key,db,at,speed) == null:
		push_warning("Missing sleep sound " + key)


func tick(dt: float) -> void:
	g.cam.environment.tonemap_exposure = g.light.brightness
	clock += dt
	var prev := age
	age += dt
	if phase == "phone":
		return
	opening = move_toward(opening,slit if peeking else 0.0,dt*4)
	if inhale:
		breath_hold += dt
	var quiet := inhale and breath_hold < 3.2
	if not quiet:
		breathing += dt * 1.82
		if clock >= next_breath and phase != "ending":
			next_breath = clock + 3.6
			_play("breath",Vector3(-0.10,0.82,0),-15.0,0.97)
	if held:
		motion += dt
	var stretch := 0.0
	var move := 0.0
	match phase:
		"approach":
			door_open = lerpf(0.21 if replay else 0.0,1.0,smoothstep(1.10,3.18,age))
			if prev < 1.1 and age >= 1.1:
				_play("wood_tick",Vector3(-0.48,1.3,-3.06),-2.5,0.67)
			distance = smoothstep(2.3,7.5,age)
			if foot < 8 and distance >= (foot+0.5)/8.0:
				_play("slipper",Vector3(0.10*(-1 if foot%2 else 1),0.1,-3.84+3.04*distance),-2.0,0.88+0.045*(foot%4))
				foot += 1
			seat = smoothstep(7.6,8.86,age)
			if prev < 8.18 and age >= 8.18:
				_play("bed_load",Vector3(0.12,0.48,-0.59),-4)
			pat = 0.0
			var pats := [9.21,9.83,11.63] if wary else [9.31,10.17,11.29]
			for beat in pats:
				pat += exp(-pow((age-beat)/0.122,2))
				if prev < beat and age >= beat:
					_play("quilt",Vector3(0.25,0.64,-0.30),-3.0,1.08-0.03*(beat-9))
			if age > 12.2:
				_enter("cover")
				_play("sheet",WRIST,-7)
		"cover":
			lean = smoothstep(0.0,1.6,age)*0.40
			reaching_down = smoothstep(0.0,1.45,age)
			move = smoothstep(0.0,0.84,motion)
			if held == KEY_Q and motion >= 0.84:
				_enter("watch")
				_play("cloth",WRIST,-4)
		"watch":
			move = 1.0-smoothstep(1.12,2.97,age)
			lean = 0.40 + 0.60*smoothstep(0.8 if wary else 1.1,3.9 if wary else 4.9,age) - 0.73*smoothstep(8.6,10.6,age)
			reaching_down = 1.0 - smoothstep(0.0,1.0,age) + smoothstep(8.7,10.55,age)
			if age > 0.75 and gaze_time >= (0.78 if wary else 1.42) and not detected and not closed_test:
				detected = true
				g.trace.suspicion += 1
				visitor.speech = 0.0
				_play("vo_v10",visitor.eye,-4)
				g.hud.say("刚才眼珠动了一下。",2.85)
			if age >= 5.12 and not detected and not closed_test:
				closed_test = true
				_play("bracelet",WRIST,-6)
			if prev < 5.47 and age >= 5.47:
				_play("sleeve",WRIST,-1,0.68)
				if closed_test:
					g.hud.say("〔自己的袖口慢慢擦过床沿〕",2.6)
			if prev < 7.42 and age >= 7.42:
				_play("breath",Vector3(-0.20,0.85,0.04),-9,0.85)
			if prev < 10.82 and age >= 10.82:
				_play("palm",WRIST,0.0)
			tap = exp(-pow((age-10.84)/0.074,2))+exp(-pow((age-11.05)/0.076,2))
			if age > 11.65:
				tap = 0.0
				_enter("choice")
		"choice":
			if wary and age >= 1.2 and held == 0 and not coaxed and not replay_sms:
				coaxed = true
				visitor.speech = 0.0
				_play("vo_v11",visitor.eye,-4)
				g.hud.say("今儿个，奶奶手冷。",2.8)
			if held == KEY_Q:
				move = smoothstep(0.0,1.45,motion)
			elif held == KEY_E:
				stretch = smoothstep(0.0,1.45,motion)
			if held and motion >= 1.45:
				turned = held == KEY_Q
				g.trace.replaced = not turned
				_play("sheet" if turned else "cloth",WRIST,-3)
				_enter("ending")
		"ending":
			move = 1.0 if turned else 0.0
			stretch = 1.0-move
			if turned:
				lean = 0.27 * (1.0 - smoothstep(0.0,0.75,age))
				reaching_down = 1.0 - smoothstep(0.0,0.55,age)
				seat = 1.0 - smoothstep(0.47,1.22,age)
				retreat = smoothstep(1.22,1.85,age)
				distance = 1.0 - smoothstep(1.85,3.8,age)
				if prev < 0.66 and age >= 0.66:
					_play("bed_release",Vector3(0.04,0.50,-0.54),-2)
				for beat in [2.03,2.52,3.08,3.65]:
					if prev < beat and age >= beat:
						_play("slipper",Vector3(0.0,0.1,-3.84+3.04*distance),-2)
			if age >= (3.92 if turned else 2.8):
				phase = "done"
				g.next_chapter()
				return
	roll = move_toward(roll,move,dt*2.4)
	reaching = move_toward(reaching,stretch,dt*2.4)
	_pose(dt)
	var looking: bool = -g.cam.global_basis.z.dot(g.cam.global_position.direction_to(visitor.eye)) > 0.915
	if peeking and looking and seat > 0.8 and not replay_sms:
		gaze_time += dt * (0.30 if quiet else 1.0) * (0.50 if slit < 0.12 else 1.0)
	else:
		gaze_time = maxf(0.0,gaze_time-3.2*dt)


func _pose(dt: float) -> void:
	var breath := sin(breathing)
	room.pose(door_open,seat,pat,roll,reaching,breath)
	visitor.perform(dt,distance,seat,lean,pat,reaching_down,tap,reaching,retreat)
	g.sound.move_voice(["vo_v10","vo_v11"],visitor.eye-Vector3.UP*.065)
	var eye := Vector3(-0.015,0.849 + 0.004*breath - seat*0.023,0.028)
	eye += Vector3(-0.09,0.035,0.12)*roll
	var down := 0.39 if phase in ["choice","ending"] else 0.0
	if phase == "watch":
		down = 0.39*smoothstep(8.7,10.75,age)
	var up := 0.155 + 0.375*seat - 0.084*lean - down
	var basis := Basis.from_euler(Vector3(pitch+up,yaw+roll*0.89,roll*0.56+0.003*breath))
	g.cam.global_transform = Transform3D(basis,eye)


func paint(h, c: Vector2) -> void:
	if phase == "phone" or replay_sms:
		_message(h,c)
		return
	var dark := Color("030407")
	if opening <= 0.001:
		h.draw_rect(Rect2(Vector2.ZERO,c*2.0),dark)
	elif opening < 1.0:
		for side in [-1.0,1.0]:
			for feather in 5:
				var edge := PackedVector2Array()
				edge.append(Vector2(0,c.y*(1+side)))
				for i in 65:
					var x := i/32.0-1.0
					var width := opening * (1.0 - 0.59*x*x*(1.0-opening))
					edge.append(c+Vector2(x*c.x,side*(width*c.y-feather*2.8)))
				edge.append(Vector2(c.x*2,c.y*(1+side)))
				h.draw_colored_polygon(edge,Color(dark,1.0 if feather == 0 else 0.24))
	var tip := ""
	if phase == "approach" and age > 5.8 and age < 9.2:
		tip = "空格　短暂屏息"
	elif phase == "cover":
		tip = "按住 Q　翻身，把手收进被窝"
	elif phase == "watch" and age < 3.1:
		tip = "右键偷看，或闭眼听她的动静"
	elif phase == "choice":
		tip = "按住 Q 翻身收手　　按住 E 勾住小指　　松开可收回动作"
	if tip and held == 0:
		h.text(tip,Vector2(c.x,c.y*2-62),25,Color("c9bfaa"),h.ui,true)


func _message(h,c: Vector2) -> void:
	h.draw_rect(Rect2(Vector2.ZERO,c*2.0),Color(0.007,0.009,0.013,0.60))
	var ink := Color("232d24")
	h.draw_set_transform(c+Vector2(-253,-321),-0.012)
	h.box(Rect2(-6,-6,518,712),Color("79776e"),43)
	h.box(Rect2(0,0,506,700),Color("181d22"),39)
	h.box(Rect2(191,31,124,10),Color("040608"),5)
	h.box(Rect2(30,71,446,523),Color("b5c3a1"),6)
	for i in range(77,589,4):
		h.draw_line(Vector2(31,i),Vector2(474,i),Color(0.1,0.15,0.09,0.06))
	h.text("爸",Vector2(60,128),35,ink,h.ui,false,false)
	h.text("11/16   23:47",Vector2(270,126),25,ink,h.ui,false,false)
	h.draw_line(Vector2(47,149),Vector2(462,149),ink,2)
	var lines := ["你睡了吗？","","醒着就先别动。","它在找醒着的人。","","她要是碰你的手，","照带子里那样，翻个身，","收回被窝里。"]
	for i in lines.size():
		h.text(lines[i],Vector2(60,198+43*i),30,ink,h.ui,false,false)
	h.text("E　收起手机",Vector2(253,653),27,Color("ddd7c4"),h.ui,true)
	h.draw_set_transform(Vector2.ZERO)
