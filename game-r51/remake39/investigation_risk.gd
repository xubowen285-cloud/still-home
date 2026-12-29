extends "res://remake38b/threat_flow.gd"
## General danger does not require a player to walk into an invisible point.
## A verified, moving source can physically approach an exposed player who
## remains still after the authored warning. No contact is based on mere time.
var encounter_kind:=""
var actual_heard_sequence:=0
var actual_source_toward_before_m:=0.
var actual_source_toward_after_m:=0.
func arm(author_warning:bool,bedside:bool,real_hidden_near:bool,sequence:int,distance:float)->bool:
 if not super.arm(author_warning,bedside,real_hidden_near,sequence,distance):return false
 encounter_kind="bedside";return true
func arm_investigation(author_warning:bool,stimulus_sequence:int,near_source_step:int,actual_investigation_route:bool,distance:float)->bool:
 if phase!="idle" or not author_warning or stimulus_sequence<=0 or near_source_step<=0 or not actual_investigation_route or distance>2.10:return false
 phase="armed";encounter_kind="investigation";actual_heard_sequence=stimulus_sequence;step_sequence=near_source_step;outcome="";actual_source_toward_before_m=0.;actual_source_toward_after_m=0.;return true
func source_step(dt:float,actual_moved:float,physical_clear:bool,distance:float,toward_player:bool)->void:
 if encounter_kind!="investigation" or phase not in ["armed","warning_pending","warned"]:return
 var step_dt:=clampf(dt,0.,.05)
 # A true physically traversed source step only. No approach if an entity
 # disappears, a path is reset, wall intervenes or position is unchanged.
 var movement:=actual_moved if actual_moved>0. and actual_moved<.08 and toward_player and physical_clear and distance<=WARNING_RADIUS else 0.
 if phase=="armed":
  actual_source_toward_before_m=actual_source_toward_before_m+movement if movement>0. else maxf(0.,actual_source_toward_before_m-step_dt*.12)
  if actual_source_toward_before_m>=WARNING_MOTION:
   phase="warning_pending";pending=true
 elif phase=="warned":
  actual_source_toward_after_m=actual_source_toward_after_m+movement if movement>0. else maxf(0.,actual_source_toward_after_m-step_dt*.12)
  if movement>0. and actual_source_toward_after_m>=CONTACT_MOTION and physical_clear and distance<=CONTACT_RADIUS and response_age>=REACTION_GRACE:
   phase="caught";failed=true;outcome="caught"
func contact_with_real_body(actual_collision:bool,physical_clear:bool,distance:float)->bool:
 # The player attempting to continue into the actual grounded entity may
 # be blocked by its body rather than acquire another horizontal meter.
 # Require a native body collision and the already earned response/grace;
 # never substitute a timer or a notional location for a real contact.
 if phase!="warned" or not actual_collision or not physical_clear or distance>CONTACT_RADIUS or response_age<REACTION_GRACE:return false
 if continued_motion+actual_source_toward_after_m<CONTACT_MOTION:return false
 phase="caught";failed=true;outcome="caught";return true
func note_warning(actual_source_played:bool)->bool:
 if not super.note_warning(actual_source_played):return false
 actual_source_toward_after_m=0.;return true
func reset()->void:
 super.reset();encounter_kind="";actual_heard_sequence=0;actual_source_toward_before_m=0.;actual_source_toward_after_m=0.
func status()->Dictionary:
 var result:=super.status()
 result.merge({"encounter_kind":encounter_kind,"last_real_heard_sequence":actual_heard_sequence,"source_actual_toward_before_m":actual_source_toward_before_m,"source_actual_toward_after_m":actual_source_toward_after_m,"no_stationary_timer_contact":true})
 return result
