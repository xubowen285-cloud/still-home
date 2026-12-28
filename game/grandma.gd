# First chapter performance. All distances are in metres. The actor faces +Z in bind pose.
extends Node3D

signal chop
signal speak

const BASE := Vector3(-3.12, 0.081, 2.035)
const BOARD := Vector3(-3.068, 0.942, 1.55)
const BOWL := Vector3(-3.365, 0.868, 1.687)
const BEATS := [0.39, 0.44, 1.22, 0.47, 1.12, 0.55, 0.94, 0.41, 1.72, 0.46]
# (onset, peak, release, jaw opening), timed to audio/grandma.wav.
const SYLLABLES := [
	Vector4(0.09,0.24,0.39,0.55), Vector4(0.34,0.45,0.63,0.91),
	Vector4(0.57,0.72,0.90,0.77), Vector4(1.13,1.25,1.37,0.79),
	Vector4(1.38,1.45,1.60,0.46), Vector4(1.55,1.69,1.83,0.89)
]
const START_YAW := PI - 0.05
const END_YAW := 0.78
var actor: Node3D
var sk: Skeleton3D
var face: MeshInstance3D
var lashes: MeshInstance3D
var iris: StandardMaterial3D
var glance := Vector2.ZERO
var glance_goal := Vector2.ZERO
var glance_due := 0.0
var eye_lead := Vector2.ZERO
var offer := 0.0
var knife: Node3D
var bowl: Node3D
var rest := {}
var joints := {}
var time := 0.0
var beat := 0
var period := 0.0
var requested := false
var listen := 0.0
var turn := -1.0
var spoken := false
var speaking := false
var vowels := 0.0
var mouth := 0.0
var gaze := 0.0
var pitch := 0.0
var blink_due := 2.36
var blink_left := 0.0
var rnd := RandomNumberGenerator.new()
var routine
var stalk: RefCounted
var _settling: RefCounted

func _ready() -> void:
	rnd.seed = 19780719
	actor = (load("res://assets/grandma.glb") as PackedScene).instantiate()
	add_child(actor)
	sk = actor.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		var k := String(sk.get_bone_name(i))
		joints[k] = i
		rest[k] = sk.get_bone_global_rest(i)
	face = actor.find_child("grandma_face*", true, false)
	lashes = actor.find_child("grandma_eyelashes*", true, false)
	_morphs(face, true)
	_morphs(lashes, false)
	_personalize()
	_meal()
	_update(0.0)

func bind_kitchen(homestead: Node) -> void:
	knife = homestead.find_child("F_菜刀", true, false)
	_update(0.0)

func greet() -> void:
	requested = true

func set_speaking(value: bool) -> void:
	if value and not speaking:
		vowels = 0.0
	speaking = value

func _process(delta: float) -> void:
	if routine and routine.advance(delta):return
	_update(delta)

# The route controller owns the world trajectory. It may run in physics
# ticks or while automatic processing is disabled by the chapter director.
func stalk_at(feet: Vector3, forward: Vector3, speed: float, mode: String, dt: float) -> void:
	if not stalk:
		if _settling and _settling.setting_down:
			stalk = _settling
		else:
			stalk = preload("res://stalk_pose.gd").new()
			stalk.begin(self)
		_settling = null
	stalk.perform(self,feet,forward,speed,mode,maxf(dt,0.0))

func stalk_end() -> void:
	if not stalk:
		return
	_settling = stalk
	stalk = null
	_settling.finish(self)
	_update(0.0)

func _update(dt: float) -> void:
	if stalk:
		return
	time += dt
	if _settling:
		if _settling.resume_meal(self,dt):
			_settling = null
		return
	var lift := 0.0
	if turn < 0.0:
		period += dt
		var duration: float = BEATS[beat]
		if period >= duration or (requested and not spoken and duration - period > 0.52):
			if period >= duration:
				chop.emit()
			period = 0.0
			beat = (beat + 1) % BEATS.size()
			if requested and not spoken:
				turn = 0.0
				# Keep the blade down for one quiet beat after the last impact.
				listen = .68
		else:
			var t := clampf((period - duration + 0.355) / 0.355, 0.0, 1.0)
			lift = smoothstep(0.0, 0.66, t) * (1.0 - smoothstep(0.66, 1.0, t))
	else:
		if listen>0.:listen=maxf(0.,listen-dt)
		else:turn += dt
		if turn >= 2.63 and not spoken:
			spoken = true
			speak.emit()
	_kitchen_pose(dt,lift)

