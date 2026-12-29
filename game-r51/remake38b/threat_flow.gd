extends "res://remake38/threat_flow.gd"
## Actual sound is prerequisite to an unknown threat's warning. One real
## fallback attempt; two failures deny this confrontation rather than quietly
## convicting the player. Stillness and physical retreat stay untouched.
var attempts:=0
var retry_age:=0.
func take_warning()->bool:
 if not super.take_warning():return false
 attempts+=1;retry_age=0.;return true
func step(dt:float,still:bool,moved:float,phone:bool,physical_clear:bool,distance:float,toward_source:bool)->void:
 super.step(dt,still,moved,phone,physical_clear,distance,toward_source)
 if phase!="warning_pending" or pending:return
 retry_age+=clampf(dt,0.,.05)
 if retry_age<.30:return
 if attempts<2 and physical_clear and distance<=WARNING_RADIUS and not still:
  pending=true;retry_age=0.;return
 reset();outcome="warning_audio_unavailable"
func reset()->void:
 super.reset();attempts=0;retry_age=0.
