extends "../r83-art-experience/entry.gd"
## R88 has no R87 narrative or new danger behavior. The existing original
## complete R83b scene owns physics, sound, endings, input and save semantics.
const R88_FILE:="r88_first_night.cfg"
const R88_VISUAL=preload("../r88-aisle-art/scene_art.gd")
var r88_art=R88_VISUAL.new()
var r88_attempted:=false
var r88_ready:=false
func _init()->void:
 super._init()
 r51_tx.target_filename=R88_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R88_FILE) or d.dir_exists(R88_FILE):return ""
 return safe.path_join("userdata").path_join(R88_FILE)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if r88_ready:
  r88_art.tick(self)
  return
 if r88_attempted or dawn_installed or day_enabled or not r60_door_ready or not r68_art.ready or not r82_reference_optics_proof().get("ready",false) or not r83_bedding_proof().get("ready",false):return
 r88_attempted=true
 r88_ready=r88_art.install(self)
 record("r88_actual_native_aisle_art_installed" if r88_ready else "r88_actual_native_aisle_art_refused",r88_proof())
func begin_actual_dawn(restored_day:bool=false)->bool:
 if not dawn_installed and (restored_day or actual_entity_hidden()) and r88_ready:
  var restored:bool=r88_art.rollback()
  r88_ready=false
  record("r88_actual_aisle_art_released_before_original_day",{"restored":restored,"actual_art":r88_art.proof()})
 return super.begin_actual_dawn(restored_day)
func r88_set_visual_candidate(enabled:bool)->bool:
 return r88_ready and r88_art.set_candidate_visible(enabled)
func r88_proof()->Dictionary:
 return {"ready":r88_ready,"attempted":r88_attempted,"actual_original_room":r88_art.proof(),"no_changed_story_or_gameplay":true}