func _kitchen_pose(dt: float, lift: float, rest_blade := -1.0, sample_time := -1.0, aim := Vector3.INF) -> void:
	var pose_time:float=turn if sample_time<0. else sample_time
	var breath := sin(time * 1.69 + 0.18 * sin(time * 0.49)) + 0.16 * sin(time * 3.38)
	var lay := smoothstep(0.12, 0.51, pose_time) if rest_blade < 0.0 else rest_blade
	var reach := smoothstep(0.52, 1.21, pose_time)
	var pickup := smoothstep(1.2, 1.86, pose_time)
	var spin := smoothstep(1.65, 2.86, pose_time)
	var follow := smoothstep(1.53, 2.44, pose_time)
	var yaw := lerpf(START_YAW, END_YAW, spin)
	# A small sideways weight transfer before each step. The soles stay planted
	# between strides because the leg solve below uses fixed floor coordinates.
	var shift := 0.027 * sin(PI * spin) + 0.013 * sin(4.0 * PI * spin)
	actor.position = BASE + Vector3(shift, -0.016 * sin(PI * spin), 0.099 * spin)
	actor.rotation.y = yaw
	var view := get_viewport().get_camera_3d()
	if view and follow > 0.0:
		# The revised head sits in front of the sternum; looking from the feet
		# made her appear to stare over the player's shoulder at close range.
		var offset:Vector3 = (aim if aim.is_finite() else view.global_position) - actor.to_global(Vector3(0.0,1.412,0.147))
		var angle := wrapf(atan2(offset.x, offset.z) - END_YAW, -PI, PI)
		var target_yaw := clampf(angle, -0.86, 0.86)
		var target_pitch := clampf(-atan2(offset.y, maxf(Vector2(offset.x,offset.z).length(), 0.05)), -0.32, 0.19)
		var ease := 1.0 - exp(-dt*5.6)
		gaze += clampf((target_yaw-gaze)*ease, -dt*1.48, dt*1.48)
		pitch += clampf((target_pitch-pitch)*ease, -dt*0.94, dt*0.94)
		eye_lead = Vector2(clampf(target_yaw-gaze,-0.19,0.19),clampf(target_pitch-pitch,-0.085,0.085))
	# On the second half of the greeting she lifts the bowl towards the player,
	# pauses, then relaxes. The head inclines independently from the torso.
	offer = smoothstep(3.49,4.25,pose_time) * (1.0-smoothstep(5.14,6.94,pose_time))
	var bend := lerpf(0.25 + 0.105 * reach, 0.104 + 0.035 * offer, pickup) + 0.011 * breath + lift * 0.012
	var torso_yaw := (smoothstep(1.47, 2.67, pose_time) - spin) * (END_YAW - START_YAW) + 0.28 * gaze * follow + 0.23 * (reach - pickup)
	var spine := Basis(Vector3.UP, torso_yaw * 0.48) * Basis(Vector3.RIGHT, bend * 0.52)
	var chest := Basis(Vector3.UP, torso_yaw) * Basis(Vector3.RIGHT, bend) * Basis(Vector3.BACK,0.02*sin(time*0.68)*pickup)
	_set_rotation("spine", Basis.IDENTITY, spine)
	_set_rotation("chest", spine, chest)
	var nod := 0.0 if aim.is_finite() else 0.061*exp(-pow((pose_time-3.03)/0.22,2.0)) - 0.035*exp(-pow((pose_time-4.19)/0.31,2.0))
	var hy := (follow - spin) * (END_YAW - START_YAW) + gaze * follow + 0.18 * (reach - pickup) + 0.011*sin(1.39*time)
	if requested and sample_time<0. and pose_time>=0.:hy-=.19*smoothstep(0.,.49,.68-listen)*(1.-smoothstep(.16,.95,pose_time))
	var hx := lerpf(0.55 + 0.02 * sin(time * 0.93), pitch + nod + 0.018 + 0.007*breath, follow)
	var neck := Basis(Vector3.UP, lerpf(torso_yaw, hy, 0.41)) * Basis(Vector3.RIGHT, lerpf(bend, hx, 0.4))
	var head := Basis(Vector3.UP, hy) * Basis(Vector3.RIGHT, hx) * Basis(Vector3.BACK, 0.019 * sin(time * 0.78) + 0.027 * follow + 0.041 * offer)
	_set_rotation("neck", chest, neck)
	_set_rotation("head", neck, head)
	var cleaver := Basis(Vector3.UP, 1.77) * Basis(Vector3.RIGHT, 1.55 * lay) * Basis(Vector3.BACK, lift * 0.22)
	var contact := BOARD + Vector3(0.023, 0.0023 + 0.087 * lift, 0.026)
	if knife:
		knife.global_transform = Transform3D(cleaver, contact - cleaver * Vector3(0, 0.071, 0.014))
	var handle := contact + cleaver * Vector3(-0.174,0.073,0.0)
	var carry := actor.to_global(Vector3(0.006 * sin(time*1.1), 0.951 + 0.004 * breath + 0.045*offer, 0.353 + 0.039*offer))
	bowl.position = BOWL.lerp(carry, pickup) + Vector3.UP * (0.073 * sin(PI * pickup))
	bowl.rotation.y = yaw
	var back := _point("spine") + spine * (_point("chest") - _point("spine"))
	for side in [-1, 1]:
		var s := float(side)
		var suffix := ".L" if side == 1 else ".R"
		var a := back + chest * (_point("arm" + suffix) - _point("chest"))
		var hand := actor.to_local(bowl.position) + Vector3(s * 0.119, 0.047, -0.057)
		var target := actor.to_local(handle) + Vector3(-0.017,0.059, -0.024) if side == -1 else actor.to_local(BOARD + Vector3(-0.099,0.084,0.087))
		hand = target.lerp(hand, reach) + Vector3(0,0.095,-0.016) * sin(PI * reach)
		var fore := _solve("arm", "forearm", "hand", suffix, a, hand, Vector3(s*0.49,-1.0,-0.53), chest)
		var angle := lerpf(-0.62 if side == -1 else -0.97, -1.12, reach)
		var twist := lerpf(0.05 if side == -1 else 0.86, -0.18, reach)
		var palm := Basis(Vector3.UP,-s*(0.23+0.14*reach)) * Basis(Vector3.RIGHT,angle) * Basis(Vector3.BACK,-s*twist)
		_set_rotation("hand" + suffix, fore, palm)
		_fingers(suffix,s,lerpf(1.0 if side == -1 else 0.36, 0.45,reach)-0.26*sin(PI*reach))
		_step(suffix,side,yaw,pose_time)
	_expression(dt,follow)

