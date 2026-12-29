extends RefCounted
## A risk opportunity begins ONLY after the author's actual warning and a
## genuinely heard-position nearby step. Stillness isn't invisibility, but a
## movement response. The actor's identity and intent remain unresolved.
const WARNING_RADIUS:=2.15
const CONTACT_RADIUS:=1.15
const WARNING_MOTION:=.075
const CONTACT_MOTION:=.30
const REACTION_GRACE:=.55
const SAFE_DISTANCE:=2.65
var phase:="idle"
var step_sequence:=0
var exposed_motion:=0.
var exposure_phone:=0.
var continued_motion:=0.
var response_age:=0.
var clear_retreat:=0.
var pending:=false
var failed:=false
var outcome:=""
func arm(author_warning:bool,bedside:bool,real_hidden_near:bool,sequence:int,distance:float)->bool:
 if phase!="idle" or not author_warning or not bedside or not real_hidden_near or sequence<=0 or distance>2.10:return false
 phase="armed";step_sequence=sequence;outcome="";return true
func step(dt:float,still:bool,moved:float,phone:bool,physical_clear:bool,distance:float,toward_source:bool)->void:
 if phase in ["idle","passed","caught"]:return
 var delta:=clampf(dt,0.,.05)
 # Real retreat or solid occlusion removes this specific confrontation, not
 # every hidden thing in the house. It never treats a crouch as a wall.
 if not still and (distance>=SAFE_DISTANCE or not physical_clear):
  clear_retreat+=delta
  if clear_retreat>=.65:
   reset();outcome="retreated";return
 else:clear_retreat=0.
 if phase=="armed":
  if physical_clear and distance<=WARNING_RADIUS and not still:
   exposed_motion=exposed_motion+maxf(0.,moved) if toward_source else maxf(0.,exposed_motion-delta*.50)
   exposure_phone=exposure_phone+delta if phone else 0.
   if exposed_motion>=WARNING_MOTION or exposure_phone>=.65:
    phase="warning_pending";pending=true
  else:
   exposed_motion=maxf(0.,exposed_motion-delta*.50);exposure_phone=0.
 elif phase=="warned":
  response_age+=delta
  if not still and physical_clear and distance<=WARNING_RADIUS and toward_source:
   continued_motion+=maxf(0.,moved)
  else:continued_motion=maxf(0.,continued_motion-delta*.60)
  if physical_clear and not still and toward_source and distance<=CONTACT_RADIUS and response_age>=REACTION_GRACE and continued_motion>=CONTACT_MOTION:
   phase="caught";failed=true;outcome="caught"
func take_warning()->bool:
 if not pending:return false
 pending=false;return true
func note_warning(actual_source_played:bool)->bool:
 if phase!="warning_pending" or not actual_source_played:return false
 phase="warned";response_age=0.;continued_motion=0.;return true
func finish_quiet(actual_retreat_pass:bool)->void:
 if actual_retreat_pass and not failed:
  phase="passed";outcome="quiet_survived";pending=false
func reset()->void:
 phase="idle";step_sequence=0;exposed_motion=0.;exposure_phone=0.;continued_motion=0.;response_age=0.;clear_retreat=0.;pending=false;failed=false;outcome=""
func retry(actual_verified_portable_checkpoint:bool)->bool:
 if not failed or not actual_verified_portable_checkpoint:return false
 reset();outcome="checkpoint_recovered";return true
func status()->Dictionary:
 return {"phase":phase,"actual_original_near_step":step_sequence,"exposed_motion_m":exposed_motion,"actual_after_warning_motion_m":continued_motion,"warning_response_age_s":response_age,"failed":failed,"outcome":outcome,"no_identity_claim":true}
