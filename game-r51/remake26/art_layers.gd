extends RefCounted
## R26 original atmosphere study, inspired by layered practical/cool darkness
## in Chinese horror, not copied assets. Two actual native grades before choice.
## Existing real fixture and aperture lights, two physically motivated floor
## bounces with source-dependent energy, and existing phone screen fades after
## the call instead of abruptly vanishing at the new door-pressure interaction.
const TAIL_SECONDS:=2.8
var env:Environment
var kitchen:SpotLight3D
var dining:SpotLight3D
var kitchen_shade:MeshInstance3D
var south_a:SpotLight3D
var south_b:SpotLight3D
var cold_floor:SpotLight3D
var exterior_light:DirectionalLight3D
var oil:OmniLight3D
var phone:SpotLight3D
var corridor_bounce:SpotLight3D
var dining_bounce:SpotLight3D
var tail_remaining:=0.
var last_stage:=""
var grade:=""
var kitchen_ratio:=.055
var dining_ratio:=.05
var actual_report:Dictionary={}
var error_message:=""
func fail(message:String)->bool:
 error_message=message;push_error("R26 art layers: "+message);return false
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func install(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("already installed")
 for child in game.get_children():
  if child is WorldEnvironment:
   if env:return fail("ambiguous environment")
   env=child.environment
 kitchen=game.get_node_or_null("R16_Downlight_0") as SpotLight3D
 dining=game.get_node_or_null("R16_Downlight_1") as SpotLight3D
 kitchen_shade=game.get_node_or_null("R16_Diffuser_0") as MeshInstance3D
 south_a=game.get_node_or_null("R16_SouthAperture") as SpotLight3D
 south_b=game.get_node_or_null("R23_ActualSouthEastPane") as SpotLight3D
 cold_floor=game.get_node_or_null("R23_SouthWindowFloorBounce") as SpotLight3D
 exterior_light=game.find_child("R25_OutsideOvercastMoonDiffuse",true,false) as DirectionalLight3D
 oil=game.get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 phone=game.get("phone_light") as SpotLight3D
 if not env or not kitchen or not dining or not kitchen_shade or not south_a or not south_b or not cold_floor or not exterior_light or not oil or not phone:return fail("missing exact R25 native sources")
 if absf(env.background_energy_multiplier-.19)>.001 or absf(env.ambient_light_energy-.29)>.001 or absf(kitchen.light_energy-.90)>.001:return fail("not actual R25 accepted art baseline")
 if kitchen.global_position.distance_to(Vector3(.20,2.708,-2.16))>.01 or dining.global_position.distance_to(Vector3(1.92,2.708,-1.04))>.01:return fail("actual fixture positions changed")
 # Actual source ray evidence: kitchen practical -> real corridor tile ->
 # the real right bath frame. Dining practical -> porcelain tile -> south
 # lower wall. These are approximate *diffuse* one-bounce lights,
 # never shining through an opaque wall, not a camera or face fill.
 corridor_bounce=make_warm_bounce(game,"R26_RealKitchenCorridorBounce",Vector3(-1.10,.035,.75),Vector3(-1.433314,1.128009,1.318172),3.2,74.)
 dining_bounce=make_warm_bounce(game,"R26_RealDiningBedWallBounce",Vector3(1.20,.035,1.80),Vector3(.648424,.651848,3.234098),2.8,70.)
 last_stage=str(game.get("stage"))
 actual_report={"baseline":{"background":env.background_energy_multiplier,"ambient":env.ambient_light_energy,"exposure":env.tonemap_exposure,"kitchen":kitchen.light_energy,"dining":dining.light_energy,"oil":oil.light_energy,"south":[south_a.light_energy,south_b.light_energy],"phone":phone.light_energy},"actual_reflected_sources":[{"source":"R16_Downlight_0","source_position":v(kitchen.global_position),"actual_floor_patch":v(corridor_bounce.global_position),"actual_frame_target_triangle83":[-1.433314,1.128009,1.318172]},{"source":"R16_Downlight_1","source_position":v(dining.global_position),"actual_floor_patch":v(dining_bounce.global_position),"actual_lower_wall_target_triangle152":[.648424,.651848,3.234098]}],"no_added_face_or_camera_fill":true,"real_phone_screen_existing_source":true,"grade_changes":[]}
 return true
func make_warm_bounce(game:Node3D,label:String,at:Vector3,to:Vector3,range_m:float,cone:float)->SpotLight3D:
 var s:=SpotLight3D.new();s.name=label;game.add_child(s);s.global_position=at;s.look_at(to,Vector3.UP)
 s.light_color=Color(1.,.63,.36);s.light_energy=0.;s.spot_range=range_m;s.spot_angle=cone;s.spot_attenuation=1.7;s.spot_angle_attenuation=1.
 s.light_size=.42;s.light_specular=0.;s.shadow_enabled=true
 # Never create a new glare patch on either real glass or light the distant
 # exterior through the isolated receiver bits already validated R25.
 s.light_cull_mask=s.light_cull_mask&~((1<<16)|(1<<17)|(1<<18))
 return s
func set_grade(game:Node3D,which:String)->bool:
 if not env or not which in ["moon_ember","threshold_warm"]:return fail("unknown grade or not installed")
 grade=which
 var more_contrast:=which=="moon_ember"
 # R25 globally lifted the black room. R26 retains texture reserve while
 # restoring larger cool-dark zones and smaller separated practical pools.
 env.background_energy_multiplier=.145 if more_contrast else .16
 env.ambient_light_energy=.22 if more_contrast else .245
 env.tonemap_exposure=1.04 if more_contrast else 1.06
 env.adjustment_contrast=1.02 if more_contrast else 1.00
 env.adjustment_saturation=.81 if more_contrast else .86
 kitchen.light_energy=.82 if more_contrast else .90
 kitchen.light_color=Color(1.,.75,.48) if more_contrast else Color(1.,.81,.59)
 var shade:=kitchen_shade.get_active_material(0) as BaseMaterial3D
 if not shade:return fail("missing practical shade")
 shade.emission=kitchen.light_color;shade.emission_energy_multiplier=.54 if more_contrast else .61
 # The actual physical L switch still owns this lamp. Only light hue changes;
 # never resurrect its warm floor reflection when the real lamp is off.
 dining.light_color=Color(1.,.78,.53) if more_contrast else Color(1.,.84,.64)
 var din_shade:=game.get("warm_diffuser_mat") as BaseMaterial3D
 if din_shade:din_shade.emission=dining.light_color
 south_a.light_energy=.85 if more_contrast else .73
 south_b.light_energy=.64 if more_contrast else .78
 south_a.light_color=Color(.52,.68,.96);south_b.light_color=Color(.61,.74,.94)
 cold_floor.light_energy=.19 if more_contrast else .22
 exterior_light.light_energy=.28 if more_contrast else .32
 oil.light_color=Color(1.,.52,.23) if more_contrast else Color(1.,.59,.31)
 oil.light_energy=.17 if more_contrast else .16
 kitchen_ratio=.055 if more_contrast else .06;dining_ratio=.05 if more_contrast else .055
 refresh_bounces()
 actual_report["grade_changes"].append({"grade":grade,"background":env.background_energy_multiplier,"ambient":env.ambient_light_energy,"exposure":env.tonemap_exposure,"contrast":env.adjustment_contrast,"kitchen_energy":kitchen.light_energy,"actual_dining_energy":dining.light_energy,"oil_energy":oil.light_energy,"south":[south_a.light_energy,south_b.light_energy],"exterior_energy":exterior_light.light_energy,"warm_bounces":[corridor_bounce.light_energy,dining_bounce.light_energy],"physical_switch_unchanged":true})
 return true
func refresh_bounces()->void:
 if corridor_bounce:corridor_bounce.light_energy=kitchen.light_energy*kitchen_ratio
 if dining_bounce:dining_bounce.light_energy=dining.light_energy*dining_ratio
func fixture_phone_tail(seconds_after_real_hangup:float)->void:
 # Developer optical fixture uses the same runtime curve at the recorded event.
 # Original R25 real screen source/node, never a new head lamp.
 var remain:=clampf(1.-seconds_after_real_hangup/TAIL_SECONDS,0.,1.)
 phone.visible=remain>0.
 phone.light_energy=.10*remain
func tick(game:Node3D,dt:float)->void:
 refresh_bounces()
 var stage:=str(game.get("stage"))
 if last_stage=="r19_call" and stage=="r20_recheck_incense":
  tail_remaining=TAIL_SECONDS
  game.call("record","r26_real_phone_screen_fades_after_hangup",{"source":"R20_PhoneScreenBounce","tail_seconds":TAIL_SECONDS,"max_energy":.10,"no_new_light":true})
 if stage=="r19_call":
  tail_remaining=0.;phone.light_energy=.10
 elif tail_remaining>0.:
  tail_remaining=maxf(0.,tail_remaining-dt)
  fixture_phone_tail(TAIL_SECONDS-tail_remaining)
 elif stage=="r19_memorial":phone.light_energy=.10
 last_stage=stage
