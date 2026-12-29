extends "res://remake55/slice.gd"
const R56_FILE:="r56_first_night.cfg"
func _init()->void:
 super._init()
 r51_tx.target_filename=R56_FILE
func r53_art_path()->String:return "res://remake56/scene_art.gd"
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R56_FILE) or d.dir_exists(R56_FILE):return ""
 return safe.path_join("userdata").path_join(R56_FILE)
