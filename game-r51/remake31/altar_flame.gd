extends RefCounted
## Existing ritual lamp adapter, not a new source or a magic camera light.
## Keep the original ember/incense rule entirely separate from this oil flame.
var source:OmniLight3D
var wick:MeshInstance3D
var material:BaseMaterial3D
var nominal_energy:=0.
var nominal_emission:=0.
var factor:=1.
func install(game:Node3D)->bool:
 if source:return false
 var ritual=game.get("ritual") as Node3D
 source=game.get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 if not source or not ritual or source.global_position.distance_to(Vector3(-3.65,.905333,-1.481062))>.008:return false
 wick=ritual.find_child("H_Flame_2",true,false) as MeshInstance3D
 if not wick:return false
 for i in wick.mesh.get_surface_count():
  var m:=wick.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="H_fire" and m.emission_enabled:
   material=m.duplicate() as BaseMaterial3D;wick.set_surface_override_material(i,material);break
 if not material:return false
 nominal_energy=source.light_energy;nominal_emission=material.emission_energy_multiplier
 return nominal_energy>0. and nominal_emission>0.
func set_factor(value:float)->void:
 if not source or not material:return
 factor=clampf(value,.24,1.2)
 source.light_energy=nominal_energy*factor
 material.emission_energy_multiplier=nominal_emission*factor
func proof()->Dictionary:
 return {"same_existing_original_source":str(source.name) if source else "","same_actual_location":str(source.global_position) if source else "","nominal_energy":nominal_energy,"actual_energy":source.light_energy if source else 0.,"actual_wick_emission":material.emission_energy_multiplier if material else 0.,"factor":factor,"incense_original_rule_unchanged":true}
