extends SceneTree
## Actual Camera3D, chapter collision and physics rays. Advances perception by
## fixed simulation steps. No renderer, player input, actor or director here.

const Perception := preload("res://horror_director/perception.gd")
const GRANDMA := AABB(Vector3(-3.49,0.08,1.67),Vector3(0.74,1.58,0.74))
const FACE := Vector3(-3.08,1.49,2.12)
const OUTSIDE := Vector3(-1.84,0.04,3.2)
const INSIDE := Vector3(-2.42,0.08,3.2)
const STEP := 0.05
var world := preload("res://collision.gd").new()
var body := CharacterBody3D.new()
var cam := Camera3D.new()
var sensor := Perception.new()
var ctx := {"indirect_checked":true, "player":body}
var rows := []
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func record(id: int, ok: bool, scene: String, pre: String, steps: String, actual: String, pending := false) -> void:
	var status := "待验证" if pending else "通过"
	if not ok:
		failed += 1
		status = "未通过"
	print("%03d [%s] %s" % [id,status,actual])
	rows.append({"id":id, "scene":scene, "pre":pre, "steps":steps, "actual":actual, "status":status,
		"evidence":"verification/sight.log #%03d · tests/sight_acceptance.gd" % id})


func frame(n := 1) -> Dictionary:
	var result := {}
	for i in n:
		result = sensor.sample(cam,STEP,ctx)
	return result


func reset() -> void:
	sensor = Perception.new()
	sensor.bind_target("grandma", GRANDMA)
	body.position = OUTSIDE
	cam.fov = 66.0
	cam.look_at(FACE)
	ctx = {"indirect_checked":true,"player":body}


func _run() -> void:
	root.add_child(world)
	var house := Node3D.new()
	world.build(house)
	house.free()
	root.add_child(body)
	var cap := CapsuleShape3D.new()
	cap.height = 1.7
	cap.radius = 0.23
	var shape := CollisionShape3D.new()
	shape.shape = cap
	shape.position.y = 0.85
	body.add_child(shape)
	body.add_child(cam)
	cam.position.y = 1.61
	cam.near = 0.031
	cam.current = true
	await physics_frame
	await physics_frame
	print("Godot ",Engine.get_version_info().string," · Camera3D + collision.gd + player capsule")
	print("样本间隔 0.05 秒。无图形输出，模拟秒数不代表实际墙钟时长。仅测试感知，不运行主线或导演。")
	_behaviour()
	_visibility()
	_stress()
	var directory := ProjectSettings.globalize_path("res://horror_director/verification")
	DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(directory.path_join("sight_rows.json"),FileAccess.WRITE)
	if not file or rows.size() != 26:
		quit(2)
		return
	file.store_string(JSON.stringify(rows,"\t"))
	file.close()
	print("rows=",rows.size()," failed=",failed)
	quit(1 if failed else 0)


func _behaviour() -> void:
	reset()
	var rooms := []
	for p in [Vector3(0,0,10),Vector3(0,0,4),Vector3(0,0.18,-1.2),INSIDE]:
		body.position = p
		rooms.append(frame(12).room)
	record(1,rooms == ["road","yard","hall","kitchen"],"首章四区","使用首章坐标","依次在村路、院、堂屋、灶房采样","识别到 " + str(rooms))
	reset()
	frame()
	body.position.x -= 0.05
	var s := frame()
	record(2,s.player_position.is_equal_approx(body.position) and s.movement_direction == Vector3.LEFT and is_equal_approx(float(s.speed),1.0),
		"灶房门外","脚点与眼位分离","沿负 X 移动 0.05 米","脚点 %s，移动 %s，速率 %.3f m/s" % [s.player_position,s.movement_direction,s.speed])
	cam.look_at(FACE)
	s = frame()
	var error := (s.direction as Vector3).angle_to(cam.global_position.direction_to(FACE))
	record(3,error < 0.001,"灶门","已知目标坐标","将相机对准脸部，与坐标方向比较","夹角误差 %.6f rad" % error)
	reset()
	s = frame(30)
	record(4,s.focus == "grandma" and s.seen.get("grandma") == 1,"灶门","人物代理位于门内","从院子看穿门洞","中心命中 %s，记忆 %s" % [s.focus,s.seen])
	var previous: float = s.dwell
	cam.rotate_y(PI)
	s = frame()
	record(5,absf(previous-1.5)<0.001 and s.dwell == 0.0,"灶门","固定 20 Hz","看向奶奶 1.5 秒再转开","注视 %.2f 秒，转开后 %.2f 秒" % [previous,s.dwell])
	record(6,"turned" in s.flags,"院内","无前次转头","转动 Y 轴 180°","转身标记 " + str(s.flags))
	cam.rotation.x = -0.92
	var down: Array = frame().flags
	cam.rotation.x = 0.78
	var up: Array = frame().flags
	record(7,"looking_down" in down and "looking_up" in up,"院内","相机可旋转","依次俯视与仰视","低头 %s，抬头 %s" % [down,up])
	reset()
	s = frame(100)
	record(8,absf(s.room_time-5.0)<0.001,"院内","首次进入","保持位置 100 帧","院内停留 %.2f 秒" % s.room_time)
	body.position = INSIDE
	frame(12)
	body.position = OUTSIDE
	s = frame(12)
	record(9,s.visits.yard == 2 and "revisit" in s.flags,"灶门","已在院内停留","进灶房再出，跨过 0.32 秒去抖","进入次数 " + str(s.visits))
	ctx.interactions = ["window"]
	frame()
	ctx.erase("interactions")
	frame(20)
	ctx.interactions = ["window","well"]
	frame()
	ctx.erase("interactions")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sensor.dump()))
	sensor.restore(saved)
	s = frame()
	record(10,s.history.size() == 3 and s.interactions == {"window":2,"well":1},"交互接口","输入已确认的交互脉冲",
		"两次窗、一次井，JSON 往返","恢复计数 %s，历史 %d 条。仅测信号输入。" % [s.interactions,s.history.size()])


