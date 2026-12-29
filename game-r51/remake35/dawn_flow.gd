extends RefCounted
## Explicit player-controlled time lapse after actually surviving the previous
## rest event. Conversation uses the original author's three lines, physical
## father/car target, and time to read them. No monster-identity conclusion.
const WAIT_HOLD:=1.25
const DAYLIGHT_RISE:=7.0
const INVITE_DWELL:=2.5
const ASK_DWELL:=3.0
const ANSWER_DWELL:=3.5
var phase:="night"
var held:=false
var elapsed:=0.
var commit_pending:=false
var conversation_age:=0.
func request(pressed:bool,rest_complete:bool,actual_rest_position:bool)->bool:
 if not pressed:
  var changed:=held;held=false
  if phase=="waiting":phase="night";elapsed=0.
  return changed
 if phase!="night" or not rest_complete or not actual_rest_position:return false
 held=true;phase="waiting";elapsed=0.;return true
func tick(dt:float,actual_still:bool,entity_hidden:bool)->void:
 var t:=clampf(dt,0.,.05)
 if phase=="waiting":
  if not held or not actual_still or not entity_hidden:
   held=false;phase="night";elapsed=0.;return
  elapsed+=t
  if elapsed>=WAIT_HOLD:
   phase="transition";elapsed=0.;commit_pending=true;held=false
 elif phase=="transition":
  elapsed+=t
  if elapsed>=DAYLIGHT_RISE:
   phase="morning";elapsed=DAYLIGHT_RISE
func take_dawn_commit()->bool:
 if not commit_pending:return false
 commit_pending=false;return true
func light_fraction()->float:
 if phase in ["night","waiting"]:return 0.
 if phase=="transition":return smoothstep(0.,DAYLIGHT_RISE,elapsed)
 return 1.
func contact(actual_car_and_father:bool)->bool:
 if phase!="morning" or not actual_car_and_father:return false
 phase="contact";conversation_age=0.;return true
func ask(actual_car_and_father:bool)->bool:
 if phase!="contact" or not actual_car_and_father or conversation_age<INVITE_DWELL:return false
 phase="question";conversation_age=0.;return true
func conversation_tick(dt:float,actual_father_audible:bool)->void:
 if phase not in ["contact","question","answer"]:return
 if not actual_father_audible:return
 conversation_age+=clampf(dt,0.,.05)
 if phase=="question" and conversation_age>=ASK_DWELL:
  phase="answer";conversation_age=0.
func finish(actual_car_and_father:bool)->bool:
 if phase!="answer" or not actual_car_and_father or conversation_age<ANSWER_DWELL:return false
 phase="closed";conversation_age=0.;return true
func restore(dawn:bool,closed:bool)->void:
 phase="closed" if dawn and closed else "morning" if dawn else "night"
 elapsed=DAYLIGHT_RISE if dawn else 0.;held=false;commit_pending=false;conversation_age=0.
func status()->Dictionary:
 return {"phase":phase,"actual_voluntary_hold":held,"elapsed":elapsed,"native_light_fraction":light_fraction(),"actual_conversation_dwell":conversation_age,"first_night_story_closed":phase=="closed","identity_unresolved":true}
