extends "res://remake40b/slice.gd"
## R44b preserves the exact real R44 hinge and investigation state. The
## unknown source mirrors the original family RIGHT hand with the LEFT
## rather than playing the measured occluded right-hand gesture.
## R43 changes only a local derived unknown-source visual. Reuse the exact
## successful R42 low-light lifecycle; do not execute R41 ready (it would
## overwrite the new entity selection). Actual physical investigation stays.
## A real ordinary low passage lamp, mounted on previously measured actual
## wall, replaces part of just one original high navigation source. Only
## physically supported/clear candidates activate; no actor/camera tracking,
## no event-linked light, no global brightening, no story/door/risk change.
const R44_EMBODIED=preload("res://remake44b/unknown_presence_visual.gd")
const R44_FOLEY=preload("res://remake44/door_foley.gd")
var door_foley=R44_FOLEY.new()
var r44_foley_ready:=false
var r44_mimic_consumed:=false
var r44_trace:Dictionary={}
const PASSAGE=preload("res://remake41b/passage_oil.gd")
const HIGH_REPLACE=preload("res://remake42/replaced_high_light.gd")
var passage=PASSAGE.new()
var high_replace=HIGH_REPLACE.new()
var passage_candidate:=false
var passage_accepted:=false
var passage_validation_age:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r44b_first_night.cfg")
func _ready()->void:
 entity=R44_EMBODIED.new()
 super._ready()
 if not active:return
 r44_foley_ready=door_foley.install(self,body,door)
 record("r44_actual_hinge_foley_ready" if r44_foley_ready else "r44_actual_hinge_foley_refused",{"actual_original_sound":door_foley.proof(),"ordinary_door_unchanged_if_refused":true})
 if r39_ready:
  record("r43_actual_local_subject_derivative_ready" if entity.candidate_ready else "r43_actual_local_subject_derivative_refused",{"actual_original_instance_variant":entity.proof(),"candidate_ready":entity.candidate_ready,"old_original_actor_reference_safe":true,"actual_light_unchanged_from_R42":true})
  record("r44_actual_original_full_body_mimic_rig_ready" if entity.mimic_ready else "r44_actual_original_full_body_mimic_rig_refused",{"actual_mimic":entity.mimic_trace(),"mimic_ready":entity.mimic_ready,"actual_original_instance_variant":entity.candidate_ready})
 passage_candidate=passage.install(self)
 if not passage_candidate:record("r42_actual_ordinary_wall_practical_source_refused",{"actual_lamp":passage.proof(),"original_night_unchanged":true})
func _physics_process(dt:float)->void:
 var actual_before:=door_angle
 var autonomous_before:=r20_rattle_time>=0.
 super._physics_process(dt)
 if active and r44_foley_ready and r39_ready and not dawn_installed:r44_tick_foley(actual_before,autonomous_before,dt)
 if not active or not passage_candidate or passage_accepted:return
 passage_validation_age+=dt
 if passage.validate_mount():
  # Even a restored dawn retains the actual ordinary bracket and lamp shell.
  if dawn_installed:
   passage.extinguish_at_dawn();passage_accepted=true
  elif high_replace.install(self,true):
   passage_accepted=true
  else:
   passage.rollback();passage_candidate=false
   record("r42_actual_original_navigation_match_refused",{"actual_lamp":passage.proof(),"original_night_unchanged":true});return
  record("r42_actual_ordinary_low_passage_lamp_supported",{"actual_lamp":passage.proof(),"actual_high_substitution":high_replace.proof(),"dawn":dawn_installed,"no_actor_or_camera_tracking_or_event_flash":true,"old_risk_graph_unchanged":true})
 elif passage_validation_age>=.65:
  record("r42_actual_wall_practical_support_refused",{"actual_lamp":passage.proof(),"original_night_unchanged":true});passage.rollback();passage_candidate=false
func begin_actual_dawn(restored_day:bool=false)->bool:
 var ok:=super.begin_actual_dawn(restored_day)
 if ok and r44_foley_ready:door_foley.reset_motion()
 if ok and passage_accepted:
  passage.extinguish_at_dawn();high_replace.restore()
 return ok
