extends RefCounted
## R25 coherent night art candidate, NOT a final tuning: darkness retains
## texture via physically sourced diffuse sky and a very low real house practical.
## No camera-attached fill, no fake bright footprints, no identity light.
const EAST_RECEIVER=preload("res://remake25/window_east_panes_probe.gd")
var east_receiver=EAST_RECEIVER.new()
var actual_report:Dictionary={}
var error_message:=""
func fail(message:String)->bool:
 error_message=message;push_error("R25 art lighting: "+message);return false
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("already applied")
 var world:WorldEnvironment
 for n in game.get_children():
  if n is WorldEnvironment:
   if world:return fail("ambiguous native world environment")
   world=n as WorldEnvironment
 var kitchen:=game.get_node_or_null("R16_Downlight_0") as SpotLight3D
 var shade:=game.get_node_or_null("R16_Diffuser_0") as MeshInstance3D
 var dining:=game.get_node_or_null("R16_Downlight_1") as SpotLight3D
 var floor_bounce:=game.get_node_or_null("R23_SouthWindowFloorBounce") as SpotLight3D
 var form:=game.get("shadow_form") as Node3D
 var east0:=game.get_node_or_null("R16_EastPane_0") as SpotLight3D
 var east1:=game.get_node_or_null("R16_EastPane_1") as SpotLight3D
 if not world or not world.environment or not kitchen or not shade or not dining or not floor_bounce or not form or not east0 or not east1:return fail("missing known native light/room fixture")
 var env:=world.environment
 var panorama:=env.sky.sky_material as PanoramaSkyMaterial if env.sky else null
 if not panorama or not panorama.panorama:return fail("no actual sky radiance source")
 if env.ambient_light_source!=Environment.AMBIENT_SOURCE_SKY:return fail("actual ambient source differs")
 if absf(env.background_energy_multiplier-.11)>.001 or absf(env.ambient_light_energy-.13)>.001 or absf(kitchen.light_energy)>.001:return fail("not actual R24 night baseline")
 if kitchen.global_position.distance_to(Vector3(.20,2.708,-2.16))>.01:return fail("kitchen lamp not actual fixture location")
 var oldshade:=shade.get_active_material(0) as BaseMaterial3D
 if not oldshade or oldshade.emission_enabled:return fail("actual inactive kitchen fixture differs")
 var figures:=form.find_children("*","MeshInstance3D",true,false)
 if figures.size()!=1:return fail("actual silhouette material count differs")
 var figure:=figures[0] as MeshInstance3D
 var oldcloth:=figure.get_active_material(0) as BaseMaterial3D
 if not oldcloth or oldcloth.resource_name!="R23_LocalDarkCloth":return fail("actual R23 silhouette material differs")
 actual_report["baseline"]={"sky_background":env.background_energy_multiplier,"sky_diffuse":env.ambient_light_energy,"tone_exposure":env.tonemap_exposure,"saturation":env.adjustment_saturation,"contrast":env.adjustment_contrast,"kitchen_practical":kitchen.light_energy,"dining_practical":dining.light_energy,"bed_local_bounce_range":floor_bounce.spot_range,"lights_out":bool(game.get("lights_out")),"actual_hdr_resource":panorama.panorama.resource_path}
 # R19 had already-real sky .27 and diffuse .17; R22 dropped .11/.13, leaving
 # most room values effectively zero. Night sky remains below original R19
 # background, with physically motivated indirect reserve restored. Fixed
 # small exposure compensation approximates dark-adapted vision, not a LUT
 # lifting all black pixels to gray. Native three-zone images are the gate.
 env.background_energy_multiplier=.19
 env.ambient_light_energy=.29
 env.tonemap_exposure=1.10
 env.adjustment_contrast=.99
 env.adjustment_saturation=.86
 env.adjustment_brightness=1.
 # Actual existing kitchen fixture had been completely disabled in R19 for
 # mood. Preserve its independent practical as a dim, occupied-house pilot
 # (0.24 vs its original 1.5), physically at its real housing with shadows.
 # L still controls only the actual dining/bedroom lamp, not this pilot.
 kitchen.light_energy=.24
 kitchen.light_color=Color(1.,.82,.62)
 # Actual east glazing interior x4.08. Source triangle audit: positive-z
 # pane sees both real kitchen footprint sites; negative pane is obstructed
 # by the existing dining table, so aim at a verified nearer floor patch.
 # Broad, cold physical aperture light, not camera-attached fill.
 east0.global_position=Vector3(4.08,1.708,-.777)
 east0.look_at(Vector3(.60,.035,-.40),Vector3.UP)
 east0.light_color=Color(.65,.77,.95);east0.light_energy=.44
 east0.spot_range=6.9;east0.spot_angle=72.;east0.light_specular=.08
 east1.global_position=Vector3(4.08,1.708,.269)
 east1.look_at(Vector3(-.52,.008,-1.745),Vector3.UP)
 east1.light_color=Color(.65,.77,.95);east1.light_energy=.70
 east1.spot_range=7.4;east1.spot_angle=69.;east1.light_specular=.08
 for aperture in [east0,east1]:
  aperture.spot_attenuation=1.7;aperture.light_size=.40;aperture.shadow_enabled=true
 if not east_receiver.apply(game):return fail("could not preserve actual east glazing optical interactions")
 var newshade:=oldshade.duplicate() as BaseMaterial3D
 newshade.emission_enabled=true;newshade.emission=Color(1.,.78,.59)
 newshade.emission_energy_multiplier=.22;shade.material_override=newshade
 # Preserve unidentifiable dark cloth, only remove isolated shiny specular
 # reflections that can look like white facial points. Existing dark base
 # and actual physical geometry remain unchanged under every player angle.
 var cloth:=oldcloth.duplicate() as BaseMaterial3D
 cloth.metallic_specular=0.;cloth.roughness=.98;cloth.emission_enabled=false
 figure.set_surface_override_material(0,cloth)
 actual_report["candidate"]={"sky_background":env.background_energy_multiplier,"sky_diffuse":env.ambient_light_energy,"tone_exposure":env.tonemap_exposure,"saturation":env.adjustment_saturation,"contrast":env.adjustment_contrast,"kitchen_practical":kitchen.light_energy,"actual_kitchen_practical_position":[kitchen.global_position.x,kitchen.global_position.y,kitchen.global_position.z],"actual_kitchen_shade_emission":newshade.emission_energy_multiplier,"dining_practical_unchanged":dining.light_energy,"lights_out_unchanged":bool(game.get("lights_out")),"bed_local_bounce_range_unchanged":floor_bounce.spot_range,"cloth_albedo_unchanged":str(cloth.albedo_color)==str(oldcloth.albedo_color),"cloth_specular":cloth.metallic_specular,"no_camera_light":true,"no_material_or_footprint_color_change":true,"east_window_direct_sources":[{"position":[4.08,1.708,-.777],"aim":[.60,.035,-.40],"energy":east0.light_energy},{"position":[4.08,1.708,.269],"aim":[-.52,.008,-1.745],"energy":east1.light_energy}],"east_glass_exact_receive":east_receiver.actual_report}
 return true
