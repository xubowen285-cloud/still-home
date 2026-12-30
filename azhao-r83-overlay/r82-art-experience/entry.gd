extends "../r81-paper-experience/entry.gd"
## Art-only independently reversible candidate. Original story, collider,
## hidden paper movement/foley, CRT and all late asset budgets remain owned
## by the proved R81 production path.
const R82_FILE:="r82_first_night.cfg"
func _init()->void:
 super._init();r51_tx.target_filename=R82_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R82_FILE) or d.dir_exists(R82_FILE):return ""
 return safe.path_join("userdata").path_join(R82_FILE)
func r53_art_path()->String:
 return String(get_script().resource_path).get_base_dir().path_join("art/scene_art_r82.gd")
func r82_reference_optics_proof()->Dictionary:
 if not r53_art or not r53_art.has_method("actual_r82_optics_proof"):return {"ready":false}
 return r53_art.actual_r82_optics_proof()
