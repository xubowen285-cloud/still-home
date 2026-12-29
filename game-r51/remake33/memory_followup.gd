extends RefCounted
## Actual next first-night causal knowledge, independent of UI/rendering.
## The authored original father's message follows the actual viewed tape,
## not a timer regardless of player action. The physical ring is optional.
const PHONE_DELAY:=2.15
const MIN_MESSAGE_DWELL:=1.20
var ring_inspected:=false
var memory_verified:=false
var offscreen_delay:=0.
var message_pending:=false
var buzz_consumed:=false
var message_open:=false
var message_visible_for:=0.
var message_acknowledged:=false
var bed_chosen:=false
func inspect_ring(actual_target:bool)->bool:
 if not actual_target or ring_inspected:return false
 ring_inspected=true;return true
func step(delta:float,original_memory_observed:bool,actual_screen_visible:bool)->void:
 var dt:=clampf(delta,0.,.05)
 if original_memory_observed:memory_verified=true
 if memory_verified and not message_pending:
  # Don't interrupt the actual recording's final scene or the voice at the
  # door. Let the player decide when to put the evidence down and turn.
  if actual_screen_visible:offscreen_delay=0.
  else:offscreen_delay+=dt
  if offscreen_delay>=PHONE_DELAY:message_pending=true
 if message_open and message_pending:
  message_visible_for+=dt
  if message_visible_for>=MIN_MESSAGE_DWELL:message_acknowledged=true
func take_buzz()->bool:
 if not message_pending or buzz_consumed:return false
 buzz_consumed=true;return true
func open_message()->bool:
 if not message_pending or message_open:return false
 message_open=true;message_visible_for=0.;return true
func close_message()->void:message_open=false;message_visible_for=0.
func choose_bed(actual_bed_target:bool)->bool:
 if not message_acknowledged or not actual_bed_target or bed_chosen:return false
 bed_chosen=true;message_open=false;return true
func restore(stable:Dictionary)->void:
 ring_inspected=bool(stable.get("ring_inspected",false))
 memory_verified=bool(stable.get("memory_verified",false))
 message_pending=memory_verified and bool(stable.get("message_pending",false))
 message_acknowledged=message_pending and bool(stable.get("message_acknowledged",false))
 buzz_consumed=message_pending
 bed_chosen=message_acknowledged and bool(stable.get("bed_chosen",false))
 message_open=false;message_visible_for=0.;offscreen_delay=0.
func status()->Dictionary:
 return {"ring_inspected":ring_inspected,"memory_verified":memory_verified,"message_pending":message_pending,"buzz_consumed":buzz_consumed,"message_open":message_open,"message_acknowledged":message_acknowledged,"bed_chosen":bed_chosen,"actual_visible_message_dwell":message_visible_for,"actual_offscreen_delay":offscreen_delay}
