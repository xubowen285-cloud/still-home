extends RefCounted
## Existing real R16 practical lights only, night .55 coupled intensity.
## No mesh, material resource replacement, new emitters, exposure or low lamp changes.
const FACTOR:=.55
var game:Node3D
var k:SpotLight3D
var d:SpotLight3D
var kp:MeshInstance3D
var dp:MeshInstance3D
var km:BaseMaterial3D
var kl:BaseMaterial3D
var dm:BaseMaterial3D
var art:RefCounted
var owner:RefCounted
var surfaces:Array[Material]=[]
var bases:Array[float]=[]
var active:=false
var installed:=false
var report:Dictionary={}
var failure:=""
var exiting:=false
func closef(a:float,b:float)->bool:return absf(a-b)<.00001
func refuse(s:String)->bool:failure=s;return false
func exact_fixture(light:SpotLight3D,panel:MeshInstance3D,center:Vector3)->bool:
 if not light or not panel or not panel.mesh is CylinderMesh:return false
 var cylinder:=panel.mesh as CylinderMesh
 return light.global_position.distance_to(center+Vector3.DOWN*.052)<.001 and panel.global_position.distance_to(center+Vector3.DOWN*.023)<.001 and closef(cylinder.top_radius,.202) and closef(cylinder.bottom_radius,.202) and closef(cylinder.height,.003) and cylinder.radial_segments==48 and light.global_basis.z.dot(Vector3.UP)>.9999
func install(host:Node3D)->bool:
 if installed or not is_instance_valid(host) or host.get("dawn_installed") or host.get("day_enabled") or not host.get("passage_accepted"):return refuse("R42 supported passage not ready; or already day")
 game=host;owner=host.get("high_replace") as RefCounted;art=host.get("art") as RefCounted
 if not owner or not owner.get("active") or not art or not art.has_method("refresh_bounces"):return refuse("original R42/R26 owner absent")
 k=host.get_node_or_null("R16_Downlight_0") as SpotLight3D;d=host.get_node_or_null("R16_Downlight_1") as SpotLight3D
 kp=host.get_node_or_null("R16_Diffuser_0") as MeshInstance3D;dp=host.get_node_or_null("R16_Diffuser_1") as MeshInstance3D
 if not exact_fixture(k,kp,Vector3(.20,2.76,-2.16)) or not exact_fixture(d,dp,Vector3(1.92,2.76,-1.04)):return refuse("exact original fixture geometry/location absent")
 if owner.get("kitchen")!=k or owner.get("shade")!=kp or art.get("kitchen")!=k or art.get("dining")!=d or art.get("kitchen_shade")!=kp or host.get("warm_lamp")!=d or host.get("warm_diffuser")!=dp:return refuse("original actual fixture ownership")
 km=kp.get_active_material(0) as BaseMaterial3D;kl=owner.get("local_shade") as BaseMaterial3D;dm=host.get("warm_diffuser_mat") as BaseMaterial3D
 if not km or not kl or not dm or not km.emission_enabled or kp.get_surface_override_material(0)!=kl or dp.get_active_material(0)!=dm or dp.material_override!=dm:return refuse("actual existing diffuser ownership")
 if km!=kl and km!=kp.material_override:return refuse("unexpected active kitchen material")
 if not closef(k.light_energy,.12) or not closef(float(host.get("original_warm_energy")),.22) or not closef(d.light_energy,0. if host.get("lights_out") else .22):return refuse("actual night ceiling baselines")
 if not closef(kl.emission_energy_multiplier,.09) or not closef(dm.emission_energy_multiplier,.18) or (km!=kl and not closef(km.emission_energy_multiplier,.19)):return refuse("actual night emissive baselines")
 if dm.emission_enabled==bool(host.get("lights_out")):return refuse("actual dining switch mismatch")
 surfaces=[kp.material_override,kp.get_surface_override_material(0),dp.material_override]
 bases=[k.light_energy,float(host.get("original_warm_energy")),km.emission_energy_multiplier,kl.emission_energy_multiplier,dm.emission_energy_multiplier]
 report={"factor":FACTOR,"actual_kitchen_position":k.global_position,"actual_dining_position":d.global_position,"actual_kitchen_active_override":km==kp.material_override,"actual_R42_local_active":km==kl,"original_values":bases.duplicate(),"actual_direct_and_emissive_coupled":true,"no_added_light_or_geometry":true}
 installed=true
 return set_candidate_visible(true)
func owns(state:bool)->bool:
 if not installed or not is_instance_valid(game) or not is_instance_valid(k) or not is_instance_valid(d) or not is_instance_valid(kp) or not is_instance_valid(dp) or not owner.get("active"):return false
 if kp.material_override!=surfaces[0] or kp.get_surface_override_material(0)!=surfaces[1] or dp.material_override!=surfaces[2] or kp.get_active_material(0)!=km or dp.get_active_material(0)!=dm or game.get("warm_diffuser_mat")!=dm:return false
 var f:float=FACTOR if state else 1.
 var off:bool=game.get("lights_out")
 return closef(k.light_energy,bases[0]*f) and closef(float(game.get("original_warm_energy")),bases[1]*f) and closef(d.light_energy,0. if off else bases[1]*f) and closef(km.emission_energy_multiplier,bases[2]*f) and closef(kl.emission_energy_multiplier,bases[3]*f) and closef(dm.emission_energy_multiplier,bases[4]*f) and km.emission_enabled and dm.emission_enabled!=off
func set_candidate_visible(wanted:bool)->bool:
 if not installed or not owns(active):return refuse("original owner no longer owns exact night state")
 if wanted==active:return true
 if wanted and (game.get("dawn_installed") or game.get("day_enabled")):return refuse("cannot activate in daylight")
 var f:float=FACTOR if wanted else 1.
 k.light_energy=bases[0]*f
 game.set("original_warm_energy",bases[1]*f)
 d.light_energy=0. if game.get("lights_out") else bases[1]*f
 km.emission_energy_multiplier=bases[2]*f
 kl.emission_energy_multiplier=bases[3]*f
 dm.emission_energy_multiplier=bases[4]*f
 if not exiting:art.refresh_bounces()
 active=wanted
 if not owns(active):return refuse("native exact dimmer readback")
 report["current_values"]=[k.light_energy,d.light_energy,km.emission_energy_multiplier,kl.emission_energy_multiplier,dm.emission_energy_multiplier]
 return true
func rollback()->bool:
 if not installed or not active:return true
 if not set_candidate_visible(false):return false
 report["restored_original_owner"]=true
 return true
func proof()->Dictionary:
 var p:=report.duplicate(true);p["installed"]=installed;p["active"]=active;p["failure"]=failure;return p
