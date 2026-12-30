extends "../r71-candidate/entry.gd"
## Exact R71 gameplay, independent QA-only portable save namespace. This adds
## no new source, trigger, pressure, visual or difficulty override.
const R72_FILE:="r72_first_night.cfg"
func _init()->void:
 super._init()
 r51_tx.target_filename=R72_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R72_FILE) or d.dir_exists(R72_FILE):return ""
 return safe.path_join("userdata").path_join(R72_FILE)
