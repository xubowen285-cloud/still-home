extends "res://remake31f/slice.gd"
## Selected native optical art; actual R31e localized glass and R31f exact
## upper sill partition pass. No unverified new art or story changes.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31g_first_night.cfg")
func _ready()->void:
 super._ready()
 if not active:return
 if not sill_probe_ready or not sill_probe.set_enabled(true):stop("R31g exact selected physical upper sill unavailable");return
 record("r31g_actual_selected_window_optics_ready",{"east_glass":east_probe.proof(),"actual_upper_sill":sill_probe.proof(),"unchanged_native_r31d_event":true})
