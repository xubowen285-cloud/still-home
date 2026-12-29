extends RefCounted
## Actual R41 full-door photograph showed the kitchen upper cabinet hotspot
## dominating the poorly lit figure. Replace part of one existing high source
## only after a real ordinary low wall lamp is physically validated. No global
## environment/exposure/other light changes; original shader resource shared
## by other objects is never edited. Existing coupled bounce keeps ownership.
const EXPECTED:=Vector3(.20,2.708,-2.16)
const NEW_ENERGY:=.12
const NEW_EMISSION:=.09
var game:Node3D
var kitchen:SpotLight3D
var shade:MeshInstance3D
var original_override:Material
var local_shade:BaseMaterial3D
var old_energy:=0.
var old_emission:=0.
var active:=false
var report:Dictionary={}
func install(host:Node3D,actual_low_valid:bool)->bool:
 if active or not actual_low_valid:return false
 var k:=host.get_node_or_null("R16_Downlight_0") as SpotLight3D
 var s:=host.get_node_or_null("R16_Diffuser_0") as MeshInstance3D
 var a=host.get("art")
 if not k or not s or not s.mesh or s.mesh.get_surface_count()!=1 or not a or not a.has_method("refresh_bounces"):return false
 if k.global_position.distance_to(EXPECTED)>.01 or absf(k.light_energy-.23)>.001:return false
 var mat:=s.get_active_material(0) as BaseMaterial3D
 if not mat or not mat.emission_enabled or absf(mat.emission_energy_multiplier-.19)>.001:return false
 game=host;kitchen=k;shade=s;original_override=s.get_surface_override_material(0);old_energy=k.light_energy;old_emission=mat.emission_energy_multiplier
 local_shade=mat.duplicate() as BaseMaterial3D
 if not local_shade:return false
 shade.set_surface_override_material(0,local_shade);active=true
 diagnostic_old(false)
 report={"actual_source":str(kitchen.name),"actual_world_height":kitchen.global_position.y,"original_energy":old_energy,"original_shade_emission":old_emission,"replacement_ordinary_low_supported":true,"actual_new_energy":NEW_ENERGY,"actual_new_shade_emission":NEW_EMISSION,"actual_coupled_existing_bounce":true,"no_global_exposure_or_other_fixture_change":true,"original_shared_material_untouched":true}
 return true
func diagnostic_old(old:bool)->bool:
 if not active or not is_instance_valid(kitchen) or not is_instance_valid(shade):return false
 kitchen.light_energy=old_energy if old else NEW_ENERGY
 local_shade.emission_energy_multiplier=old_emission if old else NEW_EMISSION
 game.get("art").refresh_bounces()
 return true
func restore()->void:
 if not active:return
 if is_instance_valid(kitchen):kitchen.light_energy=old_energy
 if is_instance_valid(shade):shade.set_surface_override_material(0,original_override)
 if is_instance_valid(game) and game.get("art"):game.get("art").refresh_bounces()
 active=false
 report["restored_original_at_daylight_or_rollback"]=true
func proof()->Dictionary:return report.duplicate(true)
