extends RefCounted
## Actual player-led meal choreography. The event machine accepts only
## physically visible/interactable evidence from the room adapter. No camera
## motion, no temporal substitution for interaction, no requirement to accept
## touch. Shared by normal gameplay and small deterministic native contract test.
const WAIT:="wait_for_private_arrival"
const INVITED:="ordinary_meal"
const PASSING:="passing_bowl"
const GESTURE:="familiar_gesture"
const RESPOND:="responding"
const OFFER:="offered_key"
const FINISH:="toward_old_tape"
var phase:=WAIT
var elapsed_here:=0.
var choice:=""
var warning_known:=false
var witness_familiar:=false
var heard_private_call_fact:=false
var key_taken:=false
var trace:Array[Dictionary]=[]
func event(kind:String,extra:Dictionary={})->void:
 var row={"event":kind,"phase":phase,"elapsed_in_phase":elapsed_here};row.merge(extra);trace.append(row)
func change(to:String)->void:phase=to;elapsed_here=0.
func begin(father_warned:bool,actual_actor_visible:bool)->bool:
 if phase!=WAIT or not father_warned or actual_actor_visible:return false
 warning_known=true;change(INVITED);event("ordinary_meal_invitation_after_warning");return true
func step(dt:float)->void:elapsed_here+=maxf(dt,0.)
func pass_bowl(actual_target:bool)->bool:
 if phase!=INVITED or not actual_target:return false
 change(PASSING);event("player_accepts_ordinary_bowl");return true
func reveal_gesture(actual_motion_finished:bool)->bool:
 if phase!=PASSING or not actual_motion_finished:return false
 change(GESTURE);event("familiar_pinky_gesture");return true
func witness_gesture(actual_visible:bool)->bool:
 if phase!=GESTURE or not actual_visible or witness_familiar:return false
 witness_familiar=true;event("player_can_see_familiar_gesture");return true
func respond(accept:bool,actual_target_or_retreat:bool)->bool:
 if phase!=GESTURE or not witness_familiar or not actual_target_or_retreat:return false
 choice="accepted_pinky" if accept else "withdrew"
 change(RESPOND);event("player_response_to_familiar_gesture",{"choice":choice});return true
func expose_phone_fact(actual_body_beat:bool)->bool:
 if phase!=RESPOND or not actual_body_beat or heard_private_call_fact:return false
 heard_private_call_fact=true;event("ordinary_person_knows_private_call");return true
func offer_key(actual_key_visible:bool)->bool:
 if phase!=RESPOND or not heard_private_call_fact or not actual_key_visible:return false
 change(OFFER);event("old_room_key_offered",{"choice":choice});return true
func take_key(actual_target_and_taken:bool)->bool:
 if phase!=OFFER or not actual_target_and_taken or key_taken:return false
 key_taken=true;change(FINISH);event("player_takes_key_to_verify_tape",{"choice":choice});return true
func status()->Dictionary:return {"phase":phase,"father_warning":warning_known,"witness_familiar":witness_familiar,"heard_private_call_fact":heard_private_call_fact,"choice":choice,"actual_key_taken":key_taken}
