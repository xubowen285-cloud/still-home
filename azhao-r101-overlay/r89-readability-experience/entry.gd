extends "../r88-aisle-experience/entry.gd"
## Existing R83b/R88 physical and story chain; R89 only changes current
## original nighttime indirect ambient mix, never camera or direct lighting.
const R89_FILE:="r89_first_night.cfg"
const R89_AMBIENT=preload("../r89-night-readability/ambient.gd")
var r89_ambient=R89_AMBIENT.new()
var r89_attempted:=false
var r89_ready:=false
func _init()->void:
 super._init()
 r51_tx.target_filename=R89_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R89_FILE) or d.dir_exists(R89_FILE):return ""
 return safe.path_join("userdata").path_join(R89_FILE)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if r89_ready:
  if r89_ambient.has_method("tick"):r89_ambient.tick(self)
  return
 if r89_attempted or dawn_installed or day_enabled or not r88_proof().get("ready",false):return
 r89_attempted=true;r89_ready=r89_ambient.install(self)
 record("r89_actual_existing_readability_installed" if r89_ready else "r89_actual_existing_readability_refused",r89_proof())
func begin_actual_dawn(restored_day:bool=false)->bool:
 if not dawn_installed and (restored_day or actual_entity_hidden()) and r89_ready:
  var restored:bool=r89_ambient.rollback()
  r89_ready=false
  record("r89_actual_original_ambient_restored_before_day",{"restored":restored,"actual_ambient":r89_ambient.proof()})
 return super.begin_actual_dawn(restored_day)
func r89_set_visual_candidate(enabled:bool)->bool:
 return r89_ready and r89_ambient.set_candidate_visible(enabled)
func r89_proof()->Dictionary:
 return {"ready":r89_ready,"attempted":r89_attempted,"actual_night_ambient":r89_ambient.proof(),"no_changed_original_story_or_danger":true}
