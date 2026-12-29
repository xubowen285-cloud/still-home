extends "res://remake29/slice.gd"
## R29b selected actual low-physical-practical candidate. The diagnostic
## old/weak-nav-only/real-lamp tests stay independent at R29. User-facing
## candidate keeps low lamp and weak actual top navigation, no optional blue gas.
## Lamp fabric emission is reduced locally to test the noted white shade,
## with actual bulb/spot/omni energy completely unchanged.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r29b_first_night.cfg")
func _ready()->void:
 default_low_lighting_enabled=true
 super._ready()
 if not active:return
 if not low_practical_active or not stove_ready:stop("R29b physically motivated low practicals absent");return
 var fabric:StandardMaterial3D=low_practical.shade_mat
 if not fabric:stop("R29b actual transmitting cloth shade absent");return
 var before:=fabric.emission_energy_multiplier
 var down_before:float=low_practical.down.light_energy
 var diffuse_before:float=low_practical.diffuse.light_energy
 fabric.emission_energy_multiplier=.10
 record("r29b_local_shade_softening_candidate",{"old_cloth_emission":before,"new_cloth_emission":fabric.emission_energy_multiplier,"same_down":low_practical.down.light_energy==down_before,"same_diffuse":low_practical.diffuse.light_energy==diffuse_before,"optional_gas_explicitly_off":true,"native_art_acceptance_pending":true})
