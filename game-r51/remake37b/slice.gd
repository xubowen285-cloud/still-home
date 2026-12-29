extends "res://remake37/slice.gd"
const LATERAL_MOTIF=preload("res://remake37b/bangle_echo_audio.gd")
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r37b_first_night.cfg")
func _ready()->void:
 motif_audio=LATERAL_MOTIF.new()
 super._ready()
