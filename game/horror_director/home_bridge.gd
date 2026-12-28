extends Node
## Add as a child of Home. Before/after passes never own the main audio mix.
signal performance(phase: String, id: String, channels: Dictionary)
const Director = preload("director.gd")
const Sight = preload("perception.gd")
const Grandma = preload("grandmother.gd")
const CHAIR_HOME := Vector3(3.19,0.385,-2.245)
const CHAIR_RESTORED := &"director_bamboo_restored"
const CHAIR_ZONE := AABB(Vector3(1.28,0.04,-4.93),Vector3(2.71,3.12,5.35))
const TARGETS := {
	"portrait":AABB(Vector3(-0.32,1.16,-4.71),Vector3(0.64,0.76,0.39)),
	"grandma":AABB(Vector3(-3.49,0.08,1.67),Vector3(0.74,1.58,0.74)),
	"gate":AABB(Vector3(-1.06,0.03,7.91),Vector3(2.12,2.31,0.32)),
	"well":AABB(Vector3(2.84,0.22,2.37),Vector3(0.58,0.94,0.51)),
	"tv":AABB(Vector3(-3.51,0.87,-2.65),Vector3(0.63,0.72,0.9)),
	"coffin":AABB(Vector3(1.23,0.46,-4.18),Vector3(2.1,0.77,0.9)),
	"board":AABB(Vector3(-3.32,0.86,1.3),Vector3(0.51,0.1,0.5)),
	"radio":AABB(Vector3(-3.3,1.04,-4.5),Vector3(0.57,0.32,0.36)),
	"window":AABB(Vector3(1.36,1.09,-0.1),Vector3(0.88,1.42,0.41)),
	"bicycle":AABB(Vector3(-3.75,0.01,7.31),Vector3(1.77,1.18,0.59))}
var host
var core
var eye := Sight.new()
var grandma := Grandma.new()
var routine := preload("res://horror_director/kitchen_routine.gd").new()
var frame := {}
var chair: Node3D
var chair_body: CollisionShape3D
var pane: Node3D
var tv_light: OmniLight3D
var next_beam := -1.0
var _next_wood := -1.0
var beam_slot := -1
var original := {}
var modulation := []
var step := 0.0
var heard := 0.0
var previous := {}
var _gate := false
var _dial_ticket := 0


var _extras := {}
var _dev := false
var _cursor := 0
var _panel: Label
var _draw_after := 0.0
var samples := PackedInt32Array()
var profile := false

class BeforeMix extends Node:
	var bridge
	func _process(_dt): bridge.release_mix()

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 90
	process_physics_priority = 90
	host = get_parent()
	if host.is_node_ready(): attach()
	else: host.ready.connect(attach,CONNECT_ONE_SHOT)

func attach():
	var seed_value := randi()
	_dev = OS.is_debug_build() and "--director-debug" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if OS.is_debug_build() and arg.begins_with("--director-seed="): seed_value = int(arg.get_slice("=",1))
	core = Director.new(seed_value)
	core.debug = _dev
	core.available = _available
	core.execute = _execute
	core.cue.connect(_on_cue)
	grandma.bind(host.cast)
	routine.bind(host)
	host.cast.routine=routine
	host.cast.chop.connect(_on_chop)
	for id in TARGETS: eye.bind_target(id,TARGETS[id])
	chair = host.house.find_child("H_Mended_bamboo_chair",true,false)
	pane = host.house.find_child("A05_Window1_Left",true,false)
	if chair is MeshInstance3D:
		original.chair = chair.transform
		chair_body = _chair_collider(host.physics)
		if chair_body: original.collider = chair_body.transform
		_update_chair(0.0)
	if pane: original.window = pane.transform
	for n in host.light.get_children():
		if n is OmniLight3D and n.position.distance_to(Vector3(-2.6,1.2,-2.15)) < 0.02: tv_light = n
	var before := BeforeMix.new()
	before.bridge = self
	before.process_priority = -90
	add_child(before)
	if _dev: _debug_setup()

func _on_chop():
	if host.active and host.gate_open: core.story("C102","first contact")

