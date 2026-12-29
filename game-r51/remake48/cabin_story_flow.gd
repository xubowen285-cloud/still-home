extends RefCounted
## Author's chapter-six family interaction at a *parked* car. The physical
## adapter owns actual handle/seat/support, bone-grip and food transfer,
## actual readable father and real safe exit. This state never drives a car,
## forces a camera, creates touches, or decides identities/replacement.
const QUESTION_READ:=3.0
const ANSWER_READ:=3.5
const SCHEMA:=1
const SAVE_KEYS:=["schema","invited","offer_outcome","question_asked","answer_presented","answer_acknowledged"]
var phase:="outside"
var invited:=false
var seated:=false
var offer_outcome:="" # taken | not_taken; no claim food was eaten
var question_asked:=false
var answer_presented:=false
var answer_acknowledged:=false
var age:=0.
func invite(actual_father_contact:bool)->bool:
 if invited or seated or not actual_father_contact:return false
 invited=true;phase="invited";return true
func board(actual_handle:bool,actual_seat_supported:bool,actual_father_ready:bool)->bool:
 if not invited or seated or not actual_handle or not actual_seat_supported or not actual_father_ready:return false
 seated=true;age=0.
 if answer_acknowledged:phase="finished"
 elif answer_presented:phase="answer"
 elif question_asked:phase="question"
 elif offer_outcome=="taken":phase="received"
 else:phase="seated"
 return true
func show_offer(actual_father_grip:bool,actual_bun_visible:bool)->bool:
 if not seated or phase!="seated" or not offer_outcome.is_empty() or not actual_father_grip or not actual_bun_visible:return false
 phase="offered";age=0.;return true
func request_take(actual_player_reach:bool)->bool:
 if not seated or phase!="offered" or not actual_player_reach:return false
 phase="taking";return true
func complete_take(actual_player_grip:bool,actual_transfer:bool)->bool:
 if not seated or phase!="taking" or not actual_player_grip or not actual_transfer:return false
 offer_outcome="taken";phase="received";age=0.;return true
func ask(actual_father_readable:bool)->bool:
 if not seated or question_asked or not actual_father_readable or not phase in ["offered","received"]:return false
 if offer_outcome.is_empty():offer_outcome="not_taken"
 question_asked=true;phase="question";age=0.;return true
func tick(dt:float,actual_father_readable:bool)->void:
 if not seated or not actual_father_readable or not phase in ["question","answer"] or not is_finite(dt) or dt<0. or dt>.05:return
 age+=dt
 if phase=="question" and age>=QUESTION_READ:
  answer_presented=true;phase="answer";age=0.
func finish(actual_father_readable:bool)->bool:
 if not seated or phase!="answer" or not actual_father_readable or age<ANSWER_READ:return false
 answer_acknowledged=true;phase="finished";age=0.;return true
func exit(actual_clear_ground_exit:bool)->bool:
 if not seated or not actual_clear_ground_exit:return false
 seated=false;phase="invited";age=0.;return true
func snapshot()->Dictionary:
 return {"schema":SCHEMA,"invited":invited,"offer_outcome":offer_outcome,"question_asked":question_asked,"answer_presented":answer_presented,"answer_acknowledged":answer_acknowledged}
func valid_row(row:Dictionary)->bool:
 if row.size()!=SAVE_KEYS.size():return false
 for k in SAVE_KEYS:
  if not row.has(k):return false
 if not row.schema is int or row.schema!=SCHEMA:return false
 for k in ["invited","question_asked","answer_presented","answer_acknowledged"]:
  if not row[k] is bool:return false
 if not row.offer_outcome is String or not row.offer_outcome in ["","taken","not_taken"]:return false
 if not row.invited and (not row.offer_outcome.is_empty() or row.question_asked or row.answer_presented or row.answer_acknowledged):return false
 if row.question_asked and row.offer_outcome.is_empty():return false
 if row.offer_outcome=="not_taken" and not row.question_asked:return false
 if row.answer_presented and not row.question_asked:return false
 if row.answer_acknowledged and not row.answer_presented:return false
 return true
func restore(row:Dictionary,story_valid:bool)->bool:
 if not story_valid or seated or invited or not valid_row(row):return false
 invited=row.invited;offer_outcome=row.offer_outcome;question_asked=row.question_asked;answer_presented=row.answer_presented;answer_acknowledged=row.answer_acknowledged
 seated=false;phase="invited" if invited else "outside";age=0.;return true
func status()->Dictionary:
 var p:=snapshot();p.merge({"phase":phase,"seated":seated,"actual_conversation_age":age,"complete":answer_acknowledged,"no_replacement_or_identity_inference":true,"parked_only":true});return p
