extends "res://remake39c/slice.gd"
## A single identity-unconfirmed body follows the actual existing source. The
## dynamic investigation uses only accepted heard snapshots; the original
## authored near-bed scene remains a separately gated sequence. R39c paper
## offering stays fixed and cannot become this separate source or collider.
## Exposed stillness is not permanent immunity: actual source movement can
## close real contact. Original bedroom choices and portable retry remain.
const R39_STIMULUS=preload("res://remake39/step_stimulus.gd")
const R39_DIRECTOR=preload("res://remake39/presence_dynamic.gd")
const R39_RISK=preload("res://remake39/investigation_risk.gd")
const R39_ENTITY=preload("res://remake40/unknown_presence_visual.gd")
const R40_VISUAL_GATE=preload("res://remake40/manifestation_gate.gd")
var manifestation=R40_VISUAL_GATE.new()
var stim=R39_STIMULUS.new()
var entity=R39_ENTITY.new()
var r39_ready:=false
var r39_last_armed_source_step:=0
var r39_last_entity_shown:=false
var r39_trace:Dictionary={}
var r39_last_stimulus:Dictionary={}
var r39_last_visual_refusal:=""
var r39_entity_first_seen:=false
var r39_entity_body:=AnimatableBody3D.new()
var r39_entity_collider:=CollisionShape3D.new()
# Native QA only, never used by the playable entry. The pre-consequence actual
# audio/visual/physical path is identical; only the capture result may be held.
var r39_qa_no_consequence:=false
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r40_first_night.cfg")
func _ready()->void:
 super._ready()
 if not active or not r38_ready or dawn_installed:return
 if not entity.install(self):stop("R39 actual original embodied presence failed");return
 var actual_director=R39_DIRECTOR.new()
 if not actual_director.adopt(director,rest_attempt,entity):stop("R39 existing actual source could not be safely adopted");return
 director=actual_director
 threat=R39_RISK.new();rest_attempt.threat=threat
 if not stim.install(body,feet):stop("R39 actual original foot source/duration mismatch");return
 # Layer3 (bit4) is isolated from existing static-world queries (mask1).
 # The real player collides with the shown grounded entity. Existing actor
 # support/width checks still use actual scenery, never its own collider.
 r39_entity_body.name="R39_ActualEmbodiedContactBody";r39_entity_body.sync_to_physics=false;r39_entity_body.collision_layer=0;r39_entity_body.collision_mask=0;add_child(r39_entity_body)
 var shell:=CapsuleShape3D.new();shell.radius=.32;shell.height=1.50;r39_entity_collider.shape=shell;r39_entity_body.add_child(r39_entity_collider)
 body.collision_mask=body.collision_mask|4
 r39_ready=true
 record("r39_actual_single_source_unknown_body_bound",{"original_actual_source":str(director.at),"original_foot_source":feet.stream.resource_path,"actual_foot_source_seconds":feet.stream.get_length(),"visual":entity.proof(),"no_additional_source_or_camera":true,"actual_unknown_identity_only":true,"actual_contact_body_radius_m":.32,"player_contact_layer":4})
func request_door(mode:String)->bool:
 if r39_ready and not threat.failed and director.resist_actual_door(self,mode):return true
 return super.request_door(mode)
func actual_entity_hidden()->bool:
 if r39_ready and entity.is_shown() and entity.would_be_observed(director.at):return false
 return super.actual_entity_hidden()
func begin_actual_dawn(restored_day:bool=false)->bool:
 var ok:=super.begin_actual_dawn(restored_day)
 if ok and r39_ready:entity.reset_hidden();director.reset_investigation();manifestation.reset();r39_entity_body.collision_layer=0
 return ok
func r38_do_catch(contact:Dictionary)->void:
 if r39_ready and qa and r39_qa_no_consequence:
  record("r39_qa_matched_no_consequence_control",{"actual_same_contact":contact,"actual_catch_would_occur":threat.status(),"same_original_audio_visual_before_consequence":true});threat.reset();rest_attempt.release_interruption();return
 if r39_ready and entity.is_shown():
  entity.note_heading_to(body.global_position)
  # Contact is a real actor pose at its actual source, not a HUD plane or
  # a forced player camera. Actor adapter may refuse an unsafe lean.
  entity.sync(director.at,.01667,true,true)
 super.r38_do_catch(contact)
func r38_recover()->bool:
 var ok:=super.r38_recover()
 if ok and r39_ready:
  entity.reset_hidden();director.reset_investigation();manifestation.reset();r39_entity_body.collision_layer=0;r39_last_entity_shown=false;r39_entity_first_seen=false
  record("r39_actual_presence_reset_on_explicit_checkpoint",{"actual_position":str(director.at),"only_player_requested_retry":true})
 return ok
func r39_actual_story_context()->bool:
 return next_flow.message_acknowledged and memory_discovered
