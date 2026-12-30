extends "../r69-paper/entry.gd"
## Independent original paper-fold spatial audio. No gameplay writes.
const R70_FILE:="r70_first_night.cfg"
const R70_FOLEY=preload("runtime/paper_foley.gd")
var r70_foley=R70_FOLEY.new()
func _init()->void:
 super._init()
 r51_tx.target_filename=R70_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R70_FILE) or d.dir_exists(R70_FILE):return ""
 return safe.path_join("userdata").path_join(R70_FILE)
func _ready()->void:
 super._ready()
 if active and r69_art_ready:
  var ok:=r70_foley.install(self)
  record("r70_actual_paper_foley_module_ready",{"ready":ok,"source":r70_foley.proof(),"original_gameplay_owner_unchanged":true})
func tick_form(dt:float)->void:
 r70_foley.before_tick(self)
 super.tick_form(dt)
 r70_foley.after_tick(self,dt)
func _exit_tree()->void:
 r70_foley.close()
 super._exit_tree()
