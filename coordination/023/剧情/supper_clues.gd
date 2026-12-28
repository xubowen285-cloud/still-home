extends RefCounted
## 023-剧 · 第二章 step 4，掉筷后至捡筷前。无节点、时钟、输入、存档或音频依赖。
## ID 是线索档案编号。refs 只引用既有导演记录，不注册事件。
const CLUES := [
	{"chapter":1,"id":"SC01","refs":["C106","C107"],"anchor":"灶房门与院墙",
	 "clue":"同样的脚步，绕到墙后只剩隔墙闷响。她会朝石子响的地方偏头。",
	 "infer":"躲开目光还要压低拨号声。先把她引向反方向，或隔实墙拉开距离。",
	 "payoff":"饭桌上，她先找你的手，还是先看那碗饭？"},
	{"chapter":2,"id":"SC02","refs":["C205","C206","C202","C203"],"anchor":"门侧饭碗、电视、落筷",
	 "clue":"电视一响她就转头。端起饭碗，蓝边掠过她的眼睛时，她会偏头找你。",
	 "infer":"她想看你低头时盯哪里。让她转开，或隔着碗沿低头。",
	 "payoff":"无论如何，筷子拿起来时她接的都是你的手。"},
	{"chapter":3,"id":"SC03","refs":["D12","C302","C303","C304"],"anchor":"东窗、灯芯、堂屋门",
	 "clue":"窗扣紧了，火苗还歪着。门底的纸灰往屋里滚。",
	 "infer":"风有两路。先分辨窗风和门底穿堂风，再从背风面护灯。",
	 "payoff":"亮起来的灯照到右手的月牙烫伤。饭桌那头又响了一声筷子。"},
	{"chapter":4,"id":"SC04","refs":["D17","D18","C403","C404"],"anchor":"玻璃柜与录像机",
	 "clue":"银镯有三道金箍。坐着的人的手都在床面上，孩子的袖子却从下方被托起来。",
	 "infer":"沿着袖子倒带，看第一只碰到孩子的手从哪儿来。",
	 "payoff":"真正把手送回被子里的是戴镯子的那只。"},
	{"chapter":5,"id":"SC05","refs":["D25","C504","C509","C512","C513"],"anchor":"童年床边",
	 "clue":"鞋底擦远了，床板却没有松。练习时翻身，能听到床和袖子先后回弹。",
	 "infer":"用床板而非鞋声判断重量，趁手离开被沿翻身。",
	 "payoff":"练习只教会收手。最后那两下才由玩家亲自决定。"},
	{"chapter":6,"id":"SC06","refs":["C606","C607","C608"],"anchor":"包子袋、父亲的另一只手",
	 "clue":"父亲留意到卷袖的动作。饭桌上是两道折痕，随后刮平。",
	 "infer":"观察谁先做了这个动作，谁停了一下才接。",
	 "payoff":"她比我早来这个家几年。"}
]

# state 是可序列化的值。每次 advance 返回新值，event 只维持一次调用。
static func begin(trace: Dictionary) -> Dictionary:
	var seen := bool(trace.get("phone_seen", false))
	var escapes := maxi(0, int(trace.get("phone_escapes", 0)))
	var retries := maxi(0, int(trace.get("phone_retries", 0)))
	return {"phase":"ready", "route":"", "misses":0, "seconds":0.0,
		"opening":"wrist" if seen else ("door" if escapes > 0 else "rice"),
		"window":4.4 - (0.7 if seen else 0.0) - (0.3 if escapes > 0 else 0.0),
		"retry_help":retries > 0, "event":"", "pressure":0}

# 用 mine.global_transform 计算奶奶双眼中点到玩家眼睛的遮挡。
# 碗的局部高度 0.026..0.054 m，半径至少 0.055 m，留余量排除擦边。
static func bowl_blocks(eyes: Vector3, viewer: Vector3, bowl: Transform3D) -> bool:
	if not eyes.is_finite() or not viewer.is_finite() or not bowl.is_finite(): return false
	if absf(bowl.basis.determinant()) < 0.000001 or eyes.is_equal_approx(viewer): return false
	var local := bowl.affine_inverse()
	var a := local * eyes
	var d := local * viewer - a
	var lo := 0.0
	var hi := 1.0
	if absf(d.y) < 0.000001:
		if a.y < 0.026 or a.y > 0.054: return false
	else:
		var t0 := (0.026 - a.y) / d.y
		var t1 := (0.054 - a.y) / d.y
		lo = maxf(lo, minf(t0, t1))
		hi = minf(hi, maxf(t0, t1))
		if lo > hi: return false
	var p := Vector2(a.x, a.z)
	var v := Vector2(d.x, d.z)
	var t := clampf(-p.dot(v) / maxf(v.length_squared(), 1e-10), lo, hi)
	return (p + v * t).length_squared() <= 0.050 * 0.050