func _available(e: Dictionary) -> String:
	match e.effect:
		"yard_lull":
			if not is_instance_valid(host.sound.yard): return "missing:yard"
		"fire_near","fire_dip":
			if not is_instance_valid(host.sound.fire) or not is_instance_valid(host.sound.yard) or not is_instance_valid(host.light.flame): return "missing:fire"
		"candle_breathe":
			if not host.seen: return "story:portrait_pending"
			if host.light.lamps.size()!=2 or not is_instance_valid(host.light.lamps[0]) or not is_instance_valid(host.light.lamps[1]): return "missing:candle"
		"tv_glint":
			if not is_instance_valid(tv_light): return "missing:reflection"
		"grandma_pause","grandma_listen":
			if routine.owns() or not grandma.can_begin(e.effect): return "actor:unavailable"
		"chair_turn":
			if not is_instance_valid(chair_body) or not is_instance_valid(chair): return "missing:chair"
			if core.world.has("chair") or not chair.transform.is_equal_approx(original.chair): return "chair:claimed"
		"window_ease":
			if not is_instance_valid(pane): return "missing:window"
			if core.world.has("window") or not pane.transform.is_equal_approx(original.window) or _extras.get("window_claimed",false): return "window:claimed"
		"beam_tick":
			if not host.sound.has_method("play_at") or not host.sound.bank.has("wood_tick"): return "missing:wood_tick"
			if host.sound.elapsed < next_beam or host.sound.next_events.get("wood_tick",INF)-host.sound.elapsed < 40.0: return "beam:cooldown"
		_: return "adapter:unknown"
	return ""

static func _chair_collider(physics: Node) -> CollisionShape3D:
	for n in physics.find_children("*","CollisionShape3D",true,false):
		if n.position.distance_to(CHAIR_HOME) < 0.04 and n.shape is BoxShape3D:
			return n
	return null

static func _chair_delta(pivot: Vector3, angle: float) -> Transform3D:
	var delta := Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO)
	delta.origin = pivot-delta.basis*pivot
	return delta

# Keep only the committed prop state in the host's chapter-start save. The
# live house already has the pose. A later chapter may move it independently.
func retain_props(state: Dictionary) -> void:
	state.erase("bamboo_deg")
	if not core or not core.world.has("chair") or not is_instance_valid(chair): return
	state.bamboo_deg = roundi(rad_to_deg(core.world.chair))
	chair.set_meta(CHAIR_RESTORED,true)

static func restore_props(house: Node, physics: Node, state: Dictionary) -> void:
	var degrees = state.get("bamboo_deg",0)
	if typeof(degrees) not in [TYPE_INT,TYPE_FLOAT] or float(degrees) not in [12.0,16.0]: return
	var prop := house.find_child("H_Mended_bamboo_chair",true,false) as MeshInstance3D
	if not prop or prop.has_meta(CHAIR_RESTORED): return
	var shape := _chair_collider(physics)
	if not shape: return
	var delta := _chair_delta(prop.transform.origin,deg_to_rad(degrees))
	prop.transform = delta*prop.transform
	shape.transform = delta*shape.transform
	prop.set_meta(CHAIR_RESTORED,true)

func _update_chair(angle: float):
	if not is_instance_valid(chair) or not original.has("chair"): return
	var delta := _chair_delta(original.chair.origin,angle)
	chair.transform = delta*original.chair
	if is_instance_valid(chair_body): chair_body.transform = delta*original.collider
	eye.bind_target("chair",(chair.global_transform * chair.get_aabb()).grow(0.035))

func _window(angle: float):
	if not is_instance_valid(pane): return
	pane.transform = Transform3D(Basis(Vector3.UP,angle)*original.window.basis,original.window.origin)

func _execute(e: Dictionary, plan: Dictionary) -> bool:
	match e.effect:
		"chair_turn":
			if not frame.safe.get("chair",false): return false
			var angle := deg_to_rad(12.0 if plan.variant == 0 else 16.0)
			_update_chair(angle)
			core.world.chair = angle
		"window_ease": core.world.window = 0.0
		"grandma_listen","grandma_pause": return grandma.begin(e.effect,plan.duration,int(plan.variant))
		"beam_tick":
			var at := Vector3(-2.44 if frame.position.x>0 else 2.44,2.68,-1.19)
			beam_slot = host.sound.play_at("wood_tick",at,{"group":"amb","db":-13.0,"priority":10,"event":"director.HD10","index":0})
			if beam_slot < 0: return false
			plan.source = str(at)
	return true

