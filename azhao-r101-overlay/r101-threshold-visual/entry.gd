extends "../r97-story-journey/entry.gd"
## Production presentation only. No story, input, camera, actor position or save change.
const ART_FLOOR=preload("surface_art.gd")
const ART_CEILING=preload("ceiling_dim.gd")
const ART_LAMP=preload("inner_vigil_lamp.gd")
const ART_LATE=preload("late_actor_cloth.gd")
const ART_EARLY_CURVE=preload("early_curve.gd")
var r101_floor=ART_FLOOR.new()
var r101_ceiling=ART_CEILING.new()
var r101_lamp=ART_LAMP.new()
var r101_late=ART_LATE.new()
var r101_early=ART_EARLY_CURVE.new()
var r101_attempts:Dictionary={"floor":false,"ceiling":false,"lamp":false,"late_cloth":false,"early_curve":false}
var r101_night_retired:=false
var r101_released:=false
var r101_cleanup_ok:=true
var r101_tree_exiting:=false
var r101_lamp_checked:=false
func r101_owner_report(leaf:RefCounted,label:String)->Dictionary:
 var p:Dictionary=leaf.proof() if leaf else {}
 p["attempted"]=r101_attempts[label]
 return p
func r101_art_proof()->Dictionary:
 return {"floor":r101_owner_report(r101_floor,"floor"),"ceiling":r101_owner_report(r101_ceiling,"ceiling"),"lamp":r101_owner_report(r101_lamp,"lamp"),"late_cloth":r101_owner_report(r101_late,"late_cloth"),"early_curve":r101_owner_report(r101_early,"early_curve"),"night_retired":r101_night_retired,"cleanup_ok":r101_cleanup_ok,"released":r101_released}
func r101_record_leaf(label:String,ok:bool,leaf:RefCounted)->void:
 record("r101_actual_"+label+("_installed" if ok else "_refused"),leaf.proof())
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or r101_night_retired or r101_released or day_enabled or dawn_installed:return
 if r101_late.active and r50_branch.phase=="approach" and is_instance_valid(entity.shape) and not entity.shape.visible:
  var ok:bool=r101_late.rollback()
  r101_late.receipt["actual_hidden_contact_handoff"]=ok
  record("r101_actual_original_late_cloth_before_contact",r101_late.proof())
  r101_cleanup_ok=r101_cleanup_ok and ok
 if r101_early.active and r90_unknown and r90_unknown.get("contact_retired"):
  r101_early.note_original_contact_handoff()
  record("r101_actual_existing_early_cloth_before_contact",r101_early.proof())
 if not r89_proof().get("ready",false) or not passage_accepted:return
 if not r101_attempts.floor:
  r101_attempts.floor=true;r101_record_leaf("floor",r101_floor.install(self),r101_floor)
 if not r101_attempts.ceiling:
  r101_attempts.ceiling=true;r101_record_leaf("ceiling",r101_ceiling.install(self),r101_ceiling)
 if not r101_attempts.lamp and Engine.get_physics_frames()%6==0:
  var ok:bool=r101_lamp.install(self)
  var why:String=str(r101_lamp.proof().get("reason",""))
  if ok or not why.begins_with("wait for"):
   r101_attempts.lamp=true;r101_record_leaf("lamp",ok,r101_lamp)
 if r101_lamp.active and not r101_lamp_checked and absf(door_angle+24.)<.12 and absf(door_goal+24.)<.12:
  r101_lamp_checked=true
  var ok:bool=r101_lamp.verify_closed_optics(self)
  record("r101_actual_closed_light_boundary",r101_lamp.proof())
  if not ok:r101_cleanup_ok=false
 # Original R90 early owner retains its exact new-material bindings; the
 # proven later shader curve is applied there only when actor is hidden.
 # Restored late saves intentionally have another, mutually exclusive owner.
 if stage!="r20_end" or not r90_unknown_attempted or not entity or not is_instance_valid(entity.shape) or entity.shape.visible or r50_branch.phase!="idle" or r50_branch.attempted:return
 if r90_unknown_ready and not r101_attempts.early_curve:
  r101_attempts.early_curve=true;r101_record_leaf("early_curve",r101_early.install(r90_unknown),r101_early)
 elif not r90_unknown_ready and restored and not r101_attempts.late_cloth:
  r101_attempts.late_cloth=true;r101_record_leaf("late_cloth",r101_late.install(self),r101_late)
func r101_cleanup(for_day:bool)->bool:
 var ok:=true
 if r101_late and r101_late.active:
  if not r101_late.rollback():ok=false
 if r101_ceiling and r101_ceiling.active:
  r101_ceiling.exiting=r101_tree_exiting
  if not r101_ceiling.rollback():ok=false
 if r101_floor and r101_floor.active:
  if not r101_floor.rollback():ok=false
 if r101_lamp:
  if for_day:
   if r101_lamp.active:r101_lamp.extinguish_at_dawn()
  elif r101_tree_exiting:r101_lamp.release_at_tree_exit()
  else:r101_lamp.close()
 r101_cleanup_ok=r101_cleanup_ok and ok
 return ok
func begin_actual_dawn(restored_day:bool=false)->bool:
 if not dawn_installed and not r101_night_retired and (restored_day or actual_entity_hidden()):
  r101_night_retired=true
  var ok:=r101_cleanup(true)
  record("r101_actual_original_world_before_day",{"restored":ok,"actual":r101_art_proof()})
 # Original early owner restores itself; no new owner writes its originals.
 var result:bool=super.begin_actual_dawn(restored_day)
 if result and r101_early and r101_early.active:r101_early.note_original_contact_handoff()
 return result
func r90_release_visual()->bool:
 if r101_released:return super.r90_release_visual()
 r101_released=true
 var ok:=r101_cleanup(false)
 var original:bool=super.r90_release_visual()
 if r101_early:r101_early.close()
 if r101_late:r101_late.rows.clear();r101_late.tex.clear();r101_late.actor=null;r101_late.host=null
 r101_floor=null;r101_ceiling=null;r101_lamp=null;r101_late=null;r101_early=null
 return ok and original
func _exit_tree()->void:
 r101_tree_exiting=true
 if not r101_released:
  # Menu calls release before detach. Direct QA or application quit still
  # rolls back material/light ownership, never reads detached transforms.
  if not r90_release_visual():push_warning("R101 original visual teardown refused")
 super._exit_tree()
