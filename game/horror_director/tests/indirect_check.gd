extends SceneTree
## Rendered fixture. Never attach the light to the production scene on disk.
## Run in a development build, --fixed-fps 30 -- --director-debug --director-seed=27

const DEST := "res://horror_director/verification/indirect"
const LOCATION := Vector3(-1.72,0.181,-1.82)
const CHAIR := Vector3(3.178,0.57,-2.25)
const ANGLES := {
	"west": [Vector3(-3.13,1.18,-2.22),66.0],
	"floor": [Vector3(-2.57,0.68,-2.61),66.0],
	"wall": [Vector3(-3.4,1.39,-0.47),66.0],
	"wide": [Vector3(-3.15,1.57,-2.12),90.0],
	"zoom": [Vector3(-2.76,1.35,-3.80),39.0]}

var home
var bridge
var shot := SpotLight3D.new()
var previous := {}
var differences := {}
var tests := []
var failed := 0
var prefix := ProjectSettings.globalize_path(DEST)
var control := false
var paired := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	tests.append({"ok":ok,"label":label})
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ",label)


func view(label: String) -> void:
	var cam: Camera3D = home.cam
	cam.fov = ANGLES[label][1] if ANGLES.has(label) else 54.0
	cam.look_at(ANGLES[label][0] if ANGLES.has(label) else CHAIR)


func torch(enabled: bool) -> void:
	shot.visible = enabled
	bridge.set_channels({"flashlight":shot.is_visible_in_tree(),"flash_origin":shot.global_position,
		"flash_dir":-shot.global_basis.z,"flash_angle":shot.spot_angle})


func grab(label: String, frames := 22) -> Image:
	for i in frames:
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	pic.convert(Image.FORMAT_RGB8)
	if label != "":
		check(pic.save_png(prefix+"_"+label+".png")==OK,"save "+label)
	return pic


func compared_frame(label: String, fallback: Image) -> Image:
	if not paired:
		return fallback
	# With temporal reprojection, compare the same frame number in a second
	# identical camera run where the chair has never changed.
	var path := ProjectSettings.globalize_path(DEST)+"_reference_"+label+".png"
	var image := Image.load_from_file(path)
	if not image or image.is_empty() or image.get_size()!=fallback.get_size():
		check(false,"missing control "+path)
		return fallback
	image.convert(Image.FORMAT_RGB8)
	return image


func compare(label: String, a: Image, b: Image) -> Dictionary:
	var left := a.get_data()
	var right := b.get_data()
	var changed := 0
	var notable := 0
	var peak := 0
	var total := 0
	var xy := Vector2i(-1,-1)
	if left!=right:
		var i := 0
		while i<left.size():
			var v := maxi(absi(left[i]-right[i]),maxi(absi(left[i+1]-right[i+1]),absi(left[i+2]-right[i+2])))
			if v>0:
				changed+=1
				total+=v
				if v>2:
					notable+=1
				if peak<v:
					peak=v
					xy=Vector2i((i/3)%a.get_width(),(i/3)/a.get_width())
			i+=3
	var d := {"changed":changed,"over_2":notable,"peak":peak,"peak_location":str(xy),"sum_max_channel":total}
	differences[label]=d
	print("RGB8 ",label," ",d)
	return d


