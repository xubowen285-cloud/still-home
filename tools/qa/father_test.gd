extends SceneTree
const Driver=preload('res://dawn_driver.gd')
var errors:=0
func check(value:bool,reason:String):
	if not value:
		errors+=1
		if errors<=10:push_error(reason)

func _initialize():
	call_deferred('run')

func joint(a,k:String)->Vector3:
	return a.actor.transform*a.sk.get_bone_global_pose(a.joints[k]).origin

func run():
	var dad=Driver.new()
	var child=Driver.new()
	child.passenger=true
	root.add_child(dad)
	root.add_child(child)
	check(dad.actor.scene_file_path=='res://assets/father.glb','father scene')
	check(child.actor.scene_file_path=='res://assets/hero.glb','passenger scene')
	check(dad.sk.get_bone_count()==49 and child.sk.get_bone_count()==49,'bone count')
	check(dad.actor.find_child('father_reading_frames',true,false)!=null,'frames')
	check(dad.actor.find_child('father_chore_coat',true,false)!=null,'coat')
	check(dad._blink>=0 and dad._talk>=0 and dad._lashes>=0,'face targets')
	for m in dad.actor.find_children('*','MeshInstance3D',true,false):
		if m.name in ['father_face_neck','father_salt_pepper','father_crop','father_chore_coat']:
			var has_color=m.get_active_material(0).vertex_color_use_as_albedo
			print(m.name,' COLOR_0=',has_color)
			check(has_color,'vertex tint missing')
	for changed in [false,true]:
		var peak_step:=0.
		var closest:=10.
		var nearest_roll:=1.
		var last:=Vector3.ZERO
		var handover:=0.
		var peak_jaw:=0.
		var blink:=0.
		var snapshots:={}
		for frame in range(3661):
			var t:=frame/20.
			dad.pose(t,changed)
			child.pose(t,changed)
			var bun:Vector3=dad.grip().lerp(child.grip(),smoothstep(143.7,144.1,t))
			check(bun.is_finite() and dad.glasses.position.is_finite(),'contact or bridge nonfinite')
			if t>=171. and t<173.4:peak_jaw=maxf(peak_jaw,dad.face.get_blend_shape_value(dad._talk))
			blink=maxf(blink,dad.face.get_blend_shape_value(dad._blink))
			if t>141.7 and t<=150.4:
				peak_step=maxf(peak_step,bun.distance_to(last))
				closest=minf(closest,bun.distance_to(Vector3(0,.69,-.29)))
			if t>=143.7 and t<=144.1:handover=maxf(handover,dad.grip().distance_to(child.grip()))
			if t>=145.1 and t<=146.7:
				check(dad.cuff.visible==changed and child.cuff.visible!=changed,'cuff route')
				var cuff:Vector3=dad.cuff.position if changed else child.cuff.position
				for i in range(2,6):
					nearest_roll=minf(nearest_roll,cuff.distance_to(joint(child,'finger%d-3.R'%i)))
			last=bun
			if frame in [0,2834,2874,2890,2908,2924,2956,3432]:
				print(t,' bun=',bun,' dad=',dad.wrist,' child=',child.wrist,' rolling=',joint(child,'finger3-3.R'),' cuff=',dad.cuff.position if changed else child.cuff.position)
				snapshots[frame]=[bun,dad.glasses.position,dad.face.get_blend_shape_value(dad._talk)]
			if frame%5==0:
				for a in [dad,child]:
					for i in a.sk.get_bone_count():check(a.sk.get_bone_global_pose(i).is_finite(),'nonfinite bone')
		for frame in snapshots:
			var t:float=frame/20.
			dad.pose(t,changed)
			child.pose(t,changed)
			var bun:Vector3=dad.grip().lerp(child.grip(),smoothstep(143.7,144.1,t))
			check(bun.is_equal_approx(snapshots[frame][0]),'hand pose after seek')
			check(dad.glasses.position.is_equal_approx(snapshots[frame][1]),'head pose after seek')
			check(is_equal_approx(dad.face.get_blend_shape_value(dad._talk),snapshots[frame][2]),'lip after seek')
		print('changed=',changed,' count=3661 handover=',handover,' peak_step=',peak_step,' clearance_to_shifter_top=',closest,' nearest_roll=',nearest_roll,' jaw=',peak_jaw,' blink=',blink)
		check(peak_step<.042 and handover<.085 and closest>.1,'handover')
		check(nearest_roll<.08,'cuff contact')
		check(peak_jaw>.85 and blink>.92,'missing performance')
	print('errors=',errors)
	quit(1 if errors else 0)
