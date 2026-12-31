extends RefCounted
## Physical-renderer approximation: blend the actual sky's dome color into
## its existing directional ambient, while retaining sky IBL/background,
## original direct aperture/wick shadows and every camera/grade property.
## Not local radiosity: actual closed-door/dark region visual gate is required.
const ACTUAL_SKY_PATH:="res://remake6/environment/real-overcast.hdr"
const ACTUAL_SKY_SHA:="312b1b04b7f10057a4f1418abc59d1166c8933cc93fc72051502edaf8d6b2fcd"
const HDR_HORIZON_MEAN_LINEAR:=Vector3(.84128359,.88000020,.97359330)
const SKY_MIX:=.72
var game:Node3D
var world:WorldEnvironment
var env:Environment
var sky:Sky
var sky_mat:ShaderMaterial
var original_color:Color
var original_mix:=1.
var candidate_color:Color
var original_energy:=0.
var original_bg:=0.
var original_exposure:=0.
var original_signature:Dictionary={}
var installed:=false
var active:=false
var report:Dictionary={}
func fail(s:String)->bool:report["refusal"]=s;return false
func state()->Dictionary:
 if not env:return {}
 return {"ambient_mode":env.ambient_light_source,"energy":env.ambient_light_energy,"background":env.background_energy_multiplier,"exposure":env.tonemap_exposure,"tonemap":env.tonemap_mode,"white":env.tonemap_white,"ambient_sky_color":env.ambient_light_color,"ambient_sky_mix":env.ambient_light_sky_contribution,"sky":env.sky,"reflected_source":env.reflected_light_source,"saturation":env.adjustment_saturation,"brightness":env.adjustment_brightness,"contrast":env.adjustment_contrast,"sky_rotation":env.sky_rotation,"ssao":env.ssao_enabled,"ssao_intensity":env.ssao_intensity,"ssao_light_affect":env.ssao_light_affect,"ssao_radius":env.ssao_radius,"sdfgi":env.sdfgi_enabled,"ssil":env.ssil_enabled,"fog":env.fog_enabled}
func protected_state()->Dictionary:
 var a:=state()
 a.erase("ambient_sky_color");a.erase("ambient_sky_mix")
 return a
func actual_environment_owner()->bool:
 if not is_instance_valid(world) or world.environment!=env or env.sky!=sky or sky.sky_material!=sky_mat:return false
 var cam:=game.get("cam") as Camera3D
 return cam and not cam.environment and game.get_world_3d().environment==env
func color_approx(a:Color,b:Color)->bool:
 return absf(a.r-b.r)<=1e-6 and absf(a.g-b.g)<=1e-6 and absf(a.b-b.b)<=1e-6 and absf(a.a-b.a)<=1e-6
func owns_pair(on:bool)->bool:
 return color_approx(env.ambient_light_color,candidate_color if on else original_color) and absf(env.ambient_light_sky_contribution-(SKY_MIX if on else original_mix))<=1e-6