func reflection_guard(common: Dictionary) -> void:
	var origin: Transform3D=bridge.chair.global_transform
	var collision: Transform3D=bridge.chair_body.global_transform
	var env: Environment=home.light.env
	var was_enabled := env.ssr_enabled
	common["fixture"]="Production light and camera. Temporary SSR toggle and reported exposure flags. No added mirrors or live feeds."
	common["original_ssr"]=was_enabled
	common["reflection_probes"]=home.find_children("*","ReflectionProbe",true,false).size()
	common["subviewports"]=home.find_children("*","SubViewport",true,false).size()
	print("Original SSR=",was_enabled," reflection probes=",common.reflection_probes," secondary viewports=",common.subviewports)
	check(not was_enabled and home.cam.is_current(),"018 production camera and default SSR disabled")
	await grab("memory",32)
	check(bridge.frame.seen.get("chair",0)>0,"018 original mesh seen")
	view("west")
	var before := await grab("before")
	check(bridge.frame.safe.chair and bridge.core.reason("HD04",true)=="","018 control: eligible before SSR toggle")
	env.ssr_enabled=true
	var active := await grab("active")
	compare("ssr_on_vs_off",before,active)
	var why: String=bridge.core.reason("HD04",true)
	check(env.ssr_enabled and "indirect_unknown" in bridge.frame.blocked.chair and why.begins_with("unsafe:") and
		not bridge.core.force_event("HD04"),"018 SSR alone withdraws the permit "+why)
	env.ssr_enabled=false
	for source in ["mirror","glass","tv"]:
		bridge.set_channels({"indirect":{"chair":[source]}})
		for i in 18:
			await RenderingServer.frame_post_draw
		why=bridge.core.reason("HD04",true)
		check(why.contains(source) and not bridge.core.force_event("HD04"),"018 reported path only: "+why)
	check(origin==bridge.chair.global_transform and collision==bridge.chair_body.global_transform and
		not bridge.core.world.has("chair"),"018 all refusals preserve original mesh, collider and saved state")
	bridge.set_channels({})
	await RenderingServer.frame_post_draw
	check(not bridge.frame.safe.chair and not bridge.core.force_event("HD04"),"018 no stale permit on first clean frame")
	await grab("restored")
	check(bridge.frame.safe.chair and bridge.core.force_event("HD04") and origin!=bridge.chair.global_transform,
		"018 positive control: fresh permit after clearing channels and waiting")
	env.ssr_enabled=was_enabled
	common["result"]={"checks":tests.size(),"failed":failed,"tests":tests,"differences":differences}
	var file := FileAccess.open(prefix+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(common,"\t"))
	file.close()
	print("checks=",tests.size()," failures=",failed)
	quit(1 if failed else 0)


