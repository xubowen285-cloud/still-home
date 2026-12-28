extends Node3D
# The courtyard stays dressed across the first four chapters. Restore the
# underlying scene on entering the bedroom finale or loading a daylight save.
var changed=[]
var ground=[]
var g
var porch:SpotLight3D
var beam:SpotLight3D
var bulb:StandardMaterial3D
var entry=-1.
var adaptation:=1.
var fogbox:FogVolume
func set_prop(obj,k,v):
	changed.append([obj,k,obj.get(k)])
	obj.set(k,v)
func reset():
	for item in changed:
		if is_instance_valid(item[0]):item[0].set(item[1],item[2])
	for item in surfaces:
		item[0].set_surface_override_material(item[1],item[2])
	hide()
	set_process(false)
	queue_free()
var surfaces=[]
func finish(house:Node3D):
	for tile:MeshInstance3D in house.find_children('*','MeshInstance3D',true,false):
		if not tile.mesh:continue
		for i in tile.mesh.get_surface_count():
			var source=tile.get_active_material(i)
			if not source is StandardMaterial3D:continue
			var key=source.resource_name
			var paving=tile.name in ['D01_Ground','C08_Drain'] and key in ['Y_path','Y_cement','Y_slate']
			if key=='Y_bulb' and tile.name=='A08_PorchLamp':
				surfaces.append([tile,i,tile.get_surface_override_material(i)])
				bulb=source.duplicate();tile.set_surface_override_material(i,bulb)
			if not paving and key not in ['Y_redbrick','Y_limewall','Y_bluebrick','Y_door','Y_wood']:continue
			if not str(tile.name).begins_with('A0') and not str(tile.name).begins_with('B0') and not str(tile.name).begins_with('C0') and not paving:continue
			if not source.albedo_texture or not source.normal_texture or not source.roughness_texture:continue
			var m=ShaderMaterial.new();m.shader=preload('res://damp.gdshader')
			m.set_shader_parameter('base_map',source.albedo_texture)
			m.set_shader_parameter('bumps',source.normal_texture)
			m.set_shader_parameter('packed_map',source.roughness_texture)
			m.set_shader_parameter('planks',key in ['Y_door','Y_wood'])
			m.set_shader_parameter('paving',paving)
			m.set_shader_parameter('street',key=='Y_path')
			if paving:ground.append(m)
			surfaces.append([tile,i,tile.get_surface_override_material(i)])
			tile.set_surface_override_material(i,m)
