extends RefCounted
## Independent early in-world CRT event. No tape, video, texture from external media or additional light.
var crt
var memory
var active:=false
var used:=false
var complete:=false
var reduced:=false
var elapsed:=0.
var factor:=0.
var last_reason:=""
var _original_override:Material
var _original_screen:Material
var _owned:StandardMaterial3D
var _old_energy:=0.
var _old_specular:=0.
var _last_specular:=0.
var _last_energy:=0.
var _wrote_glow:=false
var _screen_mesh:Mesh
var _glow:OmniLight3D
var _screen:MeshInstance3D

func install(source, film=null)->bool:
 if crt!=null:return false
 if film==null:
  crt=source.get("crt")
  memory=source.get("memory")
 else:
  crt=source
  memory=film
 if crt==null or memory==null:return false
 _screen=crt.screen
 _glow=crt.glow
 if not is_instance_valid(_screen) or not is_instance_valid(_glow):return false
 _screen_mesh=_screen.mesh
 return _screen.name=="H_CRT_screen" and _screen_mesh!=null and _screen_mesh.get_surface_count()==1 and crt.previous_screen is StandardMaterial3D and crt.previous_screen.resource_name=="H_screen" and _glow.shadow_enabled and is_equal_approx(_glow.omni_range,1.30)

func _free_owner()->bool:
 return crt!=null and memory!=null and is_instance_valid(_screen) and is_instance_valid(_glow) and not crt.inserted and not crt.loaded and not memory.active and not is_instance_valid(crt.tape_visual) and _screen.mesh==_screen_mesh and crt.screen==_screen and crt.glow==_glow

func begin(low_flash:bool=false)->bool:
 if active or used or not _free_owner():return false
 if _screen.get_active_material(0)!=crt.previous_screen or not is_zero_approx(_glow.light_energy):return false
 _original_override=_screen.material_override
 _original_screen=_screen.get_active_material(0)
 _old_energy=_glow.light_energy
 _old_specular=_glow.light_specular
 _owned=_original_screen.duplicate() as StandardMaterial3D
 if _owned==null:return false
 # Uniform undriven raster field, not footage or simulated multi-second phosphor persistence.
 # The original convex black glass, normals, UV, roughness, and dielectric reflections remain.
 _owned.resource_name="R76_PrivateColdPhosphorField"
 _owned.emission_enabled=true
 _owned.emission=Color(.31,.48,.58)
 _owned.emission_energy_multiplier=0.
 _screen.material_override=_owned
 reduced=low_flash
 elapsed=0.
 factor=0.
 active=true
 used=true
 complete=false
 last_reason=""
 _last_energy=_old_energy
 _wrote_glow=true
 # A CRT emits from a broad phosphor surface; the existing punctual approximation
 # must not cast its own artificial white point reflection in its glass.
 _last_specular=0.
 _glow.light_specular=_last_specular
 return true

func tick(dt:float)->void:
 if not active:return
 if not _free_owner() or _screen.material_override!=_owned or absf(_glow.light_energy-_last_energy)>0.0001 or absf(_glow.light_specular-_last_specular)>.0001:
  last_reason="later_owner_or_physical_crt_changed"
  close()
  return
 var rise:=.90 if reduced else .65
 var plateau:=1.10 if reduced else .70
 var fade:=1.70 if reduced else 1.20
 var total:=rise+plateau+fade
 elapsed=minf(total,elapsed+maxf(dt,0.))
 factor=smoothstep(0.,rise,elapsed) if elapsed<rise else (1. if elapsed<=rise+plateau else 1.-smoothstep(rise+plateau,total,elapsed))
 _owned.emission_energy_multiplier=factor*(.48 if reduced else .86)
 _last_energy=factor*(.044 if reduced else .085)
 _glow.light_energy=_last_energy
 if elapsed>=total:
  complete=true
  last_reason="single_smooth_pulse_complete"
  close()

func close()->void:
 if not active:return
 # Snapshot the screen owner before restoration. A later film can write the
 # exact same numeric energy; equality alone cannot prove continued ownership.
 var screen_is_ours:bool=is_instance_valid(_screen) and _screen.material_override==_owned
 var may_restore_glow:bool=screen_is_ours and memory!=null and not memory.active
 if screen_is_ours:
  _screen.material_override=_original_override
 if may_restore_glow and _wrote_glow and is_instance_valid(_glow) and absf(_glow.light_energy-_last_energy)<=.0001:
  _glow.light_energy=_old_energy
 if may_restore_glow and _wrote_glow and is_instance_valid(_glow) and absf(_glow.light_specular-_last_specular)<=.0001:
  _glow.light_specular=_old_specular
 active=false
 factor=0.
 _wrote_glow=false
 _owned=null
 if last_reason.is_empty():last_reason="explicit_close"

func cancel()->void:
 close()

func proof()->Dictionary:
 return {"active":active,"used":used,"complete":complete,"reduced":reduced,"elapsed":elapsed,"factor":factor,"reason":last_reason,"actual_emission_energy":_owned.emission_energy_multiplier if _owned!=null else 0.,"actual_existing_glow_specular":_glow.light_specular if is_instance_valid(_glow) else -1.,"actual_existing_glow_energy":_glow.light_energy if is_instance_valid(_glow) else -1.,"actual_glow_position":str(_glow.global_position) if is_instance_valid(_glow) else "","actual_original_screen_material":_original_screen==crt.previous_screen if crt!=null else false,"actual_screen_restored":is_instance_valid(_screen) and _screen.material_override==_original_override and not active,"actual_mesh_unchanged":is_instance_valid(_screen) and _screen.mesh==_screen_mesh,"no_media_no_new_light":true}