# 只在 step 4 且能自由操作时调用。focus 需宿主先核对距离、视锥、遮挡。
# press 是一次新按下。turn 是实际头部转向电视的权重。visible 不包含手中碗。
static func advance(state: Dictionary, dt: float, focus: String = "", press: bool = false,
		turn: float = 0.0, covered: bool = false, visible: bool = true) -> Dictionary:
	var s := state.duplicate()
	s.event = ""
	if s.phase == "done": return s
	var elapsed := maxf(dt, 0.0) if is_finite(dt) else 0.0
	if s.phase == "tv":
		s.seconds = maxf(0.0, float(s.seconds) - elapsed)
		if s.seconds <= 0.0:
			s.phase = "ready"
			s.event = "look_back"
	if not press: return s
	if s.phase == "blocked":
		if focus == "mine":
			s.phase = "ready"
			s.event = "hands_back"
		return s
	match focus:
		"screen":
			if s.phase == "ready":
				s.phase = "tv"
				s.seconds = maxf(3.1, float(s.window) - 0.3 * int(s.pressure))
				s.event = "retune"
		"mine":
			if s.phase == "ready":
				s.phase = "lift"
				s.event = "raise"
			elif s.phase in ["lift", "rim"]:
				s.phase = "ready"
				s.event = "lower"
		"face":
			if s.phase == "lift":
				s.phase = "rim"
				s.event = "steady"
		"drop":
			# 真的背过脸或实际挡住目光才算安全。不能靠按开关那一帧捡筷。
			if s.phase == "tv" and turn >= 0.78 and s.seconds > 0.0:
				s.route = "tv"
			elif s.phase == "rim" and covered:
				s.route = "bowl"
			elif not visible:
				s.route = "occluded"
			else:
				s.misses += 1
				s.pressure = 1
				s.seconds = 0.0
				s.phase = "blocked"
				s.event = "wrist_stop"
				return s
			s.phase = "done"
			s.seconds = 0.0
			s.event = "pickup_" + str(s.route)
	return s

# 离开饭桌、暂停消除暂态，不消除拦手代价。宿主同步放碗、还原转头。
static func suspend(state: Dictionary) -> Dictionary:
	var s := state.duplicate()
	s.event = ""
	if s.phase in ["lift", "rim", "tv"]:
		s.phase = "ready"
		s.seconds = 0.0
	return s

# 在原 step 4 启动前合并回最新 trace，不覆盖其它调查结果。重复结算幂等。
static func commit(state: Dictionary, trace: Dictionary) -> Dictionary:
	var out := trace.duplicate(true)
	if state.phase != "done" or out.has("supper_trial"): return out
	out["supper_trial"] = {"route":state.route, "misses":state.misses}
	out["suspicion"] = int(out.get("suspicion", 0)) + int(state.pressure)
	return out

# 用相机朝向挑一个近处的目标，外部先剔除被实墙或桌面挡住的点。
# mine 用桌上原位，端碗后仍可瞄准空位放回。face 用 granny.eyes。
static func aimed(camera: Transform3D, clear_points: Dictionary) -> String:
	var best := ""
	var score := 0.0
	var view := -camera.basis.z.normalized()
	for id in ["screen", "mine", "face", "drop"]:
		if not clear_points.has(id): continue
		var delta: Vector3 = clear_points[id] - camera.origin
		var limit := 1.6 if id == "screen" else (1.78 if id == "drop" else 1.72)
		if delta.length() > limit or delta.length() < 0.04: continue
		var alignment := view.dot(delta.normalized())
		var minimum := 0.991 if id == "mine" else (0.978 if id == "face" else 0.966)
		if alignment > minimum and alignment > score:
			score = alignment
			best = id
	return best

# 确认稳碗时锁定当时的手臂方向，低头只移动眼睛。移动身体会改变遮挡。
static func raised_pose(camera: Transform3D) -> Transform3D:
	return Transform3D(Basis.IDENTITY, camera.origin - camera.basis.z.normalized() * 0.29 - Vector3.UP * 0.04)