func _visibility() -> void:
	reset()
	var s := frame()
	cam.rotate_y(PI)
	var away := frame(15)
	record(11,s.visible.grandma and not away.visible.grandma,"门外","玩家自身胶囊已排除","看向奶奶再背对","可见 %s → %s" % [s.visible.grandma,away.visible.grandma])
	body.position = Vector3(-0.9,0,1.93)
	cam.look_at(FACE)
	s = frame(12)
	record(12,not s.visible.grandma and s.focus == "" and not s.safe.grandma,"西灶房外墙","墙和人物属于同一 StaticBody3D","隔墙对准脸部",
		"可见 %s，允许隐变 %s" % [s.visible.grandma,s.safe.grandma])
	body.position = Vector3(2.2,0.18,-2.35)
	var marker := AABB(Vector3(2.08,0.54,-4.52),Vector3(0.24,1.18,0.20))
	sensor.bind_target("probe",marker)
	cam.look_at(Vector3(2.2,0.82,-4.4))
	var low := frame(12)
	cam.look_at(Vector3(2.2,1.59,-4.4))
	var high := frame(12)
	record(13,low.visible.probe and low.focus != "probe" and high.focus == "probe" and not low.safe.probe,
		"堂屋棺木后方","在真实棺木碰撞体后放测试包围盒","分别对准下半部和露出的上半部",
		"局部可见 %s，下部命中 %s，上部命中 %s" % [low.visible.probe,low.focus == "probe",high.focus == "probe"])
	reset()
	var viewport := cam.get_viewport().get_visible_rect()
	var right := Vector2(viewport.end.x,viewport.get_center().y)
	var half := (-cam.global_basis.z).angle_to(cam.project_ray_normal(right))
	cam.rotate_y(half)
	s = frame(15)
	record(14,s.coverage.grandma > 0 and not s.safe.grandma and "screen_or_margin" in s.blocked.grandma,
		"灶门余光","用实际视口反推水平半视角","旋转 %.2f°，让人物压在右边缘" % rad_to_deg(half),
		"裁剪后投影矩形占比 %.4f，阻断 %s" % [s.coverage.grandma,s.blocked.grandma])
	reset()
	frame()
	cam.rotate_y(PI)
	s = frame()
	record(15,not s.safe.grandma and "unstable" in s.blocked.grandma,"门口急转","20 Hz 模拟","单帧旋转 180°",
		"授权被拦截 %s。未检测渲染帧间跳变。" % s.blocked.grandma,true)
	var fovs := []
	for fov in [39,66,104]:
		cam.fov = fov
		cam.look_at(FACE)
		s = frame(12)
		cam.rotate_y(PI)
		away = frame(14)
		if s.visible.grandma and not s.safe.grandma and not away.visible.grandma and away.safe.grandma:
			fovs.append(fov)
	record(16,fovs.size() == 3,"灶门","原生透视相机","切换 FOV，分别看向、背向人物并等稳定","符合预期的 FOV " + str(fovs))
	ctx.flashlight = true
	ctx.flash_dir = cam.global_position.direction_to(FACE)
	ctx.flash_angle = 15.0
	s = frame(12)
	ctx.flashlight = false
	away = frame(12)
	record(17,not s.safe.grandma and away.safe.grandma,"离轴手电接口","相机背向，模拟光束对准目标","开灯再关灯",
		"许可 %s → %s。未接真实手电。" % [s.safe.grandma,away.safe.grandma],true)
	var blocked := []
	for path in ["mirror","glass","tv","floor_shadow","wall_shadow"]:
		ctx.indirect = {"grandma":[path]}
		s = frame(12)
		if not s.safe.grandma and "indirect:"+str([path]) in s.blocked.grandma:
			blocked.append(path)
	record(18,"mirror" in blocked and "glass" in blocked and "tv" in blocked,"反射与屏幕接口","相机背向","逐项报告间接曝光",
		"拦截通道 %s。没有渲染反射画面。" % str(blocked.slice(0,3)),true)
	record(19,"floor_shadow" in blocked and "wall_shadow" in blocked,"阴影接口","相机背向","分别报告地面、墙面投影",
		"拦截通道 %s。未实测明暗变化。" % str(blocked.slice(3)),true)
	reset()
	body.position = Vector3(-3.12,0.08,2.62)
	cam.look_at(FACE)
	var held := 0
	for i in 120:
		s = frame()
		if s.focus == "grandma" and s.visible.grandma and not s.safe.grandma:
			held += 1
	record(20,held == 120,"灶台人物旁","离人物中心约 0.59 米","近看 6 秒","稳定命中且拒绝隐变 %d/120 帧" % held)


