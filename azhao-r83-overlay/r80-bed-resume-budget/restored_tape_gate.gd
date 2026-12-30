extends RefCounted
## One-way lazy release for a genuinely restored, already-witnessed tape.
## Calls no loader and writes no host state. Parent poll owns real requests.
var evaluated:=false
var held:=false
var released:=false
var initial_reason:=""
var release_reason:=""
var release_frame:=-1
func verified_restore(h)->bool:
 return h.restored and h.stage=="r20_end" and h.meal_restored_complete and h.storage_finished and h.storage_tape_saved and h.tape_inserted_saved and h.memory_discovered and h.next_ready and h.next_flow.memory_verified and h.next_flow.message_pending and h.next_flow.message_acknowledged and h.crt_ready and h.crt.inserted and h.crt.loaded and bool(h.crt.actual_report.get("restored_historical_disk_state",false)) and not h.memory.active and not h.dawn_installed and not h.day_enabled
func demand(h)->String:
 if h.pending_play:return "actual_native_tape_replay_pending"
 if h.prefetch_inflight or h.prefetch_index>0 or h.prefetch_ready:return "actual_existing_original_request"
 if h.dawn_installed or h.day_enabled:return "actual_existing_dawn"
 if h.memory.active:return "actual_original_memory_active"
 if h.rest_attempt.survived and h.rest_attempt.phase=="passed":return "actual_rest_passed"
 if h.bedside.active and h.rest_attempt.near_sequence>0 and h.rest_attempt.phase in ["retreat","release"]:return "actual_rest_"+h.rest_attempt.phase
 if not verified_restore(h):return "actual_original_context_no_longer_eligible"
 return ""
func allow(h)->bool:
 if released:return true
 if not evaluated:
  evaluated=true
  held=verified_restore(h)
  initial_reason="actual_verified_witnessed_tape_restore" if held else "original_loader_not_delayed"
  if not held:released=true;return true
 var why:=demand(h)
 if why.is_empty():return false
 released=true;release_reason=why;release_frame=Engine.get_physics_frames();return true
func proof()->Dictionary:
 return {"actual_evaluated":evaluated,"actual_eligible_restore":held,"actual_deferred":evaluated and held and not released,"actual_released":released,"actual_initial_reason":initial_reason,"actual_release_reason":release_reason,"actual_release_frame":release_frame,"no_fake_ready_or_loader_cancel":true}