# Delta transforms here are relative to the imported global rest pose, not the
# local axes of the joints. This keeps sleeves and fingers on the skinned arm.
func _point(k: String) -> Vector3:
	return rest[k].origin

func _set_rotation(k: String, parent: Basis, delta: Basis) -> void:
	var i: int = joints[k]
	var r: Basis = rest[k].basis
	var local := sk.get_bone_rest(i).basis * r.transposed() * parent.transposed() * delta * r
	sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())

func _solve(upper: String, lower: String, end: String, suffix: String, a: Vector3, c: Vector3, pole: Vector3, parent: Basis) -> Basis:
	var u := _point(lower+suffix) - _point(upper+suffix)
	var v := _point(end+suffix) - _point(lower+suffix)
	var d := (c-a).normalized()
	var span := maxf(0.04,c.distance_to(a))
	# Soften elbow/knee extension near full reach to avoid a straight-arm pop.
	var soft := 0.026 if upper == "arm" else 0.004
	var limit := u.length()+v.length()-0.0002
	if span > limit - soft:
		span = limit - soft * exp((limit - soft - span)/soft)
	var along := 0.5 * (span + (u.length_squared()-v.length_squared())/span)
	var elbow := d*along + pole.slide(d).normalized()*sqrt(maxf(0,u.length_squared()-along*along))
	var first := Basis(Quaternion(u.normalized(),elbow.normalized()))
	var second := Basis(Quaternion((first*v).normalized(),(d*span-elbow).normalized())) * first
	_set_rotation(upper+suffix,parent,first)
	_set_rotation(lower+suffix,first,second)
	return second