func r39_record_visual(dt:float)->void:
 var should_exist:bool=manifestation.wants_body(r39_actual_story_context() and not dawn_installed,threat.phase,threat.step_sequence,entity.is_shown())
 if director.may_reveal_visual():
  var ok:bool=entity.sync(director.at,dt,should_exist,threat.failed)
  var e:Dictionary=entity.proof()
  if not ok and str(e.get("last_refusal",""))!=r39_last_visual_refusal:
   r39_last_visual_refusal=str(e.get("last_refusal",""))
   record("r39_actual_visual_envelope_refusal",{"physical_source":str(director.at),"actual_visual":e,"no_fake_body_or_teleport":true})
 var shown:bool=entity.is_shown()
 var actual_seen:bool=shown and entity.would_be_observed(entity.shape.global_position)
 manifestation.observe(shown,actual_seen)
 # The actual capsule follows the exact same grounded model/source root;
 # never present a solid invisible body after an unobserved suspension.
 # Collider follows actual rendered root even on a rejected move, never a
 # notional target position or hidden source. A mismatch stays observable as
 # QA failure, not as fabricated contact at the source.
 var actual_root:Vector3=entity.shape.global_position if shown else director.at
 r39_entity_body.global_position=actual_root+Vector3(0.,.75,0.);r39_entity_body.collision_layer=4 if shown else 0
 if shown and not r39_last_entity_shown:
  record("r39_original_embodied_unknown_manifested_unobserved",{"actual_source":str(director.at),"actual_visual":entity.proof(),"no_face_identity_or_forced_camera":true})
 if actual_seen and not r39_entity_first_seen:
  r39_entity_first_seen=true
  record("r39_actual_player_first_may_observe_real_body",{"actual_source":str(director.at),"actual_visual":entity.proof(),"camera":str(cam.global_position),"no_human_recognition_claim":true})
 r39_last_entity_shown=shown
func _physics_process(dt:float)->void:
 var source_before:=Vector3.ZERO;var previous_failed:=false
 if r39_ready:
  source_before=director.at;previous_failed=threat.failed
  if not previous_failed:stim.before(stride)
 super._physics_process(dt)
 if not active or not r39_ready or dawn_installed:return
 if previous_failed and not threat.failed:return # explicit checkpoint, never count reset as a footstep
 if threat.failed:
  r39_record_visual(dt);return
 if director.investigation_allowed(self):
  var evidence:Dictionary=stim.after(stride,director.at)
  if not evidence.is_empty():
   r39_last_stimulus=evidence
   if director.actual_stimulus(evidence):
    entity.note_heading_to(evidence.position)
    record("r39_actual_player_step_heard_at_last_position",{"physical_audio_model":evidence,"real_source_at_hearing":str(director.at),"no_live_player_coordinate_target":true})
   else:record("r39_actual_step_not_accepted_by_listener",{"physical_audio_model":evidence,"not_player_track":true})
  var near_evidence:Dictionary=director.last_investigative_step
  var near_seq:=int(near_evidence.get("actual_source_step",0))
  var distance:float=director.distance_to_player(self,director.at)
  if threat.phase=="idle" and near_seq>r39_last_armed_source_step and distance<=2.10:
   var old_sound:Dictionary=near_evidence.get("source_step",{})
   if threat.arm_investigation(r39_actual_story_context(),int(near_evidence.get("actual_stimulus_sequence",0)),near_seq,not bool(old_sound.get("visible_at_emit",true)),distance):
    r39_last_armed_source_step=near_seq
    record("r39_actual_last_heard_investigation_near_threat_armed",{"source_evidence":near_evidence,"actual_source_position":str(director.at),"actual_body_distance_m":distance,"not_immobile_player_immunity":true});save()
 if threat.phase=="warned" and entity.is_shown():
  var genuine_contact:=false
  for i in body.get_slide_collision_count():
   if body.get_slide_collision(i).get_collider()==r39_entity_body:genuine_contact=true;break
  if genuine_contact and entity.shape.global_position.distance_to(director.at)<.001:
   var physical_contact:=r38_physical_contact()
   if threat.contact_with_real_body(true,bool(physical_contact.actual_contact_clear),float(physical_contact.distance_m)):
    record("r39_actual_player_collides_with_visible_body",{"physical":physical_contact,"actual_body_layer":r39_entity_body.collision_layer,"visual":entity.proof(),"not_a_timer_or_hud_contact":true});r38_do_catch(physical_contact)
 if not threat.failed and threat.encounter_kind=="investigation" and threat.phase in ["armed","warning_pending","warned"]:
  var p:=body.global_position;var now:=director.at as Vector3
  var moved:=source_before.distance_to(now)
  var towards:=Vector2(now.x-p.x,now.z-p.z).length()<Vector2(source_before.x-p.x,source_before.z-p.z).length()-.0002
  var physical:=r38_physical_contact()
  threat.source_step(dt,moved,bool(physical.actual_contact_clear),float(physical.distance_m),towards)
  if threat.take_warning():r38_play_response(physical)
  if threat.failed:r38_do_catch(physical)
 r39_record_visual(dt)
 r39_trace={"actual_stimulus":r39_last_stimulus.duplicate(true),"actual_investigation":director.investigation.proof(),"actual_threat":threat.status(),"actual_visible_source_body":entity.proof(),"actual_source":str(director.at),"visual_suspended":director.visual_suspended,"actual_entity_contact_layer":r39_entity_body.collision_layer,"actual_contact_body_source_match":r39_entity_body.global_position.distance_to(director.at+Vector3(0.,.75,0.))<.001,"actual_contact_body_render_match":not entity.is_shown() or r39_entity_body.global_position.distance_to(entity.shape.global_position+Vector3(0.,.75,0.))<.001,"rare_presentation":manifestation.proof(),"no_current_player_coordinate_target":true}