func _run() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Requires real rendering.")
		quit(2)
		return
	home = load("res://main.tscn").instantiate()
	root.add_child(home)
	current_scene=home
	home.testing=true
	bridge=home.get_node("HorrorDirector")
	home.begin()
	home.close_phone()
	home.hud.hide()
	home.set_process(false)
	home.set_physics_process(false)
	home.set_process_input(false)
	home.body.position=LOCATION
	home.body.rotation=Vector3.ZERO
	home.head.rotation=Vector3.ZERO
	home.light._process(0.0)
	# Preserve the final game's fog, every shadow map and all light parameters.
	# Disable history jitter only for deterministic per-pixel comparison.
	var reflection := "--ssr-guard" in OS.get_cmdline_user_args()
	var temporal := "--temporal" in OS.get_cmdline_user_args() or reflection
	control = temporal and "--control" in OS.get_cmdline_user_args()
	paired = temporal and "--paired" in OS.get_cmdline_user_args()
	if reflection:
		prefix+="_ssr"
	elif control:
		prefix+="_reference"
	elif paired:
		prefix+="_paired"
	elif temporal:
		prefix+="_temporal"
	if not temporal:
		home.light.env.volumetric_fog_temporal_reprojection_enabled=false
	# Freeze independent animation, flicker, incense and motes. The director
	# retains its normal physics tick, collision world and live camera.
	for n in [home.light,home.cast,home.incense]:
		n.set_process(false)
		for child in n.find_children("*","Node",true,false):
			child.set_process(false)
	bridge.core.tuning.chance.fill(0.0)
	home.world.add_child(shot)
	shot.name="TestOnly_OffAxisFlashlight"
	shot.global_position=home.cam.global_position+Vector3(0,-0.22,0)
	shot.look_at(CHAIR)
	shot.spot_angle=15
	shot.spot_range=8
	shot.light_energy=4
	shot.shadow_enabled=true
	shot.light_volumetric_fog_energy=0.22
	torch(false)
	view("chair")
	var before: Transform3D=bridge.chair.global_transform
	var body_before: Transform3D=bridge.chair_body.global_transform
	var common := {"version":Engine.get_version_info().string,"driver":DisplayServer.get_name(),
		"gpu":RenderingServer.get_video_adapter_name(),"position":str(home.cam.global_position),"size":str(root.size),
		"fixture":"Frozen first chapter, no HUD, added off-axis SpotLight3D, manual camera, HD04 debug request.",
		"angles":str(ANGLES),"source":str(shot.global_position),"dir":str(-shot.global_basis.z),
		"spot_angle":shot.spot_angle,"range_m":shot.spot_range,"energy":shot.light_energy,
		"light_clock":home.light.clock,"fog":home.light.env.volumetric_fog_enabled,
		"fog_history":home.light.env.volumetric_fog_temporal_reprojection_enabled,
		"control_without_commit":control,"compare_matched_frames":paired,
		"shadow_mode":bridge.chair.cast_shadow,"seed":str(bridge.core.rng.seed)}
	if reflection:
		await reflection_guard(common)
		return
	print(JSON.stringify(common))
	check(bridge.core.debug and home.cam.is_current(),"production camera + debug director")
	check(bridge.chair is MeshInstance3D and bridge.chair.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"real chair mesh casts shadows")
	var reference := await grab("chair_before",38)
	check(bridge.frame.seen.get("chair",0)>=1,"memory established from the original camera")
	check(not bridge.core.force_event("HD04"),"HD04 blocked under direct observation")
	torch(true)
	var illuminated := await grab("torch_on")
	var light_delta := compare("torch_positive_control",reference,illuminated)
	check(light_delta.over_2>100,"visible light on the real scene")
	var original_mode: int = bridge.chair.cast_shadow
	bridge.chair.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var no_shadow := await grab("torch_shadow_off")
	var shadow_delta := compare("torch_shadow_control",illuminated,no_shadow)
	check(shadow_delta.over_2>10,"chair shadow detectable when facing east with the fixture light")
	bridge.chair.cast_shadow=original_mode
	view("west")
	var lit_west := await grab("west_torch")
	var blocked: Array = bridge.frame.blocked.chair
	print("Off-axis light visibility ",bridge.frame.visible.chair," refusals ",blocked," reason ",bridge.core.reason("HD04",true))
	check(not bridge.frame.visible.chair and "flashlight" in blocked and not bridge.core.force_event("HD04"),
		"017 off-axis live spotlight blocks HD04 behind the camera")
	check(bridge.chair.global_transform==before and bridge.chair_body.global_transform==body_before and
		not bridge.core.world.has("chair"),"017 refused request does not alter mesh, collider or saved state")
	torch(false)
	for label in ANGLES:
		view(label)
		previous[label]=await grab(label+"_before")
		check(bridge.frame.safe.chair,label+" allowed with fixture light off "+str(bridge.frame.blocked.chair))
	view("west")
	var stable := await grab("west_static")
	compare("static_reference",previous.west,stable)
	compare("off_axis_light_off",lit_west,stable)
	var same_view := await grab("",3)
	compare("static_continuous",stable,same_view)
	var eligible: String=bridge.core.reason("HD04",true)
	check(eligible=="","017 no remaining veto after light off and settling: "+eligible)
	if control:
		check(bridge.chair.global_transform==before and bridge.chair_body.global_transform==body_before,
			"control: hold original mesh and collider for full run")
	else:
		var started: bool = bridge.core.force_event("HD04")
		check(started and bridge.chair.global_transform!=before and bridge.chair_body.global_transform!=body_before,
			"HD04 really changed the mesh and collision at the permitted camera pose")
	var immediate := await grab("west_frame1",1)
	var onset := compare("first_render_after_commit",compared_frame("west_frame1",same_view),immediate)
	if not control:
		check(onset.over_2==0,"019 first image after HD04, no change over 2 RGB levels")
	for label in ANGLES:
		view(label)
		var after := await grab(label+"_after")
		var delta := compare(label,compared_frame(label+"_after",previous[label]),after)
		if not control:
			check(delta.over_2==0,"019 "+label+" no change over 2 RGB levels in full frame")
	view("chair")
	var final_chair := await grab("chair_after")
	var positive := compare("chair_visible_positive_control",compared_frame("chair_after",reference),final_chair)
	if not control:
		check(positive.over_2>100,"control: new angle visibly differs when looking back")
	check(home.light.clock==common.light_clock,"production lighting clock frozen throughout comparison")
	common["result"]={"checks":tests.size(),"failed":failed,"tests":tests,"differences":differences,
		"chair_angle_deg":rad_to_deg(bridge.core.world.get("chair",0.0))}
	var file := FileAccess.open(prefix+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(common,"\t"))
	file.close()
	print("checks=",tests.size()," failures=",failed," degrees=",common.result.chair_angle_deg)
	quit(1 if failed else 0)
