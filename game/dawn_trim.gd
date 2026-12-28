extends RefCounted
# Static trim baked in tools/qa/sedan_bake.gd. Animated props share a single material.
var vinyl=ShaderMaterial.new()
var rear:SubViewport
var last_refresh=-1.
var needles=[]
var distances=PackedFloat64Array()
func mesh(parent,key,pos=Vector3.ZERO):
	var n=MeshInstance3D.new();n.mesh=load('res://assets/sedan_'+key+'.res');n.material_override=vinyl
	parent.add_child(n);n.position=pos;n.name='sedan_'+key;return n
func pane(parent,pos,rot,size,shader):
	var n=MeshInstance3D.new();n.mesh=QuadMesh.new();n.mesh.size=size;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ShaderMaterial.new();m.shader=shader;n.material_override=m;parent.add_child(n);n.position=pos;n.rotation=rot;return m
func outside(d):
	vinyl.shader=preload('res://sedan.gdshader')
	vinyl.set_shader_parameter('grain',preload('res://assets/homestead_lacquered_cherry_wood_diff_2k.jpg'))
	vinyl.set_shader_parameter('fabric',preload('res://assets/homestead_rough_linen_nor_gl_2k.jpg'))
	vinyl.set_shader_parameter('scuff',preload('res://assets/homestead_scuffed_orm.jpg'))
	var skin=mesh(d.car,'sedan');skin.layers=4
	if DisplayServer.get_name()!='headless' and d.g.quality>0:
		var probe=ReflectionProbe.new();probe.cull_mask=1;probe.size=Vector3(7.6,4.,7.6);probe.max_distance=21.;probe.intensity=1.12;probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
		d.car.add_child(probe);probe.position.y=1.36
func build(d):
	mesh(d.cabin,'cabin');d.bead=mesh(d.cabin,'tassel',Vector3(0,1.35,-.637))
	d.wheel=mesh(d.cabin,'wheel',Vector3(-.363,.915,-.4));d.wheel.rotation.x=-.35
	d.bun=mesh(d.cabin,'bao')
	for i in [-1,1]:needles.append(mesh(d.cabin,'dial'+str(i),Vector3(-.367+i*.088,.951,-.556)))
	var glass=pane(d.cabin,Vector3(0,1.221,-.906),Vector3(.787,0,0),Vector2(1.72,.843),preload('res://sedan_glass.gdshader'))
	glass.set_shader_parameter('ageing',preload('res://assets/homestead_scuffed_orm.jpg'))
	# Midpoint integration gives identical displacement for every framerate and the skip key.
	distances.append(0.)
	for i in 183*30:
		var t=(i+.5)/30.;distances.append(distances[-1]+speed(t)*(8.7+1.5*sin(t*.117))/30.)
func mirror(d):
	if DisplayServer.get_name()=='headless':return
	for part in d.road.find_children('*','MeshInstance3D',true,false):part.layers=3
	rear=SubViewport.new();rear.size=Vector2i(320,116);rear.render_target_update_mode=SubViewport.UPDATE_ONCE
	d.add_child(rear)
	var cam=Camera3D.new();cam.cull_mask=2;cam.environment=d.g.cam.environment.duplicate();cam.environment.ssao_enabled=false
	cam.fov=34.;cam.far=48.;cam.position=d.cabin.position+Vector3(0,1.282,1.7);cam.rotation=Vector3(-.025,PI,0);rear.add_child(cam)
	for side in [-1.,0.,1.]:
		var loc=Vector3(side*.971,1.045,-.592) if side else Vector3(.005,1.38,-.652)
		var size=Vector2(.184,.099) if side else Vector2(.253,.068)
		var m=pane(d.cabin,loc,Vector3(0,-side*.347 if side else .165,0),size,preload('res://sedan_mirror.gdshader'))
		m.set_shader_parameter('rear',rear.get_texture());m.set_shader_parameter('offset',.227*side)
func speed(t:float)->float:
	return smoothstep(6.,11.,t)*(1.-smoothstep(134.,141.,t))+smoothstep(165.,171.,t)
func distance_at(t:float)->float:
	var f=clampf(t*30.,0.,distances.size()-1.01);return lerpf(distances[int(f)],distances[int(f)+1],f-int(f))
func update(d):
	var t:float=d.t
	d.miles=distance_at(t)
	if rear and (abs(t-last_refresh)>.083 or last_refresh<0.):
		rear.render_target_update_mode=SubViewport.UPDATE_ONCE;last_refresh=t
	var pace=speed(t)*(1.+.172*sin(t*.117))
	needles[0].rotation.z=3.46-pace*.95-.019*sin(t*5.)
	needles[1].rotation.z=3.95-pace*.87
	d.bun.visible=t>141.7 and t<155.
	if d.bun.visible:
		d.bun.position=d.dad.grip().lerp(d.child.grip(),smoothstep(143.7,144.1,t))
		d.bun.rotation=Vector3(.072*sin(t*1.2),.28*sin(t*.83),.08*sin(t*2.))