func _stress() -> void:
	reset()
	frame(20)
	var blocked := 0
	for i in 30:
		cam.rotate_y(PI)
		var turn := frame()
		if not turn.safe.grandma and "unstable" in turn.blocked.grandma:
			blocked += 1
	record(71,blocked == 30,"灶门","20 Hz 模拟","逐帧连续旋转 180° 共 30 次","拦截变更 %d/30 次，未渲染演出。" % blocked,true)
	reset()
	ctx.door_id = "gate"
	ctx.door_open = false
	frame()
	var edges := 0
	for i in 20:
		for opened in [true,false]:
			world.set_gate_open(opened)
			ctx.door_open = opened
			var edge := "door_opened" if opened else "door_closed"
			if edge in frame().flags and edge not in frame().flags:
				edges += 1
	var s := frame()
	record(72,edges == 40 and s.door_counts.gate == 40 and not s.doors.gate,"院门碰撞与感知",
		"绕过首章单向开门限制，直接切换测试碰撞层","开、关各 20 次，每状态多保持一帧",
		"只在变化帧报告 %d 次，计数 %d。未跑反向门扇动画。" % [edges,s.door_counts.gate],true)
	reset()
	frame(12)
	for i in 20:
		body.position = INSIDE
		frame(12)
		body.position = OUTSIDE
		s = frame(12)
	record(73,s.visits.kitchen == 20 and s.visits.yard == 21,"灶门","从院内起步","出入 20 轮，每侧停 0.6 秒",
		"区域统计 %s。未运行事件调度。" % s.visits,true)
	reset()
	cam.rotate_y(PI)
	s = frame(12000)
	record(74,absf(s.room_time-600.0)<0.01 and "idle" in s.flags,"灶门","背对奶奶","原地模拟 12000 帧",
		"累计 %.2f 秒，标记 %s。未运行事件调度。" % [s.room_time,s.flags],true)
	reset()
	s = frame(6000)
	record(75,absf(s.dwell-300.0)<0.01 and s.seen.grandma == 1 and not s.safe.grandma,"灶门","注视奶奶",
		"保持视线模拟 6000 帧","注视 %.2f 秒，记忆 %d 次。未运行主线。" % [s.dwell,s.seen.grandma],true)
	reset()
	frame()
	var backward := 0
	for i in 20:
		body.position += (cam.global_basis.z * Vector3(1,0,1)).normalized()*0.05
		s = frame()
		if "backward" in s.flags and "retreat" in s.flags:
			backward += 1
	record(76,backward == 20,"灶门外","面朝奶奶","沿水平反向退行一米","识别倒退并远离 %d/20 帧。未运行事件调度。" % backward,true)
