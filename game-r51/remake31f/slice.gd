extends "res://remake31e/slice.gd"
## Native selected isolated east glass response. Actual 31e A/B/C/A shows
## large unrealistic ellipses disappear with this material-only change,
## while true partial head and transmission remain. No room light change.
const SILL_DIAGNOSTIC=preload("res://remake31e/east_sill_probe.gd")
var sill_probe=SILL_DIAGNOSTIC.new()
var sill_probe_ready:=false
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31f_first_night.cfg")
func _ready()->void:
 super._ready()
 if not active:return
 if not east_probe_ready or not east_probe.set_mode("B"):stop("R31f actual selected east glass optical correction unavailable");return
 record("r31f_actual_selected_east_glass_local_correction",{"native_evidence_gate":east_probe.proof(),"original_other_sources_preserved":true})
 if not sill_probe.install(self):stop("R31f exact east sill local optical adapter unavailable");return
 sill_probe_ready=true
 record("r31f_exact_ledge_source_material_only_pending",sill_probe.proof())