func _step(suffix: String, side: int, yaw: float, pose_time:float) -> void:
	var step_t := pose_time-1.5-(0.32 if side == 1 else 0.0)
	var step1 := smoothstep(0.0,0.42,step_t)
	var step2 := smoothstep(0.71,1.14,step_t)
	var t := step1 * 0.45 + step2 * 0.55
	var rel := Basis(Vector3.UP,lerpf(START_YAW,END_YAW,t)-yaw)
	var pt := rel * _point("foot"+suffix) + actor.basis.transposed() * (BASE+Vector3.BACK*0.099*t-actor.position)
	pt.y += 0.039 * (sin(PI*step1)+sin(PI*step2))
	var calf := _solve("thigh","shin","foot",suffix,_point("thigh"+suffix),pt,Vector3.BACK,Basis.IDENTITY)
	_set_rotation("foot"+suffix,calf,rel)

func _fingers(suffix: String, side: float, grip: float) -> void:
	for finger in range(1,6):
		var total := Basis.IDENTITY
		for joint in 3:
			var k := "finger%d-%d%s" % [finger,joint+1,suffix]
			var axis := Vector3(0.06*(finger-3),-0.1,-side).normalized()
			var deg: float = [47.0,63.0,32.0][joint]
			if finger == 1:
				axis = Vector3(0,1,0.4*side).normalized() if joint == 0 else Vector3.RIGHT
				deg = 20.0
			var before := total
			total = total * Basis(axis,deg_to_rad(deg)*grip)
			_set_rotation(k,before,total)

func _personalize() -> void:
	# The material is shared with the packaged scene. Never tint the resource
	# itself, otherwise reloading the chapter progressively darkens the skin.
	for mask in ["grandma_face*", "grandma_hands*"]:
		var part := actor.find_child(mask,true,false) as MeshInstance3D
		if not part:
			continue
		var mat := part.get_active_material(0).duplicate() as StandardMaterial3D
		if mat:
			mat.normal_scale = 0.46
			mat.metallic_specular = 0.23
			mat.metallic = 0.0
			mat.roughness = 0.84
			mat.albedo_color = Color("f3f6f8")
			mat.vertex_color_use_as_albedo = part == face
			part.set_surface_override_material(0, mat)
	# Thin, light strands were flashing white under the kitchen bulb.
	for part: MeshInstance3D in actor.find_children("Comb strokes*", "MeshInstance3D", true, false):
		var hair := part.get_active_material(0).duplicate() as StandardMaterial3D
		if hair:
			hair.roughness = 0.83
			hair.metallic_specular = 0.13
			hair.albedo_color = hair.albedo_color.lerp(Color("555753"),0.67)
			part.set_surface_override_material(0,hair)
	var eyes := actor.find_child("grandma_eyes",true,false) as MeshInstance3D
	if not eyes:
		return
	iris = eyes.get_active_material(0).duplicate() as StandardMaterial3D
	if not iris:
		return
	# The UVs of the two irises were mirrored in Blender. Unmirror one side
	# so both pupils follow the same sightline instead of crossing.
	var arrays := eyes.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		var v := uv[i] - Vector2(0.5,0.5)
		v.x *= signf(points[i].x)
		uv[i] = v * 0.915 + Vector2(0.5,0.5)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	iris.albedo_color = Color("b5aa9f")
	iris.roughness = 0.44
	iris.metallic_specular = 0.18
	mesh.surface_set_material(0,iris)
	eyes.mesh = mesh

