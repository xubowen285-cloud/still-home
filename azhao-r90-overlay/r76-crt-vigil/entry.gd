extends "../r74-experience/entry.gd"
## Optional one-time physical off-CRT signal. Original R30 VHS owns all
## later tape behavior and has priority over this transient.
const R76_FILE:="r76_first_night.cfg"
const R76_CRT_DIRECTOR=preload("runtime/crt_attention.gd")
const R76_CRT_VISUAL=preload("../r76-crt/art/crt_phosphor.gd")
var r76_crt_attention=R76_CRT_DIRECTOR.new()
func _init()->void:
 super._init()
 r51_tx.target_filename=R76_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R76_FILE) or d.dir_exists(R76_FILE):return ""
 return safe.path_join("userdata").path_join(R76_FILE)
func _ready()->void:
 super._ready()
 if active and crt_ready and paper_ready and not crt.loaded:
  var ok:bool=r76_crt_attention.install(self,R76_CRT_VISUAL.new())
  record("r76_actual_off_crt_attention_ready",{"ready":ok,"original_VHS_owner":true,"scope":"optional physical CRT foreshadow; failure retains previous game"})
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if r76_crt_attention.ready:r76_crt_attention.tick(dt)
func _exit_tree()->void:
 r76_crt_attention.close()
 super._exit_tree()
