extends SceneTree
const COUNTER:=Vector3(7.5,.015,36.69)
const ROAD:=Vector3(0,.015,39.9)
const THRESHOLD:=Vector3(7.5,.015,39.9)
const AWAY:=Vector3(0,.015,31.)
var g
var s
var dt:=1./60.
var failures:={}
var frames:=0
var movie:=[]
var max_angle:=0.
var sign_motion:=0.
var checks:=0
var looking:=true
var label:=''
var through_door:=0

var seen:=[]
var shape_count:=0
var script_dir:String=get_script().resource_path.get_base_dir()
func _initialize(): call_deferred('run')
func verify(ok:bool,why:String):
	checks+=1
	if ok or failures.has(why): return
	failures[why]=true
	print('FAIL ',label,' ',why,' phase=',s.phase,' t=',s.age,' pos=',g.body.position)
func load_game() -> bool:
	# Insert the pre-batching call into an in-memory copy of shop_props.build.
	# The original village + shop props, assets, physics, audio and UI still run.
	var props:=GDScript.new()
	props.source_code=FileAccess.get_file_as_string('res://shop_props.gd').replace('\r','').replace('\n\t_flush()\n','\n\tv.get_meta("shop024").setup(v,self)\n\t_flush()\n')
	if props.reload()!=OK: return false
	var village:=GDScript.new()
	village.source_code=FileAccess.get_file_as_string('res://village.gd').replace("preload('res://shop_props.gd').new()",'get_meta("props024").new()')
	if village.reload()!=OK: return false
	g=load('res://main.gd').new()
	s=load(script_dir+'/shop_shock.gd').new()
	g.village.repair.free() # Original script creates this unattached, before _ready.
	g.village.set_script(village)
	g.village.set_meta('shop024',s)
	g.village.set_meta('props024',props)
	root.add_child(g)
	g.testing=true
	g.book.readonly=true
	g.sound._boot()
	g.active=true
	g.set_mode('play')
	g.calm=false
	g.hud.phone=false
	g.hud.sub_left=0.
	shape_count=g.physics._village.get_child_count()
	s.tick(dt)
	print('BOUND phase=',s.phase,' bound=',s._bound,' groups=',s._pieces.size(),' loads=',s._loads.size(),' batches=',s._nodes.keys(),' shapes=',shape_count)
	return s._bound
func reset_case(name_:String):
	label=name_
	for id in s._poses.keys(): s._move(id,Transform3D.IDENTITY)
	# Fresh event record. Reuse the validated, immutable batch references.
	var old=s
	s=old.get_script().new()
	for key in ['g','_v','_props','_bulb','_label','_ink','_batches','_nodes','_pieces','_loads','_bound']:
		s.set(key,old.get(key))
	s.phase='outside'
	g.chapter_id=1
	g.calling=false
	g.secret=null
	g.calm=false
	g.visited.clear()
	g.sound.stop_all()
	g.hud.sub_left=0.
	g.mode='play'
	g.hud.phone=false
	g.body.position=ROAD
	g.place(ROAD,s.SIGN)
	movie.clear()
	seen.clear()
	max_angle=0.
	through_door=0
	sign_motion=0.
	looking=true
	step()
func step(competing:=false):
	var p:Vector3=g.body.position
	var target:Vector3=Vector3(7.5,1.48,38.57)
	if looking: g.cam.look_at(target)
	else: g.cam.look_at(g.cam.global_position+(g.cam.global_position-target))
	var view:Transform3D=g.cam.global_transform
	var state:Dictionary=g.trace.duplicate(true)
	var sub:String=g.hud.sub
	var ticket:int=g.sound.ticket
	var power:float=s._bulb.light_energy
	s.tick(dt,competing)
	frames+=1
	if not seen.has(s.phase): seen.append(s.phase)
	if ticket!=g.sound.ticket:
		for slot in g.sound.slots:
			if slot.get('order',0)>ticket:
				movie.append(slot.spec.id)
				verify(slot.spec.group=='fx' and not slot.spec.local and slot.spec.z>33.,'spatial audio')
				if g.calm: verify(slot.spec.db<=-8.,'calm audio')
	verify(view==g.cam.global_transform and g.body.position==p and state==g.trace and sub==g.hud.sub,'no camera/player/story/subtitle write')
	verify(power==s._bulb.light_energy,'bulb stays on')
	verify(shape_count==g.physics._village.get_child_count(),'unchanged collision count')
	verify(g.physics.stalk_clear(Vector3(7.5,1.,39.9),Vector3(7.5,1.,36.69)),'open route')
	if s.busy:
		verify(s.angle>=0. and s.angle<=PI*.5,'door travel')
		if s.angle>0.:
			verify(s._distance(p)>.43,'player swing clearance')
			if g.secret: verify(s._distance(g.secret.feet)>.43,'AI swing clearance')
		if s._poses.has('sign'):
			verify(s._label.transform.is_equal_approx(s._poses.sign*s._ink),'sign follows solid')
			sign_motion=maxf(sign_motion,s._label.position.distance_to(s._ink.origin))
		if s._poses.has('door'):
			verify((s._poses.door*s.HINGE).distance_to(s.HINGE)<.0001,'hinge')
		if s._poses.has('bay0'):
			for n in s._loads.size():
				var pos:Vector3=s._poses[str(n)]*s._loads[n][0]
				verify(pos.y>.054 and pos.y<2.36 and pos.z<34.85 and pos.x>6.82 and pos.x<9.63,'cargo behind counter')
				if s._loads[n][0].y>2.22: verify(s._poses[str(n)]==s._poses[str(n-1)],'stack tumbles together')

				if n==2 and pos.y>1.20 and pos.y<1.9 and g.physics.stalk_clear(g.cam.global_position,pos) and g.faces(pos,.90):
					through_door+=1
			if s.age-s._delay>1.97 and s.age-s._delay<2.08:
				verify(s._poses.bay0!=s._poses.bay1,'staggered shelves')
	max_angle=maxf(max_angle,s.angle)
