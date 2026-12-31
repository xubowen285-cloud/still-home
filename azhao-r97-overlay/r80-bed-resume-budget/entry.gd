extends "../r79-bed-budget/entry.gd"
## Actual production wrappers preserve each original loader, interaction and save.
const R80_RESTORE_GATE=preload("restored_tape_gate.gd")
var r80_restored_tape_gate=R80_RESTORE_GATE.new()
func poll_prefetch()->bool:
 if not r80_restored_tape_gate.allow(self):return false
 return super.poll_prefetch()
func _physics_process(dt:float)->void:
 var before:bool=r80_restored_tape_gate.released
 var checked:bool=r80_restored_tape_gate.evaluated
 super._physics_process(dt)
 if not active:return
 if not checked and r80_restored_tape_gate.evaluated and r80_restored_tape_gate.held:
  record("r80_actual_witnessed_restore_tape_prefetch_gate",{"policy":r80_restored_tape_gate.proof(),"actual_stage":stage,"actual_tape_loaded":crt.loaded,"actual_memory_discovered":memory_discovered,"actual_warning_ack":next_flow.message_acknowledged,"actual_prefetch_index":prefetch_index,"actual_prefetch_inflight":prefetch_inflight})
 if not before and r80_restored_tape_gate.released and r80_restored_tape_gate.held:
  record("r80_actual_restored_tape_prefetch_released",{"policy":r80_restored_tape_gate.proof(),"actual_rest":rest_attempt.status(),"actual_pending_play":pending_play,"actual_prefetch_index":prefetch_index,"actual_prefetch_inflight":prefetch_inflight,"actual_queue_length":EARLY_RESOURCES.size()})
func r80_resume_budget_proof()->Dictionary:
 var p:Dictionary=r79_dawn_budget_proof()
 p["actual_restored_tape_gate"]=r80_restored_tape_gate.proof()
 return p
