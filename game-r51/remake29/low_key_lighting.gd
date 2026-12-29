extends RefCounted
## R29 user art rule: except natural moon, dominant motivated lights below
## actual player's eye. Ceiling fixtures become weak navigation sources;
## original physical L switch retained. This is an auditable configuration,
## not an arbitrary global darkening or proof of visual success.
const ACTUAL_EYE_HEIGHT:=1.60
const KITCHEN_EXPECTED:=Vector3(.20,2.708,-2.16)
const DINING_EXPECTED:=Vector3(1.92,2.708,-1.04)
var game:Node3D
var kitchen:SpotLight3D
var dining:SpotLight3D
var old_report:Dictionary={}
var actual_report:Dictionary={}
func list_sources(host:Node3D)->Array:
 var out=[]
 for n in host.find_children("*","Light3D",true,false):
  var l:Light3D=n as Light3D
  if not l:continue
  var p:Vector3=l.global_position
  var role:="low practical / reflected"
  if l is DirectionalLight3D or str(l.name).begins_with("R16_EastPane") or str(l.name) in ["R16_SouthAperture","R23_ActualSouthEastPane","R25_OutsideOvercastMoonDiffuse"]:role="natural aperture / exterior moon"
  elif str(l.name) in ["R16_Downlight_0","R16_Downlight_1"]:role="high weak navigation only"
  elif p.y>ACTUAL_EYE_HEIGHT:role="other high source, needs review"
  out.append({"actual_name":str(l.name),"type":l.get_class(),"world_pos":[p.x,p.y,p.z],"actual_energy":l.light_energy,"enabled":l.visible,"role":role,"below_eye":p.y<ACTUAL_EYE_HEIGHT})
 return out
func install(host:Node3D,kitchen_navigation:float=.23,dining_navigation:float=.22)->bool:
 if game or kitchen_navigation<0. or kitchen_navigation>.30 or dining_navigation<0. or dining_navigation>.30:return false
 game=host;old_report={"actual_eye_m":ACTUAL_EYE_HEIGHT,"sources":list_sources(host)}
 kitchen=host.get_node_or_null("R16_Downlight_0") as SpotLight3D
 dining=host.get_node_or_null("R16_Downlight_1") as SpotLight3D
 if not kitchen or not dining:return false
 if kitchen.global_position.distance_to(KITCHEN_EXPECTED)>.01 or dining.global_position.distance_to(DINING_EXPECTED)>.01:return false
 var lights_out:bool=bool(host.get("lights_out"))
 var kitchen_shade:=host.get_node_or_null("R16_Diffuser_0") as MeshInstance3D
 var dining_mat:=host.get("warm_diffuser_mat") as BaseMaterial3D
 if not kitchen_shade or not dining_mat:return false
 var km:=kitchen_shade.get_active_material(0) as BaseMaterial3D
 if not km:return false
 kitchen.light_energy=kitchen_navigation
 host.set("original_warm_energy",dining_navigation)
 dining.light_energy=0. if lights_out else dining_navigation
 km.emission_energy_multiplier=.19;dining_mat.emission_energy_multiplier=.18
 actual_report={"actual_eye_m":ACTUAL_EYE_HEIGHT,"baseline":old_report,"after":list_sources(host),"actual_kitchen_ceiling_navigation":kitchen.light_energy,"actual_dining_ceiling_navigation":dining.light_energy,"actual_dining_switch_setting":dining_navigation,"actual_light_switch_still_owns_source":true,"global_exposure_unchanged":true,"scope":"High lamp reduction only: must be combined with actual visible low sources and same-camera native validation before promoting."}
 return true
func proof()->Dictionary:
 var p=actual_report.duplicate(true)
 if game:p["current_sources"]=list_sources(game)
 return p