func install(host:Node3D)->bool:
 if installed or not host or bool(host.get("dawn_installed")):return fail("actual original night owner missing")
 game=host;var worlds:Array[WorldEnvironment]=[]
 for n in game.get_children():
  if n is WorldEnvironment:worlds.append(n)
 if worlds.size()!=1:return fail("actual unique original WorldEnvironment required")
 world=worlds[0];env=world.environment
 if not env or not env.sky:return fail("actual original sky absent")
 sky=env.sky;sky_mat=sky.sky_material as ShaderMaterial
 if not sky_mat:return fail("actual original isolated visible/radiance shader absent")
 var tex:=sky_mat.get_shader_parameter("actual_hdr") as Texture2D
 if not tex or tex.resource_path!=ACTUAL_SKY_PATH or tex.get_width()!=2048 or tex.get_height()!=1024:return fail("actual source HDR identity differs")
 # Source path can be imported PCK on final packaged build, where raw source
 # bytes may not be exposed. The exact native resource path/dimensions
 # remain mandatory; raw SHA is compared on loose source when accessible.
 if FileAccess.file_exists(ACTUAL_SKY_PATH) and FileAccess.get_sha256(ACTUAL_SKY_PATH)!=ACTUAL_SKY_SHA:return fail("actual original HDR raw signature mismatch")
 var daylight=host.get("day_art")
 if not daylight:return fail("actual original day owner object absent")
 var daytime_deferred:bool=daylight.get("env")==null
 if daytime_deferred:
  if bool(host.get("dawn_installed")) or bool(host.get("day_enabled")):return fail("actual daytime environment unavailable while day active")
 elif daylight.get("env")!=env or absf(float(daylight.get("night_ambient"))-.245)>.00001:return fail("actual original daytime owner handshake differs")
 var code:String=sky_mat.shader.code
 if not code.contains("AT_CUBEMAP_PASS") or not code.contains("visible_background_factor") or not code.contains("actual_hdr"):return fail("actual original sky cubemap separation differs")
 if not actual_environment_owner() or env.ambient_light_source!=Environment.AMBIENT_SOURCE_SKY or absf(env.ambient_light_sky_contribution-1.)>.00001 or not color_approx(env.ambient_light_color,Color.BLACK) or absf(env.ambient_light_energy-.245)>.00001 or absf(env.background_energy_multiplier-.16)>.00001 or env.reflected_light_source!=Environment.REFLECTION_SOURCE_SKY or env.tonemap_mode!=Environment.TONE_MAPPER_ACES or absf(env.tonemap_exposure-1.06)>.0001 or not env.ssao_enabled:return fail("actual formal night profile differs")
 original_color=env.ambient_light_color;original_mix=env.ambient_light_sky_contribution;original_energy=env.ambient_light_energy;original_bg=env.background_energy_multiplier;original_exposure=env.tonemap_exposure;original_signature=protected_state()
 # From native original Radiance RGBE panorama, solid-angle weighted linear
 # near-horizon mean. Normalize chromaticity only; the original low-energy
 # scalar .245 and bounded diffuse blend retain the night constraint.
 var rgb:Vector3=HDR_HORIZON_MEAN_LINEAR/HDR_HORIZON_MEAN_LINEAR.z
 candidate_color=Color(rgb.x,rgb.y,rgb.z,1.).linear_to_srgb()
 report={"actual_day_environment_deferred":daytime_deferred,"actual_original_HDR":tex.resource_path,"actual_HDR_expected_SHA256":ACTUAL_SKY_SHA,"actual_HDR_dimensions":[tex.get_width(),tex.get_height()],"actual_HDR_horizon_linear":HDR_HORIZON_MEAN_LINEAR,"actual_HDR_normalized_linear":rgb,"actual_candidate_color_srgb":candidate_color,"actual_original_energy":original_energy,"actual_original_mix":original_mix,"actual_candidate_mix":SKY_MIX,"actual_constant_component_linear":rgb*original_energy*(1.-SKY_MIX),"actual_original_sky_shader_cubemap_energy":sky_mat.get_shader_parameter("original_energy"),"actual_original_visible_sky_factor":sky_mat.get_shader_parameter("visible_background_factor"),"actual_original_bg":original_bg,"actual_original_exposure":original_exposure,"actual_no_added_light_or_asset":true,"actual_scope":"Renderer sky+chromatic diffuse interpolation, not precise indoor radiosity; original real aperture lights & wick still produce actual directional/local shadows. Closed-door negative and visual pressure require actual GPU."}
 installed=true
 return set_candidate_visible(true)
func set_candidate_visible(on:bool)->bool:
 if not installed or not actual_environment_owner():return fail("actual sky owner no longer present")
 if on==active:return owns_pair(active)
 if not owns_pair(active) or protected_state()!=original_signature:return fail("original env fields/owner have changed")
 env.ambient_light_color=candidate_color if on else original_color;env.ambient_light_sky_contribution=SKY_MIX if on else original_mix
 if not owns_pair(on) or protected_state()!=original_signature:
  env.ambient_light_color=original_color;env.ambient_light_sky_contribution=original_mix
  active=false;return fail("actual renderer environment readback failed")
 active=on
 report["active"]=active;report["actual_protected_environment_fields_unchanged"]=true
 report["actual_current_mix"]=env.ambient_light_sky_contribution;report["actual_current_color"]=env.ambient_light_color
 return true
func tick(host:Node3D)->void:
 if host!=game or not installed or not active:return
 # Never take ownership from later real dawn or another environment.
 if bool(host.get("dawn_installed")):rollback()
func rollback()->bool:
 if not installed or not actual_environment_owner():return false
 if not active:return owns_pair(false)
 # Restore only the two properties this module owns. Later genuine dawn
 # may already have moved unrelated ambient energy/background/exposure values.
 # Do not restore any of those values and do not reclaim another owner.
 if not owns_pair(true):return fail("later owner changed ambient fields; no overwrite")
 env.ambient_light_color=original_color;env.ambient_light_sky_contribution=original_mix;active=false
 var ok:=owns_pair(false)
 report["actual_restored_original_pair"]=ok
 return ok
func proof()->Dictionary:return report.duplicate(true)