func _on_cue(phase: String, e: Dictionary, detail: Dictionary):
	if phase in ["finish","interrupt"]:
		release_mix()
		if e.effect.begins_with("grandma_"): grandma.end()
		if e.effect == "window_ease" and phase == "finish":
			core.world.window = deg_to_rad(4.0)
			_window(core.world.window)
		if beam_slot >= 0 and is_instance_valid(host.sound) and host.sound.slots.size()>beam_slot:
			var slot: Dictionary = host.sound.slots[beam_slot]
			if slot.spec.get("event","")=="director.HD10": slot.player.stop()
			beam_slot = -1
	performance.emit(phase,e.id,{"audio":e.audio,"animation":e.animation,"light":e.light,"detail":detail,"plan":core.active.duplicate()})

func _mix(node: Node, key: String, multiplier: float, offset := 0.0):
	if not is_instance_valid(node): return
	var base: float = node.get(key)
	node.set(key,base*multiplier+offset)
	modulation.append([node,key,base,node.get(key)])

func release_mix():
	for m in modulation:
		if is_instance_valid(m[0]) and is_equal_approx(m[0].get(m[1]),m[3]): m[0].set(m[1],m[2])
	modulation.clear()

func _process(dt):
	if not core: return
	if _dev and _panel.visible:
		_draw_after -= dt
		if _draw_after<=0: _refresh()
	if core.active.is_empty(): return
	if host.mode != "play" or host.calling or host.greeted or host.hud.phone:
		core.cancel("host")
		return
	var a: Dictionary = core.active
	var u := clampf(a.elapsed/a.duration,0,1)
	var k: float = pow(sin(PI*u),2)*a.strength
	match core.catalog[a.id].effect:
		"yard_lull": _mix(host.sound.yard,"volume_db",1,-8*k)
		"fire_near":
			_mix(host.sound.yard,"volume_db",1,-5*k)
			_mix(host.sound.fire,"volume_db",1,2.6*k)
		"candle_breathe":
			_mix(host.light.lamps[a.variant as int],"light_energy",1-0.68*k)
			_mix(host.light.lamps[1-int(a.variant)],"light_energy",1+0.38*k)
		"tv_glint": _mix(tv_light,"light_energy",1-0.75*k)
		"fire_dip":
			_mix(host.light.flame,"light_energy",1-0.61*k)
			_mix(host.sound.fire,"volume_db",1,-6*k)
		"window_ease":
			if not is_instance_valid(pane) or _extras.get("window_claimed",false):
				core.cancel("window:claimed")
				core.world.erase("window")
			else:
				core.world.window = deg_to_rad(4.0)*smoothstep(0.0,1.0,u)
				_window(core.world.window)

# Host may supply current indirect visibility (reflection/TV/shadows), torch,
# busy owners and confirmed interactions. Nothing here samples a real device.
func set_channels(state: Dictionary): _extras = state.duplicate(true)

