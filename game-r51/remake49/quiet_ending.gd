extends RefCounted
## An earned first-night closure; NOT proof of an identity, touch or replacement.
const INTENT=preload("res://remake47/bedside_hand_intent.gd")
const FLOW=preload("res://remake48/cabin_story_flow.gd")
const KEYS=["schema","phase","near_sequence","retreat_sequence","near_distance_mm","retreat_distance_mm","step_sha256","exit_position_mm","outcome"]
var row={"schema":1,"phase":"none","near_sequence":0,"retreat_sequence":0,"near_distance_mm":0,"retreat_distance_mm":0,"step_sha256":"","exit_position_mm":Vector3i.ZERO,"outcome":""}
func snapshot()->Dictionary:return row.duplicate(true)
func number(v:Variant)->bool:return (v is float or v is int) and is_finite(float(v))
func valid(row_:Dictionary,intent:Dictionary,rest_passed:bool,cabin:Dictionary,dawn_closed:bool)->bool:
 if row_.size()!=KEYS.size():return false
 for key in KEYS:
  if not row_.has(key):return false
 if not row_.schema is int or row_.schema!=1 or not row_.phase is String or not row_.phase in ["none","quiet_proved","answer_proved","finished"]:return false
 if row_.phase=="none":return row_==new_empty()
 if not INTENT.new().valid_intent(intent) or intent.intention!="withdraw" or not rest_passed:return false
 if not row_.near_sequence is int or row_.near_sequence!=intent.near_sequence or not row_.retreat_sequence is int or row_.retreat_sequence<=row_.near_sequence:return false
 if row_.step_sha256!=intent.actual_original_source_sha256 or not row_.near_distance_mm is int or not row_.retreat_distance_mm is int:return false
 if row_.near_distance_mm<0 or row_.near_distance_mm>1850 or row_.retreat_distance_mm<3000 or row_.retreat_distance_mm-row_.near_distance_mm<800:return false
 if not row_.exit_position_mm is Vector3i:return false
 if not FLOW.new().valid_row(cabin):return false
 if row_.phase in ["answer_proved","finished"] and (not dawn_closed or not cabin.answer_acknowledged):return false
 if row_.phase=="finished":
  return row_.outcome=="quiet_withdrawal" and absi(row_.exit_position_mm.z-1365)<=600 and row_.exit_position_mm.x>=-11010 and row_.exit_position_mm.x<=-10200 and absi(row_.exit_position_mm.y+85)<=40
 return row_.exit_position_mm==Vector3i.ZERO and row_.outcome==""
func new_empty()->Dictionary:
 return {"schema":1,"phase":"none","near_sequence":0,"retreat_sequence":0,"near_distance_mm":0,"retreat_distance_mm":0,"step_sha256":"","exit_position_mm":Vector3i.ZERO,"outcome":""}
func collect_quiet(intent:Dictionary,rest:Dictionary,cabin:Dictionary)->bool:
 if row.phase!="none" or not INTENT.new().valid_intent(intent) or intent.intention!="withdraw":return false
 if rest.get("phase")!="passed" or rest.get("survived")!=true or not number(rest.get("quiet_actual")) or float(rest.quiet_actual)<2.:return false
 var n:Variant=rest.get("near_audio_distance");var f:Variant=rest.get("retreat_audio_distance")
 if not number(n) or not number(f) or n<0. or n>1.85 or f<3. or f-n<.8:return false
 # Canonical integers: ConfigFile truncates double precision on re-open.
 # Round inward to never relax the safety/chronology boundary.
 var candidate:=new_empty()
 candidate.merge({"phase":"quiet_proved","near_sequence":rest.get("near_real_step"),"retreat_sequence":rest.get("retreat_real_step"),"near_distance_mm":ceili(float(n)*1000.),"retreat_distance_mm":floori(float(f)*1000.),"step_sha256":intent.actual_original_source_sha256},true)
 if not valid(candidate,intent,true,cabin,false):return false
 row=candidate;return true
func collect_answer(intent:Dictionary,cabin:Dictionary,rest_passed:bool,dawn_closed:bool)->bool:
 if row.phase!="quiet_proved":return false
 var candidate:=snapshot();candidate.phase="answer_proved"
 if not valid(candidate,intent,rest_passed,cabin,dawn_closed):return false
 row=candidate;return true
func collect_exit(intent:Dictionary,cabin:Dictionary,rest_passed:bool,dawn_closed:bool,physical:Dictionary)->bool:
 if row.phase!="answer_proved" or physical.get("actual_grounded_exit")!=true:return false
 var p:Variant=physical.get("position")
 if not p is Vector3 or not p.is_finite() or absf(p.z-1.365)>.60 or p.x< -11.01 or p.x> -10.20 or absf(p.y+.085)>.04:return false
 var candidate:=snapshot();candidate.phase="finished";candidate.exit_position_mm=Vector3i(roundi(p.x*1000.),roundi(p.y*1000.),roundi(p.z*1000.));candidate.outcome="quiet_withdrawal"
 if not valid(candidate,intent,rest_passed,cabin,dawn_closed):return false
 row=candidate;return true
func restore(stored:Dictionary,intent:Dictionary,rest_passed:bool,cabin:Dictionary,dawn_closed:bool)->bool:
 if not valid(stored,intent,rest_passed,cabin,dawn_closed):return false
 row=stored.duplicate(true);return true
