extends "res://horror_director/tests/route.gd"
## Isolated comparison of the shipped greeting and one candidate actor binding.
## No microphone, extra player, changed sound resources or motion shortcuts.
class Tracked extends "res://main.gd":
	func on_speak():
		cast.set_speaking(true)
		sound.play_at(sound.aliases.grandma,Vector3.ZERO,{"actor":"grandma_lips","group":"voice","db":0,"event":"c1.grandma"})
		hud.say("奶奶　「回来啦，饿不饿？」",sound.length("grandma")+.95)
		await later(sound.length("grandma"))
		cast.set_speaking(false)

var anchor: Marker3D
var tracked := false
var rest := Vector3.ZERO
var jaw := Vector3.ZERO
var smile := Vector3.ZERO
var binding: Transform3D
var head := -1
var rows := []
var slots_seen := []
var marker_peak := 0.0
var pre_peak := 0.0
var routed_peak := 0.0
var pre_sum := 0.0
var routed_sum := 0.0
var count_via := 0
var mouth_motion := 0.0
var source_motion := 0.0
var first_mouth: Vector3
var first_source: Vector3
var largest_step := 0.0
var last_read := Vector3.INF

func prepare():
	var face=g.cast.face
	var a=face.mesh.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var w=a[Mesh.ARRAY_WEIGHTS]
	var j=a[Mesh.ARRAY_BONES]
	var morph=face.mesh.surface_get_blend_shape_arrays(0)
	if morph.size()!=3:
		check(false,"rendering backend did not return morph targets")
		return
	var stride:int=w.size()/p.size()
	var n:=0
	var skin:Skin=face.skin
	for i in p.size():
		if absf(p[i].x)>=0.013 or absf(p[i].y-1.364)>=0.006 or p[i].z<=0.155: continue
		var idx:int=j[i*stride]
		check(w[i*stride]>.999 and skin.get_bind_name(idx)==&"head","lip skinning")
		head=g.cast.sk.find_bone(skin.get_bind_name(idx))
		binding=skin.get_bind_pose(idx)
		rest+=p[i]
		jaw+=morph[1][Mesh.ARRAY_VERTEX][i]-p[i]
		smile+=morph[2][Mesh.ARRAY_VERTEX][i]-p[i]
		n+=1
	check(n>100 and head>=0,"head landmark sample")
	rest/=maxi(n,1)
	jaw/=maxi(n,1)
	smile/=maxi(n,1)
	print("LIPS vertices=",n," rest=",rest," jaw=",jaw," smile=",smile)

func measure():
	var c=g.cast
	var mesh:Vector3=rest+jaw*c.face.get_blend_shape_value(1)+smile*c.face.get_blend_shape_value(2)
	var lips:Vector3=c.sk.global_transform*c.sk.get_bone_global_pose(head)*binding*mesh
	var error:=anchor.global_position.distance_to(lips)
	marker_peak=maxf(marker_peak,error)
	if last_read.is_finite():largest_step=maxf(largest_step,last_read.distance_to(anchor.global_position))
	last_read=anchor.global_position
	if not c.speaking: return
	var count:=0
	for s in g.sound.slots:
		if s.spec.get("event","")!="c1.grandma" or not s.player.playing: continue
		count+=1
		if slots_seen.is_empty() or not is_same(slots_seen[-1],s.spec): slots_seen.append(s.spec)
		var target:=Vector3(s.spec.x,s.spec.y,s.spec.z)
		if s.spec.actor!="": target=g.sound.actors[s.spec.actor].to_global(target)
		var mix:Dictionary=g.sound.route(g.cam.global_position,lips)
		var pre:=lips.distance_to(target)
		var routed:float=s.player.global_position.distance_to(mix.pos)
		if rows.is_empty():
			first_mouth=lips
			first_source=target
		if mix.ids.size(): count_via+=1
		source_motion=maxf(source_motion,target.distance_to(first_source))
		mouth_motion=maxf(mouth_motion,lips.distance_to(first_mouth))
		pre_peak=maxf(pre_peak,pre)
		pre_sum+=pre
		routed_peak=maxf(routed_peak,routed)
		routed_sum+=routed
		rows.append([c.turn,str(lips),str(target),str(s.player.global_position),mix.ids,pre,routed,error])
	check(count<=1,"single voice")

func run():
	tracked="--tracked" in OS.get_cmdline_user_args()
	if AudioServer.get_driver_name()!="Dummy" or DisplayServer.get_name()=="headless":
		printerr("Use GPU rendering and Dummy audio to read facial morphs.")
		quit(2)
		return
	g=Tracked.new() if tracked else load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.testing=true
	b=g.get_node("HorrorDirector")
	await wait(.45)
	anchor=b.grandma.voice_origin()
	check(anchor!=null and b.grandma.voice_origin()==anchor,"stable anchor")
	if tracked: g.sound.actors["grandma_lips"]=anchor
	prepare()
	if not errors.is_empty() or head<0 or rest.length()<1.0:
		quit(3)
		return
	g.cast.speak.connect(func(): voices+=1)
	key(KEY_ENTER)
	await wait(.7)
	key(KEY_E)
	await walk(0,9.46)
	await aim(g.GATE,0.45)
	key(KEY_E)
	await wait(1.8)
	await walk(0,6.52)
	await walk(0,3.24)
	await walk(-1.72,3.24)
	await aim(g.FACE,.48)
	await walk(-2.42,3.24)
	await aim(g.FACE,.35)
	for i in 600:
		await process_frame
		measure()
		if g.cast.turn>2.95 and g.cast.turn<4.5:
			var local:Vector3=g.body.basis.inverse()*Vector3(1,0,-.16).normalized()
			g.test_motion=Vector2(local.x,local.z)
		else: g.test_motion=Vector2.ZERO
		if g.cast.turn>5.75:break
	check(voices==1 and slots_seen.size()==1 and rows.size()>=20,"one voice slot and sufficient samples")
	check(count_via>0 and rows.size()>count_via,"both direct and door-routed")
	check(marker_peak<.010 and mouth_motion>.01,"moving skin and marker agreement")
	if tracked:check(pre_peak<.010 and source_motion>.01,"voice follows lips")
	else:check(source_motion<.0001,"shipped voice stays fixed")
	var sample_count:=maxi(1,rows.size())
	var metrics:={"tracked":tracked,"samples":rows.size(),"via_door":count_via,"greetings":voices,"slots":slots_seen.size(),"marker_mm_max":marker_peak*1000,"step_mm_max":largest_step*1000,"lips_mm":mouth_motion*1000,"source_mm":source_motion*1000,"source_mm_mean":pre_sum*1000/sample_count,"source_mm_max":pre_peak*1000,"routed_mm_mean":routed_sum*1000/sample_count,"routed_mm_max":routed_peak*1000,"errors":errors}
	print("RESULT ",JSON.stringify(metrics))
	var path:=folder+"voice_"+("tracked" if tracked else "fixed")+".json"
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify({"summary":metrics,"fields":["turn_s","lips_m","input_m","player_m","via","source_error_m","routed_error_m","marker_error_m"],"samples":rows},"\t"))
	f.close()
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)
