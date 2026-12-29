extends RefCounted
## A missable familiar sensory motif, not a quest gate. No timing/apparition
## before actual source recognition, actual original tape and father's warning.
## The player may depart without seeing anything; the main story remains intact.
const QUIET_DWELL:=.62
var familiar:=false
var emitted:=false
var rechecked:=false
var quiet_for:=0.
var request_pending:=false
var requested_once:=false
func note_original(actual_object:bool,actual_source:bool)->bool:
 if not actual_object or not actual_source:return false
 if familiar:return false
 familiar=true;return true
func step(dt:float,actual_memory:bool,warning:bool,at_bed:bool,actual_hidden_hold:bool,source_occluded:bool,ring_original:bool)->void:
 if emitted or requested_once or not familiar:return
 if actual_memory and warning and at_bed and actual_hidden_hold and source_occluded and ring_original:
  quiet_for+=clampf(dt,0.,.05)
  if quiet_for>=QUIET_DWELL:
   request_pending=true;requested_once=true
 else:quiet_for=0.
func take_request()->bool:
 if not request_pending:return false
 request_pending=false;return true
func note_echo(actual_source:bool)->bool:
 if not actual_source or not requested_once or emitted:return false
 emitted=true;return true
func note_recheck(actual_target:bool,ring_original:bool)->bool:
 if not emitted or rechecked or not actual_target or not ring_original:return false
 rechecked=true;return true
func restore(old_familiar:bool,old_emitted:bool,old_rechecked:bool)->void:
 familiar=old_familiar;emitted=old_familiar and old_emitted;rechecked=emitted and old_rechecked
 requested_once=emitted;request_pending=false;quiet_for=0.
func status()->Dictionary:
 return {"familiar":familiar,"actual_echo_emitted":emitted,"actual_ring_rechecked":rechecked,"quiet_for":quiet_for,"optional_not_story_gate":true,"identity_unresolved":true}