func build(host):
	g=host
	finish(g.house)
	for script in [preload('res://yard_detail.gd'),preload('res://kitchen_detail.gd')]:
		var d=script.new();add_child(d);d.build(g.house)
	var l=g.light
	var env:Environment=l.env
	for pair in [['ambient_light_color',Color('92b4b3')],['adjustment_saturation',.81],['fog_light_color',Color('638887')],['fog_density',.021],['fog_light_energy',.81],['volumetric_fog_density',.022],['volumetric_fog_anisotropy',.34],['volumetric_fog_length',20.],['volumetric_fog_albedo',Color('c5cdca')],['glow_intensity',.7],['glow_hdr_threshold',.89],['ssao_radius',.52],['ssao_intensity',2.8],['ambient_light_energy',.1],['tonemap_exposure',1.],['background_energy_multiplier',.55]]:
		set_prop(env,pair[0],pair[1])
	set_prop(env.sky.sky_material,'sky_horizon_color',Color('668480'))
	set_prop(env.sky.sky_material,'sky_top_color',Color('0d1a23'))
	for src in l.get_children():
		if src is DirectionalLight3D:
			set_prop(src,'light_color',Color('9bc4cb'));set_prop(src,'light_energy',.39)
		elif src is SpotLight3D:
			if src.position.x>-.1 and src.position.z>.5:
				porch=src
				set_prop(src,'spot_range',5.05);set_prop(src,'spot_angle',48.)
				set_prop(src,'light_volumetric_fog_energy',6.8);set_prop(src,'light_energy',1.25)
			elif src.position.x< -3.7 and src.position.z>8.:
				set_prop(src,'light_color',Color('ffe2b7'));set_prop(src,'light_energy',3.25)
			elif src.position.x< -3.2 and src.position.z<4.:set_prop(src,'light_energy',.06)
			elif src.position.x>2.:set_prop(src,'light_energy',1.84)
		elif src is OmniLight3D and src.position.x< -1. and src.position.z>8.:
			set_prop(src,'light_color',Color('ffcc86'));set_prop(src,'light_energy',src.light_energy*.74)
	set_prop(l.hanging,'light_color',Color('ffd398'));set_prop(l.hanging,'omni_range',4.25)
	set_prop(l.hanging,'light_energy',.5)
	set_prop(l.warm,'position',Vector3(-3.86,2.21,2.84));set_prop(l.warm,'omni_range',2.86)
	set_prop(l.warm,'light_color',Color('ffcb88'));set_prop(l.warm,'shadow_opacity',.98)
	set_prop(l.warm,'light_energy',.79);set_prop(l.warm,'light_specular',.38)
	set_prop(l.fill,'light_energy',.041);set_prop(l.flame,'position',Vector3(-3.81,.39,2.58))
	set_prop(l.flame,'omni_range',1.34);set_prop(l.flame,'light_energy',.25)
	set_prop(l.flame,'shadow_enabled',true);set_prop(l.flame,'shadow_normal_bias',.34)
	set_prop(l.back_edge,'light_energy',1.23);set_prop(l.back_edge,'light_color',Color('8bb9bc'))
	set_prop(l.back_edge,'light_volumetric_fog_energy',7.35)
	set_prop(l.portrait,'light_energy',.045)
	# Light escaping the door reaches the floor in the yard. A local volume
	# catches backscatter at the window instead of fogging the entire kitchen.
	beam=l.shaft(Vector3(-3.97,2.18,2.97),Vector3(-1.12,.1,3.45),'ffd193',2.3,4.86,31,2.95)
	beam.reparent(self)
	var edge=l.shaft(Vector3(-3.78,2.04,1.39),Vector3(-3.15,1.29,2.2),'ffe0a2',.58,2.11,29,3.3)
	edge.reparent(self)
	var step=l.shaft(Vector3(2.49,3.72,2.56),Vector3(-1.65,1.16,.03),'85bbc1',2.46,6.92,35,2.65)
	step.reparent(self)
	var leak=l.shaft(Vector3(-2.89,1.8,1.86),Vector3(-.89,.41,2.39),'f6c485',1.61,3.97,25,4.89)
	leak.reparent(self)
	fogbox=FogVolume.new();fogbox.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fogbox.size=Vector3(2.96,2.12,2.04);fogbox.position=Vector3(-3.23,1.76,2.42)
	var veil=FogMaterial.new();veil.density=.045;veil.edge_fade=1.37;veil.albedo=Color('ddcfb5');fogbox.material=veil
	add_child(fogbox)
	for part in [g.cast.face,g.cast.actor.find_child('grandma_hands*',true,false)]:
		if part:
			var skin=part.get_active_material(0)
			skin.normal_scale=.59;skin.roughness=.72;skin.metallic_specular=.31
			skin.albedo_color=Color('e5ece9')
	if g.cast.iris:g.cast.iris.roughness=.29;g.cast.iris.metallic_specular=.47
func _process(dt):
	var l=g.light
	if g.opening and entry<0.:entry=0.
	if entry>=0.:entry+=dt
	var w=l.clock
	var t=l.dusk if g.chapter_id==1 else .83
	var p=g.cam.global_position
	var inside=maxf(1.-smoothstep(-.65,.81,p.z),1.-smoothstep(-2.85,-1.8,p.x) if p.z<5.5 else 0.)
	adaptation=lerpf(adaptation,1.+.118*inside,1.-exp(-dt*1.42))
	var sag=1.-(.12 if g.calm else .69)*smoothstep(1.33,1.59,entry)*(1.-smoothstep(1.74,2.35,entry))-.41*t
	var flicker=sin(w*1.81)*.027+sin(4.3*w+cos(3.92*w))*.017
	if g.calm:flicker=0.
	l.env.tonemap_exposure=.87*l.brightness*adaptation
	l.env.ambient_light_energy=.108-.04*t
	l.env.background_energy_multiplier=.37-.17*t
	if not g.trace.get('yard_power',true):sag=0.
	l.hanging.light_energy=(.54+flicker)*sag
	if bulb:bulb.emission_energy_multiplier=11.*sag
	porch.light_energy=1.27*sag
	for m in ground:m.set_shader_parameter('lamp',sag)
	var dip=1.-.58*t
	l.warm.light_energy=(.64+flicker)*dip
	beam.light_energy=1.69*dip
	l.flame.light_energy*=.57