func _physics_process(dt):
	if not core or host.mode != "play": return
	var t0 := Time.get_ticks_usec()
	var busy: Array = _extras.get("busy",[]).duplicate()
	var actions: Array = _extras.get("interactions",[]).duplicate()
	_extras.erase("interactions")
	if host.hud.phone: busy.append("phone")
	if host.opening: busy.append("H101")
	if host.bow>0: busy.append("H102")
	if host.hud.sub_left>0: busy.append("dialogue")
	if host.greeted: busy.append("call" if host.calling else "C104")
	if host.gate_open != _gate:
		_gate = host.gate_open
		eye.bind_target("gate",(host.leaf_l.global_transform * host.leaf_l.get_aabb()) if _gate else TARGETS.gate)
	for key in host.visited:
		if not previous.has(key): actions.append("kitchen_window" if key=="window" else key)
	previous = host.visited.duplicate()
	if host.prayed and not core.story_seen.has("H102"): actions.append("altar")
	# Home advances its ticket on both accepted calls and cancellations. A
	# dial and Tab can arrive between successive physics frames.
	var ticket: int = host.attempt
	var new_call := ticket > _dial_ticket
	for n in range(_dial_ticket+1,ticket+1):
		actions.append("dial" if n%2 else "dial_cancel")
	_dial_ticket = ticket
	var connected: bool = host.calling and not host.dialing and not host.answered
	if connected and not core.story_seen.has("C107"): actions.append("connect")
	var p: Vector3 = host.body.global_position
	var near := p.x < -0.64 and p.x > -1.96 and p.z > 2.72 and p.z < 3.78
	var contact: bool = step > host.step_dist and near and host.gate_open
	step = host.step_dist
	heard = 2.4 if contact else maxf(0,heard-dt)
	var facts := []
	if near: facts.append("near_kitchen")
	if heard>0: facts.append("heard_step")
	if not host.greeted and host.cast.turn<0: facts.append("cooking")
	if host.gate_open: facts.append("gate_open")
	if host.greeted: facts.append("greeted")
	var ctx := _extras.duplicate()
	# First chapter has static glass and no live feeds. The protected region
	# encloses the full east floor/wall projection, not just the chair mesh.
	ctx.merge({"player":host.body,"stage":"1","door_id":"gate","door_open":host.gate_open,
		"interactions":actions,"facts":facts,"busy":busy,"grandma_heard":contact,
		"last_event":core.last_event,"active":core.active.get("id",""),"sweep":{"chair":CHAIR_ZONE,"grandma":routine.WORK},
		"indirect_checked":_extras.get("indirect_checked",true) and not host.light.env.ssr_enabled and not host.opening,
		"found":["portrait"] if host.seen else []},true)
	if host.sound.has_method("play_at"):
		var deadline: float = host.sound.next_events.get("wood_tick",INF)
		if _next_wood >= 0 and deadline > _next_wood: next_beam = host.sound.elapsed+40.0
		_next_wood = deadline
	frame = eye.sample(host.cam,dt,ctx)
	if host.hud.phone or host.opening:
		frame.focus = ""
		frame.dwell = 0
	if not host.get("secret"):grandma.tick(dt,frame)
	core.frame = frame
	if host.active: core.story("H103")
	if host.opening: core.story("H101")
	if host.visited.has("yard"): core.story("C101")
	if host.seen: core.story("C103")
	if host.prayed: core.story("H102")
	if host.greeted: core.story("C104")
	if host.cast.spoken: core.story("C105")
	if host.calling or new_call: core.story("C106")
	if connected: core.story("C107")
	if host.answered: core.story("C108")
	core.tick(dt,frame)
	routine.observe(dt,frame,grandma.effect.is_empty() and core.active.is_empty())
	if profile: samples.append(Time.get_ticks_usec()-t0)

func save_barrier() -> String:
	if routine.owns():return "kitchen_contact"
	if not core or not host.active: return "inactive"
	if host.opening or host.bow > 0 or host.hud.phone: return "interaction"
	if host.calling or host.answered: return "call"
	if host.greeted and not host.can_call: return "greeting"
	if not core.active.is_empty() and core.active.id in ["HD07","HD08","HD10"]: return "contact"
	return ""

# Bundle this payload with the corresponding host checkpoint. The host must
# restore its own story, camera, collision, sound and actor before the first draw.
func _identity() -> Array:
	return [host.gate_open,host.prayed,host.seen,host.greeted,host.can_call]

func snapshot() -> Dictionary:
	if save_barrier() != "": return {}
	return {"schema":1,"anchor":_identity(),"director":core.dump(),"eye":eye.dump(),
		"grandma":grandma.dump(),"heard":heard,"beam_wait":maxf(0,next_beam-host.sound.elapsed)}

func _in_range(value,lo: float,hi: float) -> bool:
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(value) and value>=lo and value<=hi

