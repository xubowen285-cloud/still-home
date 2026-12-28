extends Node3D

var env: Environment
var lamps := []
var clock := 0.0
var phone := false
var calm := false
var flame: OmniLight3D
var fill: OmniLight3D
var warm: OmniLight3D
var portrait: OmniLight3D
var dusk := 0.0
var brightness := 1.0
var back_edge:SpotLight3D
var hanging:OmniLight3D

func light(at: Vector3, tint: String, power: float, reach: float, shadows := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(tint)
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.35
	l.shadow_enabled = shadows
	l.shadow_bias = 0.045
	l.shadow_normal_bias = 1.15
	l.shadow_blur = 1.35
	l.light_specular = 0.43
	l.light_volumetric_fog_energy=0.36
	add_child(l)
	return l

func shaft(at:Vector3,to:Vector3,tint:String,power:float,reach:float,width:float,fog:float) -> SpotLight3D:
	var s:=SpotLight3D.new()
	add_child(s)
	s.position=at
	s.look_at(to)
	s.spot_angle=width
	s.spot_angle_attenuation=1.25
	s.spot_range=reach
	s.spot_attenuation=1.0
	s.light_color=Color(tint)
	s.light_energy=power
	s.light_volumetric_fog_energy=fog
	s.light_specular=.26
	s.shadow_enabled=true
	s.shadow_normal_bias=.55
	s.shadow_blur=1.8
	return s

func _ready():
	var world := WorldEnvironment.new()
	env = Environment.new()
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color('0b182d')
	sky.sky_horizon_color = Color('53626d')
	sky.sky_curve = 0.24
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color('151421')
	sky.sun_angle_max = 0.0
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('8299a6')
	env.ambient_light_energy = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_light_color = Color('586e79')
	env.fog_light_energy = .62
	env.fog_density = 0.019
	env.fog_sky_affect = 0.23
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=.029
	env.volumetric_fog_albedo=Color('c0c7c6')
	env.volumetric_fog_length=15.5
	env.volumetric_fog_detail_spread=2.0
	env.volumetric_fog_anisotropy=.27
	env.volumetric_fog_ambient_inject=.07
	env.volumetric_fog_sky_affect=.3
	env.volumetric_fog_temporal_reprojection_amount=.78
	env.adjustment_enabled=true
	env.adjustment_saturation=.71
	env.ssao_enabled = true
	env.ssao_radius = 0.65
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.38
	env.glow_hdr_threshold = 1.1
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-26, -49, 0)
	moon.light_color = Color('97baca')
	moon.light_energy = 0.21
	moon.light_volumetric_fog_energy=.06
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 36
	moon.shadow_blur = 1.8
	add_child(moon)
	light(Vector3(-3.82,3.96,9.72),'ffbc78',1.2,6.8,true)
	shaft(Vector3(-3.75,3.97,9.72),Vector3(-.46,1.3,8.22),'f8cd97',5.6,7.0,25,5.2)
	light(Vector3(-1.25,2.81,9.25),'ffab61',.68,4.2)
	hanging=light(Vector3(0,2.4,0.72),'ffc07b',0.29,3.1,true)
	hanging.light_volumetric_fog_energy=3.0
	shaft(Vector3(.04,2.35,.72),Vector3(.23,.2,1.36),'ffd5a0',.59,3.2,39,9.0)
	light(Vector3(0.5,2.38,-1.7),'ffc28a',0.115,3.45,true)
	light(Vector3(-2.6,1.2,-2.15),'8bbdd7',0.084,1.55)
	portrait = light(Vector3(0,1.45,-3.97),'ffb477',0.028,1.22)
	for x in [-0.59,0.59]:
		lamps.append(light(Vector3(x,1.58,-4.12),'ff9a4b',0.52,1.6))
	warm = light(Vector3(-3.84,2.14,2.68),'ffc88a',.23,2.38,true)
	warm.shadow_opacity=0.82
	warm.light_specular=0.13
	flame = light(Vector3(-3.77,0.48,2.94),'ff793a',0.42,1.68)
	fill = light(Vector3(-2.49,1.63,3.17),'c3cecb',0.206,1.88)
	back_edge=shaft(Vector3(-2.22,2.08,1.84),Vector3(-3.38,1.26,2.22),'a6ccdb',.62,2.58,29,18.0)
	light(Vector3(-2.66,1.82,1.72),'98c0ce',.135,1.4)
	var bounce=shaft(Vector3(-3.32,1.87,3.47),Vector3(-3.08,1.32,2.24),'fdd3a2',.54,2.38,31,1.7)
	bounce.shadow_enabled=false
	bounce.light_specular=.08
	shaft(Vector3(-2.03,2.35,3.25),Vector3(-3.81,1.05,2.61),'abbfc0',.21,3.15,19,41.0)
	light(Vector3(-2.21,1.49,3.06),'ef9e62',.082,1.82)
	shaft(Vector3(2.25,2.11,-.18),Vector3(1.12,.62,-3.43),'87bbc8',1.13,5.2,16,6.6)
	add_child(preload('res://dust.gd').new())

func _process(delta):
	clock += delta
	var t := clock
	var flutter := 0.052*sin(t*15.5)+0.074*sin(t*8.83+sin(t*7.7))+0.027*sin(t*35.0)
	if calm:flutter=.012*sin(t*2.)
	lamps[0].light_energy = 0.087 + flutter*0.22
	lamps[1].light_energy = 0.081 - 0.19*flutter + 0.012*sin(t*6.1)
	flame.light_energy = 0.415 + .78*flutter
	dusk = move_toward(dusk,1.0 if phone else 0.0,delta*0.18)
	env.tonemap_exposure = .86*brightness
	env.ambient_light_energy = .144-.052*dusk
	env.background_energy_multiplier = .38-.19*dusk
	hanging.light_energy=.27-.16*dusk+.007*sin(t*36)
	warm.light_energy = .342 - .19*dusk+.12*flutter


