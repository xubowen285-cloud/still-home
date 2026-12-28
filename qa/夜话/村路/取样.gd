extends SceneTree
# Observe the stock walk test, without changing movement or navigation.
var g
var path:=[]
var last:=Vector2.INF
var geometry:={}
var start:=0
var folder:String=get_script().resource_path.get_base_dir()

func _initialize():call_deferred('run')

func run():
	var sandbox='StillHome_Map023_'+str(OS.get_process_id())+'_'+str(Time.get_ticks_usec())
	ProjectSettings.set_setting('application/config/custom_user_dir_name',sandbox)
	if not OS.get_user_data_dir().ends_with(sandbox) or DirAccess.dir_exists_absolute(OS.get_user_data_dir()):quit(2);return
	if DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())!=OK:quit(7);return
	g=load('res://main.tscn').instantiate()
	root.add_child(g)

func point(pos:Vector3):return [pos.x,pos.z]

func extract():
	var v=g.village
	var shapes:=[]
	for group in ['Village','Homestead','GateOpen','GateClosed']:
		for c in g.physics.get_node(group).get_children():
			var s=c.shape
			if s is BoxShape3D:
				shapes.append([group,'box',c.position.x,c.position.z,s.size.x,s.size.z,c.position.y+s.size.y*.5])
			elif s is CylinderShape3D:
				shapes.append([group,'round',c.position.x,c.position.z,s.radius*2,s.radius*2,c.position.y+s.height*.5])
	geometry={'entrance':point(v.ENTRANCE),'breaker':point(v.BREAKER),'notice':point(v.NOTICE),
		'lane':point(v.NORTH),'buildings':v.addresses,'geometry':shapes}
	print('MAP DATA buildings=',v.addresses.size(),' geometry=',shapes.size())

func _physics_process(_dt):
	if not g or not g.is_node_ready() or g.mode!='play' or g.chapter_id!=1:return false
	if geometry.is_empty():
		extract()
		start=Engine.get_physics_frames()
	var here=Vector2(g.body.position.x,g.body.position.z)
	if last.distance_to(here)>.015:
		last=here
		path.append([snappedf(here.x,.001),snappedf(here.y,.001),Engine.get_physics_frames()-start])
	return false

func _finalize():
	if geometry.is_empty():return
	geometry['path']=path
	var base='escape' if '--escape' in OS.get_cmdline_user_args() else 'route'
	var out=FileAccess.open(folder.path_join(base+'.json'),FileAccess.WRITE)
	if out:out.store_string(JSON.stringify(geometry));out.close()
	print('MAP SAMPLES ',base,' ',path.size())