func restore(data: Dictionary) -> bool:
	# No prop resets in the player's view. Require a covered load or paused menu.
	if not get_tree().paused and host.hud.fade < 0.999: return false
	if save_barrier() != "" or data.get("schema") != 1 or data.get("anchor") != _identity(): return false
	for k in ["director","eye","grandma"]:
		if not data.get(k) is Dictionary: return false
	var d: Dictionary = data.director
	var actor: Dictionary = data.grandma
	if not core.valid(d) or not eye.valid(data.eye) or d.stage != "1": return false
	if actor.get("effect") != "" or actor.get("walking",true) or actor.get("stage") != "1": return false
	if not _in_range(actor.get("variant"),0,1) or not _in_range(actor.get("pace"),0,0.62): return false
	if not _in_range(actor.get("heard"),0,2.4) or not _in_range(data.get("heard"),0,2.4) or not _in_range(data.get("beam_wait"),0,40): return false
	if d.active.get("id","") in ["HD07","HD08","HD10"]: return false
	for key in d.world:
		if key not in ["chair","window"]: return false
	# HD04 commits its mesh and collider synchronously. Losing just the prop
	# value would otherwise reset the chair while its one-shot stayed spent.
	if d.counts.has("HD04") != d.world.has("chair"): return false
	if d.world.has("chair"):
		if not _in_range(d.world.chair,0.20,0.28) or not is_instance_valid(chair_body) or not is_instance_valid(chair): return false
		if not is_equal_approx(d.world.chair,deg_to_rad(12.0)) and not is_equal_approx(d.world.chair,deg_to_rad(16.0)): return false
	if d.world.has("window"):
		if not d.counts.has("HD09") or not _in_range(d.world.window,0,0.07) or not is_instance_valid(pane) or _extras.get("window_claimed",false): return false
	if not core.restore(d): return false
	eye.restore(data.eye)
	grandma.restore(actor)
	heard = data.heard
	step = host.step_dist
	next_beam = host.sound.elapsed + data.beam_wait
	_next_wood = -1.0
	previous = host.visited.duplicate()
	_dial_ticket = host.attempt
	frame = {}
	_update_chair(core.world.get("chair",0.0))
	if not _extras.get("window_claimed",false): _window(core.world.get("window",0.0))
	return true

func _exit_tree():
	routine.detach()
	if core:
		core.cancel("unload")
		core.available = Callable()
		core.execute = Callable()
		core.frame = {}
	frame = {}
	release_mix()
	grandma.bind(null)

func _debug_setup():
	var layer := CanvasLayer.new()
	layer.layer = 55
	add_child(layer)
	_panel = Label.new()
	_panel.visible = false
	_panel.position = Vector2(24,18)
	_panel.add_theme_font_size_override("font_size",23)
	_panel.add_theme_constant_override("outline_size",6)
	_panel.add_theme_color_override("font_outline_color",Color.BLACK)
	layer.add_child(_panel)

func _input(event):
	if not _dev or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_F3: _panel.visible = not _panel.visible
	if not _panel.visible or core.ambient.is_empty(): return
	var id: String = core.ambient[_cursor].id
	match event.keycode:
		KEY_F4: _cursor = (_cursor+1)%core.ambient.size()
		KEY_F5: core.force_event(id)
		KEY_F6: core.reset_test(id)
		KEY_F7: core.export_log("user://director.json")
	_refresh()

func _refresh():
	_draw_after = 0.2
	var d: Dictionary = core.diagnostic(core.ambient[_cursor].id)
	_panel.text = "DIRECTOR    %s   %s    seed %s   T %.1f    %s\n" % [d.stage,d.room,d.seed,d.tension,grandma.state]
	_panel.text += "%s   %s  x%d   CD %.1f   rest %.1f   active %s\n" % [d.id,d.why,d.count,d.cooldown,d.rest,d.active.get("id","-")]
	_panel.text += "focus %s %.2fs   grandma visible %s\n" % [d.focus,d.dwell,d.visible.get("grandma",false)]
	for h in d.history: _panel.text += "%.2f   %s   %s   %s\n" % [h.time,h.id,h.phase,h.note]
	_panel.text += "F3 show   F4 next   F5 try   F6 reset   F7 export"