func walk(to:Vector3,speed:=3.8):
	while g.body.position.distance_to(to)>.0001:
		g.body.position=g.body.position.move_toward(to,dt*speed)
		step()
func wait_for(seconds:float,competing:=false):
	for i in ceili(seconds/dt):step(competing)
func visit():
	walk(THRESHOLD)
	walk(COUNTER)
	verify(s.phase=='inside','real entrance')
	wait_for(.3)
	walk(THRESHOLD)
	walk(ROAD)
	verify(s.phase=='departed' and movie.is_empty(),'first exit')
	wait_for(1.)
	walk(AWAY)
	verify(s.phase=='armed','cleared frontage')
func summary():
	print('CASE ',label,' phases=',seen,' strikes=',s.strikes,' yaw=',snappedf(max_angle,.001),' sign_m=',snappedf(sign_motion,.001),' clips=',movie)
func run():
	if '--24' in OS.get_cmdline_user_args():dt=1./24.
	if not load_game():
		print('FAIL scene binding')
		quit(1)
		return
	reset_case('never entered')
	walk(AWAY)
	walk(ROAD)
	walk(THRESHOLD)
	walk(Vector3(7.5,.015,38.5))
	walk(THRESHOLD)
	walk(ROAD)
	walk(AWAY)
	walk(ROAD)
	wait_for(6.)
	verify(not s.busy and s.phase=='outside' and movie.is_empty(),'threshold turn and no visit')
	summary()
	reset_case('steady gaze + sign')
	g.place(Vector3(2.3,.015,39.25),s.SIGN)
	g.village.hint()
	g.village.use()
	verify(g.visited.get('lane_shop',false),'actual sign input')
	g.hud.sub_left=0.
	visit()
	walk(ROAD)
	walk(THRESHOLD,4.5)
	wait_for(5.)
	verify(s.phase=='spent' and s.strikes==1 and max_angle>1.45 and sign_motion>.025,'full slam and sign')
	verify(s._read and movie==['wood_tick','gate_meet','cupboard','wood_tick','brass_ring','mug','basin'],'ordered sounds')
	print('VISIBILITY unobstructed_drop_frames=',through_door)
	verify(through_door>3,'fall visible through open door')
	verify(s._poses.door==Transform3D.IDENTITY and s._label.transform==s._ink,'door and sign rest')
	for n in s._loads.size():
		var rest:Vector3=s._poses[str(n)]*s._loads[n][0]
		verify(rest.y<.135 and rest.z>34.21,'persistent landed stock')
	var final:Dictionary=s._poses.duplicate()
	walk(THRESHOLD)
	walk(COUNTER)
	g.place(COUNTER,g.village.repair.TICKET)
	verify(g.village.repair.hint()!='','repair ticket accessible')
	walk(THRESHOLD)
	walk(ROAD)
	walk(AWAY)
	walk(ROAD)
	wait_for(5.)
	verify(s.strikes==1 and movie.size()==7 and final==s._poses,'no replay')
	summary()
	reset_case('away + calm')
	visit()
	looking=false
	g.calm=true
	walk(ROAD)
	wait_for(5.)
	verify(s.strikes==1 and sign_motion<.03 and movie.size()==7,'look away and calm')
	summary()
	reset_case('defer + pause + sprint into doorway')
	visit()
	g.calling=true
	walk(ROAD)
	walk(THRESHOLD)
	verify(not s.busy and movie.is_empty(),'phone defer')
	g.calling=false
	wait_for(.3,true)
	verify(not s.busy,'other shock defer')
	wait_for(.85)
	g.mode='pause'
	var age:float=s.age
	wait_for(.82)
	verify(age==s.age,'pause freezes')
	g.mode='play'
	walk(COUNTER,4.5)
	wait_for(5.)
	verify(s.strikes==0 and not movie.has('gate_meet') and s.angle==0. and s.phase=='spent','door yields')
	summary()
	reset_case('AI on threshold')
	visit()
	g.secret=load('res://secret_call.gd').new()
	g.secret.feet=Vector3(7.5,0.,38.4)
	walk(ROAD)
	wait_for(2.)
	verify(not s.busy and movie.is_empty(),'AI holds threshold')
	g.secret.feet=Vector3(6.46,0.,35.74)
	wait_for(1.)
	g.secret.feet=Vector3(7.4,0.,38.6)
	wait_for(4.)
	verify(s.strikes==0 and s.phase=='spent','AI reentry suppresses slam')
	summary()
	reset_case('missed + lamp off')
	visit()
	s._bulb.hide()
	walk(ROAD)
	walk(Vector3(0,.015,45.))
	s._bulb.show()
	walk(ROAD)
	wait_for(5.)
	verify(s.phase=='spent' and movie.is_empty(),'missed opportunity not queued')
	summary()
	reset_case('chapter change')
	visit()
	walk(ROAD)
	wait_for(.25)
	g.chapter_id=2
	step()
	verify(not s.busy and s.phase=='spent' and s.angle==0. and s._label.transform==s._ink,'cleanup')
	summary()
	print('RESULT fps=',roundi(1./dt),' frames=',frames,' checks=',checks,' failed=',failures.size())
	g.queue_free()
	await process_frame
	quit(1 if not failures.is_empty() else 0)




