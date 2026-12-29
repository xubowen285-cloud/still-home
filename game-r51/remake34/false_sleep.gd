extends RefCounted
## Voluntary stillness after the actual author's father warning. Only fresh,
## concealed, position-verified footsteps can signal arrival/withdrawal.
## No locked camera, arbitrary instant kill, overlay, or synthetic success timer.
const NEAR:=1.85
const WITHDRAWN:=3.00
const HOLD_QUIET:=2.0
const RELEASE_QUIET:=2.0
var phase:="idle"
var last_sequence:=0
var approaching_distance:=0.
var withdrawal_distance:=0.
var last_quiet:=0.
var near_sequence:=0
var retreat_sequence:=0
var survived:=false
var report_pending:=false
func begin(author_message_seen:bool,actual_bedside:bool,step_sequence:int)->bool:
 if not author_message_seen or not actual_bedside or phase!="idle" or survived:return false
 phase="approach";last_sequence=step_sequence;near_sequence=0;retreat_sequence=0
 approaching_distance=0.;withdrawal_distance=0.;last_quiet=0.
 return true
func abort()->void:
 if phase=="passed":return
 phase="idle";last_quiet=0.
func step(dt:float,still_at_bedside:bool,phone_open:bool,current_distance:float,sequence:int,cue:Dictionary,source_moving:bool,source_hidden:bool)->void:
 if phase=="idle" or phase=="passed":return
 if not still_at_bedside or phone_open:abort();return
 var fresh:=sequence>last_sequence
 if fresh:last_sequence=sequence
 var fresh_hidden:=fresh and not bool(cue.get("visible_at_emit",true)) and float(cue.get("sleep_distance",-1.))>=0.
 var cue_d:=float(cue.get("sleep_distance",-1.))
 var near_enough:=current_distance<=NEAR+.35
 var quiet:=source_hidden and not source_moving and not fresh
 match phase:
  "approach":
   if fresh_hidden and cue_d<=NEAR:
    near_sequence=sequence;approaching_distance=cue_d;phase="hold";last_quiet=0.
  "hold":
   last_quiet=last_quiet+clampf(dt,0.,.05) if quiet and near_enough else 0.
   if last_quiet>=HOLD_QUIET:phase="retreat";last_quiet=0.
  "retreat":
   if fresh_hidden and cue_d>=WITHDRAWN and cue_d-approaching_distance>=.8:
    retreat_sequence=sequence;withdrawal_distance=cue_d;phase="release";last_quiet=0.
  "release":
   last_quiet=last_quiet+clampf(dt,0.,.05) if quiet and current_distance>=WITHDRAWN else 0.
   if last_quiet>=RELEASE_QUIET:
    phase="passed";survived=true;report_pending=true
func take_pass()->bool:
 if not report_pending:return false
 report_pending=false;return true
func restore(passed:bool)->void:
 survived=passed;phase="passed" if passed else "idle";report_pending=false
func status()->Dictionary:
 return {"phase":phase,"near_real_step":near_sequence,"retreat_real_step":retreat_sequence,"near_audio_distance":approaching_distance,"retreat_audio_distance":withdrawal_distance,"quiet_actual":last_quiet,"survived":survived}
