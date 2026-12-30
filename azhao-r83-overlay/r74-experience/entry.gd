extends "../r72-threat/entry_backturn.gd"
## Only presentation and separate portable namespace. Existing source, save
## semantics, physical warning, retreat/recovery and clock all unchanged.
const R74_FILE:="r74_first_night.cfg"
const R74_UI=preload("runtime/context_ui.gd")
func _init()->void:
 super._init()
 r51_tx.target_filename=R74_FILE
 r53_ui=R74_UI.new()
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R74_FILE) or d.dir_exists(R74_FILE):return ""
 return safe.path_join("userdata").path_join(R74_FILE)
func _unhandled_input(event:InputEvent)->void:
 super._unhandled_input(event)
 if r53_ui:r53_ui.observe_escape(event)
