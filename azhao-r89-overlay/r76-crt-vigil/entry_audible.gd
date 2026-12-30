extends "entry.gd"
const R76B_FILE:="r76b_first_night.cfg"
const R76B_AUDIO=preload("runtime/crt_attention_audible.gd")
func _init()->void:
 super._init()
 r76_crt_attention=R76B_AUDIO.new()
 r51_tx.target_filename=R76B_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R76B_FILE) or d.dir_exists(R76B_FILE):return ""
 return safe.path_join("userdata").path_join(R76B_FILE)
