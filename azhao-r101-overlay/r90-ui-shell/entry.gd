extends "../r89-readability-experience/entry.gd"
## Menu-only save selection. No change to original transaction, story/input,
## or current R89 save name. The other new slot is exclusively opt-in.
const SLOT_A:="r89_first_night.cfg"
const SLOT_B:="r90_second_night.cfg"
var r90_slot:=SLOT_A
func choose_slot(name_:String)->bool:
 if is_inside_tree() or name_ not in [SLOT_A,SLOT_B]:return false
 r90_slot=name_;r51_tx.target_filename=name_
 return true
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(r90_slot) or d.dir_exists(r90_slot):return ""
 return safe.path_join("userdata").path_join(r90_slot)
## Independently verified original early cloth source only. A legally
## restored late checkpoint keeps the original original late appearance.
const R90_UNKNOWN=preload("../r90b-unknown-cloth/unknown_art.gd")
const EARLY_VISUAL:=["r19_memorial","r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen","r19_phone","r20_recheck_incense"]
var r90_unknown=R90_UNKNOWN.new()
var r90_unknown_attempted:=false
var r90_unknown_ready:=false
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if r90_unknown_ready:
  r90_unknown.tick(self)
  return
 if r90_unknown_attempted or not r89_proof().get("ready",false) or dawn_installed or day_enabled:return
 r90_unknown_attempted=true
 if stage not in EARLY_VISUAL:
  record("r90_actual_late_restore_kept_original_actor",{"stage":stage});return
 r90_unknown_ready=r90_unknown.install(self)
 record("r90_actual_original_early_cloth_installed" if r90_unknown_ready else "r90_actual_original_early_cloth_refused",r90_actor_proof())
func begin_actual_dawn(restored_day:bool=false)->bool:
 if not dawn_installed and (restored_day or actual_entity_hidden()) and r90_unknown_ready:
  var restored:bool=r90_unknown.rollback()
  r90_unknown_ready=false
  record("r90_actual_old_actor_visual_before_day",{"restored":restored,"actual":r90_unknown.proof()})
 return super.begin_actual_dawn(restored_day)
func r90_set_actor_visible(enabled:bool)->bool:
 return r90_unknown_ready and r90_unknown.set_candidate_visible(enabled)
func r90_actor_proof()->Dictionary:
 return {"ready":r90_unknown_ready,"attempted":r90_unknown_attempted,"actual_art":r90_unknown.proof()}

func r90_release_visual()->bool:
 if not r90_unknown:return true
 var ok:bool=r90_unknown.release_runtime_bindings()
 r90_unknown=null
 r90_unknown_ready=false
 return ok
func _exit_tree()->void:
 if not r90_release_visual():push_warning("R90 original visual teardown refused")
 super._exit_tree()

const R90_BANGLE_DEFAULT_OWNER=preload("release_unused_bangle.gd")
var r90_unused_bangle_release:Dictionary={}
func _ready()->void:
 # The old R37b _ready will construct its real laterally placed service.
 # Free only the old R37 default players that it otherwise drops unowned.
 r90_unused_bangle_release=R90_BANGLE_DEFAULT_OWNER.release(motif_audio)
 super._ready()
 if active:record("r90_actual_unused_bangle_default_released" if r90_unused_bangle_release.get("released",false) else "r90_actual_unused_bangle_default_refused",r90_unused_bangle_release)