# Diagnostic-only matched actual renderer images, invoked by native QA at an
# already reached true player/source pose. No gameplay input binds this.
func r42_qa_light_comparison(mode:String)->bool:
 if not qa or not passage_accepted or not high_replace.active or dawn_installed:return false
 if mode=="production":
  high_replace.diagnostic_old(false);passage.light_on();return true
 if mode=="low_and_old_high":
  high_replace.diagnostic_old(true);passage.light_on();return true
 if mode=="r41_lighting_only":
  high_replace.diagnostic_old(true);passage.source.light_energy=0.;passage.source.visible=false;passage.wick.visible=false;passage.wick_mat.emission_energy_multiplier=0.;return true
 return false

# Normal real game input. No special camera, no mandatory event. Parent
# genuine door resistance/sweep still owns whether it can move at all.
func request_door(mode:String)->bool:
 var old_goal:=door_goal
 var actual_from:=door_angle
 var old_rattle:=r20_rattle_time>=0.
 var accepted:=super.request_door(mode)
 if not r44_foley_ready or dawn_installed or not is_instance_valid(door):return accepted
 var requested:=OPEN_DEG if mode=="open" else AJAR_DEG if mode=="ajar" else CLOSED_DEG
 var exact_target:bool=absf(door_goal-requested)<.04 and absf(rad_to_deg(door.rotation.y)-door_angle)<.07
 door_foley.note_request(accepted and exact_target,actual_from,door_goal,old_goal,door_move_source=="player",old_rattle or r20_rattle_time>=0.)
 return accepted
func r44_tick_foley(actual_before:float,autonomous_before:bool,dt:float)->void:
 if threat.failed:
  door_foley.reset_motion();return
 var root_at:=director.at as Vector3
 var near_hinge:=Vector2(root_at.x-R44_FOLEY.HINGE.x,root_at.z-R44_FOLEY.HINGE.z).length()<1.35
 var actual_shown:bool=entity.is_shown() and is_instance_valid(entity.shape) and entity.shape.global_position.distance_to(root_at)<.001
 var grounded:bool=door_foley.pending and actual_shown and near_hinge and entity.can_fit_world_at(root_at,entity.heading)
 var event:Dictionary=door_foley.observe(actual_before,door_angle,door_goal,door_move_source=="player",autonomous_before,r20_rattle_time>=0.,dt,root_at,grounded)
 door_foley.tick_player(cam.global_position,dt)
 if not event.is_empty():
  record("r44_actual_player_opening_hinge_played",{"actual_foley":event,"actual_player_position":str(body.global_position),"actual_unknown_shown":actual_shown,"actual_original_story_context":next_flow.message_acknowledged and memory_discovered,"same_low_flash_mode_lineage":true})
  # A genuine ordinary sound can happen without a supernatural response.
  # The single optional performance only uses the actual heard hinge point,
  # never the current player position or a fabricated new actor location.
  var eligible:bool=not r44_mimic_consumed and actual_shown and grounded and near_hinge and next_flow.message_acknowledged and memory_discovered and bool(event.actual_audible) and bool(event.actual_source_body_grounded)
  if eligible and entity.begin_mimic(event):
   r44_mimic_consumed=true
   record("r44_actual_unknown_heard_hinge_begins_mimic",{"actual_foley":event,"actual_source_root":str(root_at),"actual_pose":entity.proof(),"no_live_player_gaze_target":true,"no_root_or_camera_teleport":true})
  else:
   record("r44_actual_hinge_no_supernatural_response",{"actual_foley":event,"eligible_real_source":eligible,"prior_life_event":r44_mimic_consumed,"physical_protection_unmodified":true})
 r44_trace={"actual_door_angle":door_angle,"actual_door_goal":door_goal,"actual_door_rotation":rad_to_deg(door.rotation.y),"ordinary_foley":door_foley.proof(),"foley_pending":door_foley.pending,"mimic_consumed":r44_mimic_consumed,"source_root":root_at,"actual_actor":entity.mimic_trace(),"actual_low_mode":bool(reduced_flicker)}
func r38_recover()->bool:
 var ok:=super.r38_recover()
 if ok and r44_foley_ready:door_foley.reset_motion();r44_mimic_consumed=false
 return ok
func _exit_tree()->void:
 if r44_foley_ready:door_foley.close()
 super._exit_tree()