# Generate facial morph targets once from this actor's rest-space landmarks.
# Only the in-memory instance changes. The source GLB and shared skin stay intact.
func _morphs(part: MeshInstance3D, skin: bool) -> void:
	if not part:
		return
	var source := part.mesh
	var arrays := source.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var mesh := ArrayMesh.new()
	# Absolute targets keep the original unit normals when the GPU packs them.
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	if skin:
		# Shade the mouth cavity inside its own UV island. Ambient light on
		# this two-sided mesh otherwise makes the opening look painted red.
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var colors := PackedColorArray()
		colors.resize(points.size())
		colors.fill(Color.WHITE)
		for i in points.size():
			var p := points[i]
			if absf(p.x) < 0.05 and absf(p.y-1.364) < 0.05 and p.z > 0.11 and uv[i].y > 0.8:
				colors[i] = Color(0.087,0.074,0.08)
		arrays[Mesh.ARRAY_COLOR] = colors
	var shapes: Array[Array] = []
	for name_ in (["blink","jaw","smile"] if skin else ["blink"]):
		mesh.add_blend_shape(name_)
		var slot := []
		slot.resize(Mesh.ARRAY_MAX)
		var offsets := PackedVector3Array()
		offsets.resize(points.size())
		for i in points.size():
			var p := points[i]
			var x := absf(p.x)
			if name_ == "blink":
				var lid := smoothstep(1.4244,1.4285,p.y) * (1.0-smoothstep(1.4305,1.439,p.y)) if skin else 1.0
				var move := (1.0-smoothstep(0.006,0.016,absf(x-0.028)))*smoothstep(0.187,0.205,p.z)
				var lower := smoothstep(1.416,1.423,p.y)*(1.0-smoothstep(1.424,1.427,p.y)) if skin else 0.0
				offsets[i] = (Vector3(0,-0.0067,0.0012)*lid + Vector3(0,0.00093,0.0005)*lower)*move
			elif name_ == "jaw":
				var jaw := (1.0-smoothstep(1.363,1.365,p.y))*smoothstep(1.299,1.337,p.y)*smoothstep(0.125,0.206,p.z)*(1.0-smoothstep(0.003,0.033,x))
				offsets[i] = Vector3(0,-0.0065,-0.0011)*jaw
			else:
				var front := smoothstep(0.153,0.197,p.z)
				var corner := exp(-pow((x-0.019)/0.012,2.0)-pow((p.y-1.364)/0.014,2.0))*front
				var cheek := exp(-pow((x-0.034)/0.019,2.0)-pow((p.y-1.396)/0.023,2.0))*front
				offsets[i] = Vector3(signf(p.x)*0.0018,0.0036,-0.0014)*corner + Vector3(0,0.0021,0.0012)*cheek
		for i in points.size():
			offsets[i] += points[i]
		slot[Mesh.ARRAY_VERTEX] = offsets
		slot[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
		slot[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
		shapes.push_back(slot)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes)
	mesh.surface_set_material(0,source.surface_get_material(0))
	part.mesh = mesh

func _expression(dt: float, follow: float) -> void:
	blink_due -= dt
	if blink_due <= 0.0:
		blink_due = rnd.randf_range(2.45,5.26)
		blink_left = 0.235
	blink_left = maxf(0.0, blink_left-dt)
	var blink := smoothstep(0.0,0.14,blink_left)*(1.0-smoothstep(0.15,0.235,blink_left))
	if iris:
		glance_due -= dt
		if glance_due <= 0.0:
			glance_due = rnd.randf_range(0.75,2.4)
			glance_goal = Vector2(rnd.randf_range(-0.008,0.008),rnd.randf_range(-0.005,0.005))
		var glance_down := 0.044 * exp(-pow((turn-3.54)/0.22,2.0))
		var target := glance_goal + Vector2(0.0,glance_down+0.025*(1.0-follow)) + eye_lead*0.26
		glance = glance.lerp(target,1.0-exp(-dt*25.0))
		iris.uv1_offset = Vector3(-glance.x,-glance.y,0)
	var amount := 0.0
	if speaking:
		vowels += dt
		for v in SYLLABLES:
			var wave := smoothstep(v.x, v.y, vowels) * (1.0 - smoothstep(v.y, v.z, vowels))
			amount = maxf(amount, v.w * wave)
	mouth = move_toward(mouth,amount,dt*9.4)
	var smile := .56*smoothstep(3.25,4.1,turn)*(1.0-0.92*smoothstep(5.6,7.5,turn))
	blink = lerpf(0.063 + smile*0.067,1.0,blink)
	if face:
		face.set_blend_shape_value(0, blink)
		face.set_blend_shape_value(1, mouth)
		face.set_blend_shape_value(2, smile)
	if lashes:
		lashes.set_blend_shape_value(0,blink)

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.32
	item.mesh = mesh
	item.material_override = mat
	parent.add_child(item)
	item.position = at
	return item

func _meal() -> void:
	bowl = Node3D.new()
	add_child(bowl)
	var profile := [Vector2(0.0001,0.003),Vector2(0.046,0),Vector2(0.05,0.009),Vector2(0.09,0.035),Vector2(0.111,0.067),Vector2(0.104,0.067),Vector2(0.084,0.039),Vector2(0.042,0.017),Vector2(0.0001,0.017)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(1,profile.size()):
		for i in 48:
			for n in [0,1,2,2,1,3]:
				var angle := TAU * (i + int(n)%2) / 48.0
				var v: Vector2 = profile[j-1+(1 if n>1 else 0)]
				st.add_vertex(Vector3(v.x*cos(angle),v.y,v.x*sin(angle)))
	st.generate_normals()
	var dish := _piece(bowl,st.commit(),Vector3.ZERO,Color("e7e3d7"))
	(dish.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for h in [0.058,0.066]:
		var lip := TorusMesh.new()
		lip.outer_radius = 0.111 + (h-0.066)*0.5
		lip.inner_radius = lip.outer_radius - 0.0032
		lip.rings = 48
		lip.ring_segments = 8
		_piece(bowl,lip,Vector3.UP*h,Color("32507a"))
	var soup := CylinderMesh.new()
	soup.height = 0.005
	soup.top_radius = 0.097
	soup.bottom_radius = 0.094
	var glaze := _piece(bowl,soup,Vector3.UP*0.059,Color("773817"))
	(glaze.material_override as StandardMaterial3D).roughness=.17
	# Braised bean curd in soy sauce. Bake the small pieces together rather than
	# issuing a draw call for every cube, chilli and scallion.
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.rings = 4
	ball.radial_segments = 7
	var cube := BoxMesh.new()
	cube.subdivide_depth=3
	cube.subdivide_height=3
	cube.subdivide_width=3
	var green := CylinderMesh.new()
	green.radial_segments = 8
	green.height = 1.0
	green.top_radius = 0.5
	green.bottom_radius = 0.5
	var colors := [Color("915330"), Color("a45c2c"), Color("c38350"), Color("b16c3f")]
	for i in 39:
		var a := i*2.4+.18*sin(14.2*i)
		var r := 0.013 * sqrt(float(i))
		var loc := Vector3(r*cos(a),0.072-r*0.16+.003*cos(7.91*i),r*sin(a))
		var euler := Vector3(rnd.randf_range(-0.48,0.42),a+1.8*sin(6.87*i),rnd.randf_range(-0.45,0.4))
		if i%3 == 0:
			_batch(batch,ball,loc,euler,Vector3(0.019,0.013,0.038),Color("743721"))
		else:
			_batch(batch,cube,loc,euler,Vector3(0.025+.004*sin(i),0.016,0.022),colors[i%4])
		var garnish := Vector3(loc.x+.006*cos(i),loc.y+0.009,loc.z+.005*sin(10.*i))
		if i%3 == 0:
			_batch(batch,ball,garnish,euler,Vector3(0.009,0.008,0.021),Color("9a2113"))
		else:
			_batch(batch,green,garnish,Vector3(1.45,euler.y,0.1),Vector3(0.004,0.008,0.004),Color("587435").lightened(0.18*rnd.randf()))
	_finish_batch(batch,bowl)
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		var x := -0.091 + (i%7)*0.0165
		var z := -0.02 + floorf(i/7.0)*0.016 + rnd.randf_range(-0.004,0.004)
		var at := BOARD+Vector3(x,0.006,z)
		_batch(batch,green,at,Vector3(0,rnd.randf_range(-0.21,0.21),PI/2),Vector3(0.012,0.012,0.012),Color("789144").lightened(rnd.randf()*0.22))
	_finish_batch(batch,self)

func _batch(batch: SurfaceTool, mesh: Mesh, at: Vector3, angle: Vector3, size_: Vector3, tint: Color) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var rotation_ := Basis.from_euler(angle)
	for i in arrays[Mesh.ARRAY_INDEX]:
		var p := points[i]
		var n := normals[i]
		if mesh is BoxMesh:
			var core := p.clamp(Vector3.ONE*-.29,Vector3.ONE*.29)
			n=(p-core).normalized()
			p=core+n*(.20+.036*sin(p.dot(Vector3(7.,17.,19.))+angle.y))
		batch.set_color(tint.darkened(.24*(.5-p.y)))
		batch.set_normal(rotation_ * (n / size_).normalized())
		batch.add_vertex(at + rotation_ * (p * size_))

func _finish_batch(batch: SurfaceTool, parent: Node3D) -> void:
	batch.index()
	var item := _piece(parent,batch.commit(),Vector3.ZERO,Color.WHITE)
	var material := item.material_override as StandardMaterial3D
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true


