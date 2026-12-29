extends "res://remake47/bedside_hand_choice.gd"
## Noncontact near-step invitation, NOT original chapter-five replacement.
## The integration owns actual original audio, current real source, grounding,
## graph traversal and acoustic / visual checks. These receipts are not
## a claim that the player touched, identified or was replaced by anyone.
const INTENT_SCHEMA:=2
const NEAR_WITNESSES:=["father_warning_acknowledged","memory_discovered","bedside_active","phone_closed","actual_step_hidden","actual_same_source","actual_original_playing","actual_original_source_verified","actual_sound_started_this_tick","actual_source_at_valid_neighbor","actual_ground_supported","actual_physical_route","actual_audible","actual_occlusion_clear"]
const INTENT_KEYS:=["schema","intention","physical_contact","near_sequence","sound_sequence","near_source","sound_source","actual_original_source_sha256","held_seconds"]
var near_source:=Vector3.ZERO
func offer(_ev:Dictionary)->bool:
 # A different semantics; cannot enter this leaf using the contact API.
 return false
func offer_near(ev:Dictionary)->bool:
 if not session_active or phase!="idle":return false
 if ev.has("replaced") or ev.has("contact_source") or ev.has("choice"):return false
 if not ev.get("physical_contact") is bool or ev.get("physical_contact"):return false
 for key in NEAR_WITNESSES:
  if not ev.get(key,false) is bool or not ev.get(key,false):return false
 var seq:Variant=ev.get("near_sequence")
 if not seq is int or seq<=last_sequence:return false
 var step_seq:Variant=ev.get("actual_step_sequence")
 var audio_seq:Variant=ev.get("sound_sequence")
 if not step_seq is int or step_seq!=seq or not audio_seq is int or audio_seq!=seq:return false
 var distance:Variant=ev.get("actual_near_distance_m")
 if not (distance is float or distance is int) or not is_finite(float(distance)) or float(distance)<0. or float(distance)>MAX_NEAR_DISTANCE:return false
 var source:Variant=ev.get("near_source");var audio:Variant=ev.get("sound_source")
 if not source is Vector3 or not audio is Vector3:return false
 if not source.is_finite() or not audio.is_finite() or source.distance_to(audio)>MAX_SOUND_CONTACT_GAP:return false
 if not is_sha256(ev.get("actual_original_source_sha256")):return false
 last_sequence=seq;near_sequence=seq;near_source=source;sound_source=audio
 original_source_sha256=ev.actual_original_source_sha256
 age=0.;held_seconds=0.;held_key="";needs_neutral=true;phase="offered";cancel_reason=""
 return true
func tick(dt:float,q:bool,e:bool,context_valid:bool)->void:
 # Same input timing contract as contact leaf. Deliberately do NOT call its
 # tick: that creates a replacement record, which is forbidden even transiently
 # for non-contact intent. Integration rechecks real source/context every tick.
 if phase!="offered" and phase!="ready":return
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
 if dt>MAX_TICK+.0000001:
  held_seconds=0.;needs_neutral=true;held_key="";return
 held_seconds+=dt
 if held_seconds+.0000001<HOLD_SECONDS:return
 held_seconds=HOLD_SECONDS
 decision={"schema":INTENT_SCHEMA,"intention":key,"physical_contact":false,"near_sequence":near_sequence,"sound_sequence":near_sequence,"near_source":near_source,"sound_source":sound_source,"actual_original_source_sha256":original_source_sha256,"held_seconds":HOLD_SECONDS}
 phase="ready"
func valid_intent(row:Dictionary)->bool:
 # Exact allowlist: even a plausible added "replaced" or "contact_source"
 # cannot enter durable state. A malformed/absent record is safely rejected.
 if row.size()!=INTENT_KEYS.size():return false
 for k in INTENT_KEYS:
  if not row.has(k):return false
 if not row.schema is int or row.schema!=INTENT_SCHEMA:return false
 if not row.intention is String or not row.intention in ["withdraw","reach"]:return false
 if not row.physical_contact is bool or row.physical_contact:return false
 if not row.near_sequence is int or row.near_sequence<=0 or not row.sound_sequence is int or row.sound_sequence!=row.near_sequence:return false
 if not row.near_source is Vector3 or not row.sound_source is Vector3:return false
 if not row.near_source.is_finite() or not row.sound_source.is_finite() or row.near_source.distance_to(row.sound_source)>MAX_SOUND_CONTACT_GAP:return false
 if not is_sha256(row.actual_original_source_sha256):return false
 var real_hold:Variant=row.held_seconds
 if not (real_hold is float or real_hold is int) or not is_finite(float(real_hold)) or absf(float(real_hold)-HOLD_SECONDS)>.000001:return false
 return true
func commit_ready(persisted:Dictionary)->bool:
 if not valid_intent(persisted):return false
 return super.commit_ready(persisted)
func restore_record(row:Dictionary,story_valid:bool)->bool:
 if not story_valid or phase!="idle" or session_active or not valid_intent(row):return false
 decision=row.duplicate(true);near_sequence=row.near_sequence;last_sequence=maxi(near_sequence,last_sequence)
 near_source=row.near_source;sound_source=row.sound_source;original_source_sha256=row.actual_original_source_sha256
 phase="committed";session_active=false;held_seconds=HOLD_SECONDS;age=0.
 return true
func status()->Dictionary:
 # Never expose parent 'choice' or contact source; semantically no-contact.
 var out:=super.status();out.erase("choice");out.erase("contact_source")
 out["intention"]=str(decision.get("intention","")) if phase=="committed" else ""
 out["physical_contact"]=false;out["near_source"]=near_source
 return out
