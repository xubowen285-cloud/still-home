extends RefCounted
## One actual previous E-contact receipt, one witnessed father cuff
## abnormality, actual original answer and physical exit. No identity claim.
const CONTACT=preload("res://remake50/contact_receipt.gd")
const CABI=preload("res://remake48/cabin_story_flow.gd")
const FATHER_SHA:="62568e69b72780d9e2407fb8b94c545d1402628705b35f2f18a5cea5b3b930c8"
const AUDIO_SHA:="6e27d815695d000d86615268ead82dc2e195c3e7ea4baff9d1398d771b404880"
const KEYS=["schema","phase","near_sequence","contact_sequence","cuff","exit_position_mm","outcome"]
const CUFF_KEYS=["schema","father_sha256","cuff_sound_sha256","first_frame","second_frame","first_cabin_mm","second_cabin_mm","first_motion_mm","second_motion_mm","observed_first_ticks","observed_second_ticks","actual_own_sleeve","second_kind"]
var row:Dictionary={}
func _init()->void:row=empty()
func empty()->Dictionary:
 return {"schema":1,"phase":"none","near_sequence":0,"contact_sequence":0,"cuff":{},"exit_position_mm":Vector3i.ZERO,"outcome":""}
func snapshot()->Dictionary:return row.duplicate(true)
func mm(p:Vector3)->Vector3i:return Vector3i(roundi(p.x*1000.),roundi(p.y*1000.),roundi(p.z*1000.))
func valid_local(p:Variant)->bool:
 return p is Vector3i and absi(p.x)<=1100 and p.y>=350 and p.y<=1450 and p.z>=-950 and p.z<=600
func valid_cuff(c:Dictionary)->bool:
 if c.size()!=CUFF_KEYS.size():return false
 for k in CUFF_KEYS:
  if not c.has(k):return false
 if c.schema!=1 or c.father_sha256!=FATHER_SHA or c.cuff_sound_sha256!=AUDIO_SHA or c.actual_own_sleeve!=true or c.second_kind!="own_cuff_recheck":return false
 if not c.first_frame is int or not c.second_frame is int or c.first_frame<=0 or c.second_frame<=c.first_frame:return false
 if not valid_local(c.first_cabin_mm) or not valid_local(c.second_cabin_mm):return false
 for k in ["first_motion_mm","second_motion_mm","observed_first_ticks","observed_second_ticks"]:
  if not c[k] is int:return false
 if c.first_motion_mm<6 or c.second_motion_mm<6 or c.first_motion_mm>120 or c.second_motion_mm>120:return false
 return c.observed_first_ticks>=8 and c.observed_second_ticks>=8
func valid(r:Dictionary,intent:Dictionary,contact:Dictionary,rest_passed:bool,cabin:Dictionary,dawn_closed:bool,day:bool)->bool:
 if r.size()!=KEYS.size():return false
 for k in KEYS:
  if not r.has(k):return false
 if r.schema!=1 or not r.phase in ["none","contact_proved","cuff_proved","answer_proved","finished"]:return false
 if r.phase=="none":return r==empty()
 if contact.is_empty() or not CONTACT.new().valid(contact,intent) or r.near_sequence!=contact.near_sequence or r.contact_sequence!=contact.contact_sequence:return false
 if not r.cuff is Dictionary or not r.exit_position_mm is Vector3i:return false
 if r.phase=="contact_proved":return r.cuff.is_empty() and r.exit_position_mm==Vector3i.ZERO and r.outcome==""
 if not rest_passed or not day or not CABI.new().valid_row(cabin) or not cabin.invited or not valid_cuff(r.cuff):return false
 if r.phase in ["answer_proved","finished"] and (not dawn_closed or not cabin.answer_acknowledged):return false
 if r.phase=="finished":return r.outcome=="unquiet_contact" and r.exit_position_mm.x>=-11010 and r.exit_position_mm.x<=-10200 and absi(r.exit_position_mm.z-1365)<=600 and absi(r.exit_position_mm.y+85)<=40
 return r.exit_position_mm==Vector3i.ZERO and r.outcome==""
func collect_contact(intent:Dictionary,c:Dictionary)->bool:
 if row.phase!="none" or c.is_empty() or not CONTACT.new().valid(c,intent):return false
 row.phase="contact_proved";row.near_sequence=c.near_sequence;row.contact_sequence=c.contact_sequence
 return true
func collect_cuff(intent:Dictionary,c:Dictionary,rest_passed:bool,cabin:Dictionary,day:bool,actual_cuff:Dictionary)->bool:
 if row.phase!="contact_proved" or not valid_cuff(actual_cuff):return false
 var candidate:=snapshot();candidate.phase="cuff_proved";candidate.cuff=actual_cuff.duplicate(true)
 if not valid(candidate,intent,c,rest_passed,cabin,false,day):return false
 row=candidate;return true
func collect_answer(intent:Dictionary,c:Dictionary,rest_passed:bool,cabin:Dictionary,closed:bool,day:bool)->bool:
 if row.phase!="cuff_proved":return false
 var candidate:=snapshot();candidate.phase="answer_proved"
 if not valid(candidate,intent,c,rest_passed,cabin,closed,day):return false
 row=candidate;return true
func collect_exit(intent:Dictionary,c:Dictionary,rest_passed:bool,cabin:Dictionary,closed:bool,day:bool,physical:Dictionary)->bool:
 if row.phase!="answer_proved" or physical.get("actual_grounded_exit",false)!=true:return false
 var p:Variant=physical.get("position")
 if not p is Vector3 or not p.is_finite():return false
 var candidate:=snapshot();candidate.phase="finished";candidate.exit_position_mm=mm(p);candidate.outcome="unquiet_contact"
 if not valid(candidate,intent,c,rest_passed,cabin,closed,day):return false
 row=candidate;return true
func restore(r:Dictionary,intent:Dictionary,c:Dictionary,rest_passed:bool,cabin:Dictionary,closed:bool,day:bool)->bool:
 if not valid(r,intent,c,rest_passed,cabin,closed,day):return false
 row=r.duplicate(true);return true
