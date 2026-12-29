extends RefCounted
## Original chapter-five Q withdrawal / E reach. Integration owns actual
## physical contact, actual audio and scene state, the held input and the
## successful portable config write. This leaf does NOT create a threat,
## play a cue, force the camera, advance the old quiet route or save itself.
const HOLD_SECONDS:=1.45
const WINDOW_SECONDS:=6.0
const MAX_TICK:=.05
const MAX_NEAR_DISTANCE:=1.85
const MAX_SOUND_CONTACT_GAP:=.05
const RECEIPT_SCHEMA:=1
const WITNESSES:=["father_warning_acknowledged","memory_discovered","bedside_active","phone_closed","actual_step_hidden","actual_contact_verified","actual_same_source","actual_original_playing","actual_original_source_verified","actual_new_contact_event","actual_sound_started_this_tick"]
var phase:="idle"
var session_active:=false
var last_sequence:=0
var near_sequence:=0
var contact_source:=Vector3.ZERO
var sound_source:=Vector3.ZERO
var original_source_sha256:=""
var age:=0.
var held_seconds:=0.
var held_key:=""
var needs_neutral:=true
var cancel_reason:=""
var decision:Dictionary={}
func begin_session(actual_step_count:int)->bool:
 if phase!="idle" or session_active or actual_step_count<0:return false
 last_sequence=maxi(last_sequence,actual_step_count);session_active=true
 cancel_reason="";return true
func is_sha256(value:Variant)->bool:
 if not value is String or value.length()!=64:return false
 for i in 64:
  if not value[i] in "0123456789abcdef":return false
 return true
func offer(ev:Dictionary)->bool:
 if not session_active or phase!="idle":return false
 for key in WITNESSES:
  if not ev.get(key,false) is bool or not ev.get(key,false):return false
 var seq:Variant=ev.get("near_sequence",0)
 if not seq is int or seq<=last_sequence:return false
 if not ev.get("actual_step_sequence") is int or ev.actual_step_sequence!=seq:return false
 if not ev.get("sound_sequence") is int or ev.sound_sequence!=seq:return false
 var distance:Variant=ev.get("actual_near_distance_m",-1.)
 if not (distance is float or distance is int) or not is_finite(float(distance)) or float(distance)<0. or float(distance)>MAX_NEAR_DISTANCE:return false
 var point:Variant=ev.get("contact_source")
 var sound_at:Variant=ev.get("sound_source")
 if not point is Vector3 or not sound_at is Vector3:return false
 if not point.is_finite() or not sound_at.is_finite() or point.distance_to(sound_at)>MAX_SOUND_CONTACT_GAP:return false
 if not is_sha256(ev.get("actual_original_source_sha256")):return false
 last_sequence=seq;near_sequence=seq;contact_source=point;sound_source=sound_at
 original_source_sha256=ev.actual_original_source_sha256
 age=0.;held_seconds=0.;held_key="";needs_neutral=true;phase="offered";cancel_reason=""
 return true
func cancel(reason:String="explicit_egress")->void:
 # An invalidated opportunity is never a default reach and never replays.
 if phase=="committed":return
 phase="idle";session_active=false;held_seconds=0.;held_key="";needs_neutral=true
 decision.clear();cancel_reason=reason
func tick(dt:float,q:bool,e:bool,context_valid:bool)->void:
 if phase!="offered" and phase!="ready":return
 # Integration rechecks same locked real physical source, posture, no phone,
 # actual contact/position and active story each tick. Offer-time playback
 # remains an event (a short clip need not play for the entire held choice).
 if not context_valid:cancel("actual_context_lost");return
 if not is_finite(dt) or dt<0.:cancel("invalid_clock");return
 age+=dt
 if age>WINDOW_SECONDS+.0000001:cancel("actual_window_expired");return
 if phase=="ready":return
 if not q and not e:
  held_key="";held_seconds=0.;needs_neutral=false;return
 if q and e:
  held_key="";held_seconds=0.;needs_neutral=true;return
 if needs_neutral:return
 var key:="withdraw" if q else "reach"
 if held_key!="" and held_key!=key:
  held_key="";held_seconds=0.;needs_neutral=true;return
 held_key=key
 # A stalled or externally injected large delta can't fabricate 1.45s of input.
 if dt>MAX_TICK+.0000001:
  held_seconds=0.;needs_neutral=true;held_key="";return
 held_seconds+=dt
 if held_seconds+.0000001<HOLD_SECONDS:return
 held_seconds=HOLD_SECONDS
 decision={"schema":RECEIPT_SCHEMA,"choice":key,"replaced":key=="reach","near_sequence":near_sequence,"sound_sequence":near_sequence,"contact_source":contact_source,"sound_source":sound_source,"actual_original_source_sha256":original_source_sha256,"held_seconds":HOLD_SECONDS}
 phase="ready"
func ready_record()->Dictionary:
 return decision.duplicate(true) if phase=="ready" else {}
func commit_ready(persisted:Dictionary)->bool:
 # The caller supplies exactly what a successful same-file config write/readback
 # returned. No success merely from reaching the time threshold. On write
 # failure it can retry while the real opportunity/context is still live.
 if phase!="ready" or persisted!=decision:return false
 phase="committed";session_active=false
 return true
func restore_record(row:Dictionary,story_valid:bool)->bool:
 # Persisted branch facts are separate from replay: no restored live offer,
 # warning, contact, audio or threat. Never accept malformed branch state.
 if not story_valid or phase!="idle" or session_active:return false
 if not row.get("schema",0) is int or row.schema!=RECEIPT_SCHEMA:return false
 var choice:Variant=row.get("choice")
 if not choice is String or not choice in ["withdraw","reach"]:return false
 if not row.get("replaced") is bool or row.replaced!=(choice=="reach"):return false
 var seq:Variant=row.get("near_sequence")
 if not seq is int or seq<=0 or not row.get("sound_sequence") is int or row.sound_sequence!=seq:return false
 var point:Variant=row.get("contact_source");var source:Variant=row.get("sound_source")
 if not point is Vector3 or not source is Vector3 or not point.is_finite() or not source.is_finite() or point.distance_to(source)>MAX_SOUND_CONTACT_GAP:return false
 if not is_sha256(row.get("actual_original_source_sha256")):return false
 var real_hold:Variant=row.get("held_seconds")
 if not (real_hold is float or real_hold is int) or not is_finite(float(real_hold)) or absf(float(real_hold)-HOLD_SECONDS)>.000001:return false
 decision=row.duplicate(true);near_sequence=seq;last_sequence=maxi(seq,last_sequence)
 contact_source=point;sound_source=source;original_source_sha256=row.actual_original_source_sha256
 phase="committed";session_active=false;held_seconds=HOLD_SECONDS;age=0.
 return true
func status()->Dictionary:
 return {"phase":phase,"session_active":session_active,"near_sequence":near_sequence,"last_sequence":last_sequence,"contact_source":contact_source,"sound_source":sound_source,"actual_original_source_sha256":original_source_sha256,"age_seconds":age,"window_seconds":WINDOW_SECONDS,"held_seconds":held_seconds,"hold_seconds":HOLD_SECONDS,"held_key":held_key,"needs_neutral":needs_neutral,"cancel_reason":cancel_reason,"choice":str(decision.get("choice","")) if phase=="committed" else "","persisted_decision":decision.duplicate(true) if phase=="committed" else {}}
