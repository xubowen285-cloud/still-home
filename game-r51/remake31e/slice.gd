extends "res://remake31d/slice.gd"
## Independent short native east-pane optics diagnostic. Baseline until
## A/B/C proves actual source; no speculative visual variant promoted.
const GLASS_DIAGNOSTIC=preload("res://remake31e/east_glass_probe.gd")
var east_probe=GLASS_DIAGNOSTIC.new()
var east_probe_ready:=false
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31e_first_night.cfg")
func _ready()->void:
 super._ready()
 if not active:return
 if not east_probe.install(self):stop("R31e exact east glass isolated native diagnostic unavailable");return
 east_probe_ready=true
 record("r31e_exact_east_glass_light_intersections",east_probe.proof())
