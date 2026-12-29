extends "res://remake35/slice.gd"
## Only repair the actual physical stone threshold discovered in R35 normal
## native walking. All authored dawn dialogue and verified world unchanged.
const BEVELED_EXTERIOR=preload("res://remake35b/dawn_exterior.gd")
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r35b_first_night.cfg")
func _ready()->void:
 day_world=BEVELED_EXTERIOR.new()
 super._ready()
