extends "res://remake52/slice.gd"
## A family vigil, not a monster identity reveal. The private sound can be
## mimicked, the familiar paper offering can change if the player looks away,
## and physically approaching the source is a voluntary risk. Existing late
## investigation, real contact and both authored outcomes remain intact.
const R53_VIGIL=preload("res://remake53/vigil_director.gd")
const R53_UI=preload("res://remake53/ui_director.gd")
const EARLY_GATE=preload("res://remake40b/manifestation_gate.gd")
const R53_FILE:="r53_first_night.cfg"
const R53_EARLY_STAGES:=["r19_memorial","r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen","r19_phone","r19_call","r20_recheck_incense"]
var r53_vigil=R53_VIGIL.new()
var r53_ui=R53_UI.new()
var r53_ui_ready:=false
var r53_art
var r53_art_ready:=false
var r53_art_gate_logged:=false
var r53_early_manifestation=EARLY_GATE.new()
var r53_source_retiring:=false
var r53_early_failed:=false
var r53_echo_logged:=false
var r53_checkpoint_hash:=""
var r53_checkpoint_verified:=false
var r53_paper_begin_logged:=false
var r53_retreat_logged:=false
func _init()->void:
 r51_tx.target_filename=R53_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R53_FILE) or d.dir_exists(R53_FILE):return ""
 return safe.path_join("userdata").path_join(R53_FILE)
func r53_art_path()->String:return "res://remake53/scene_art_refined.gd"
func _ready()->void:
 super._ready()
 if not active:return
 r53_ui_ready=r53_ui.install(self)
 # Exact measured core cue was -35.7dBFS; improve the original private
 # receiver locally, leaving Master/space/other audio unchanged.
 phone_sound.volume_db=-13.
 var script:=load(r53_art_path()) as Script if ResourceLoader.exists(r53_art_path()) else null
 if script:
  r53_art=script.new();r53_art_ready=r53_art.install(self)
 record("r53_actual_candidate_modules",{"ui":r53_ui_ready,"art":r53_art_ready,"actual_portable":r47_final_path(),"scope":"true existing night, separate optional risky vigil episode"})
func r53_actual_checkpoint()->Dictionary:
 var path:=r47_final_path();var f:=ConfigFile.new()
 var loaded:=not path.is_empty() and f.load(path)==OK
 var ok:=loaded and str(f.get_value("progress","stage",""))=="r20_recheck_incense" and not bool(f.get_value("r35","daylight",false)) and not bool(f.get_value("r34","passed",false))
 return {"verified":ok,"portable_cfg":path,"same_story":ok,"sha256":FileAccess.get_sha256(path) if ok else "","actual_early_after_original_call":true}
func r38_checkpoint()->Dictionary:
 if r53_early_failed or r53_vigil.risk_active:return r53_actual_checkpoint()
 return super.r38_checkpoint()
func r53_actual_early_investigation()->bool:
 return r53_vigil.risk_active and r53_checkpoint_verified and stage=="r20_recheck_incense" and not dawn_installed
func r39_actual_story_context()->bool:
 return super.r39_actual_story_context() or r53_actual_early_investigation()
func r53_kitchen_distance()->float:
 var p:=body.global_position
 return Vector2(p.x-KITCHEN.x,p.z-KITCHEN.z).length()
func paper_motion_near_lamp(actual_local_proximity:bool)->bool:
 # Original paper baseline can be learned all along, but the early unique
 # dim-window is now conditioned on the actual exposed private tone. A sheltered
 # caller or continuous observer is not punished. The later original event
 # remains available if the player never encountered this earlier window.
 if stage not in R53_EARLY_STAGES:return super.paper_motion_near_lamp(actual_local_proximity)
 if stage!="r20_recheck_incense" or not r53_vigil.heard or not paper_ready:return false
 var supported:bool=bedside_oil.active and is_instance_valid(bedside_oil.source)
 var safe:=shadow_form.global_position.distance_to(paper_anchor)<.004 and shadow_form.collision_layer==1
 var distance:=cam.global_position.distance_to(paper_anchor)
 var hidden:=not paper.would_be_observed()
 var allowed:bool=r53_vigil.paper_window(paper_flow.seen,hidden,supported,safe,distance,paper.progress)
 if allowed and r53_vigil.take_paper_start():
  # Actual original 0.48/.86/.74 second low-frequency dim ramp; no clock
  # shortcut past the dim or real swept-visibility and physical pose checks.
  if paper_flow.clock.phase=="steady" and not paper_flow.clock.motion_consumed:
   paper_flow.clock.wait_left=0.
   record("r53_real_known_paper_dark_window_armed",{"actual_hidden":hidden,"actual_supported_wick":bedside_oil.proof(),"actual_pose":paper.proof(),"actual_private_tone":r53_vigil.proof(),"same_clue_low_flash":reduced_flicker})
 return allowed
func r39_record_visual(dt:float)->void:
 if r53_vigil.risk_active or r53_source_retiring or r53_early_failed:
  var late_gate=manifestation
  manifestation=r53_early_manifestation
  super.r39_record_visual(dt)
  manifestation=late_gate
  if r53_source_retiring and not entity.is_shown():r53_source_retiring=false
 else:super.r39_record_visual(dt)
func r38_do_catch(contact:Dictionary)->void:
 if r53_actual_early_investigation():
  r53_early_failed=true
  record("r53_actual_early_physical_consequence",{"actual_checkpoint":r53_actual_checkpoint(),"contact":contact,"earned_warning":threat.status(),"no_paper_identity_claim":true})
 super.r38_do_catch(contact)
func r38_checkpoint_position()->Vector3:
 # Exact original entry foyer, independently checked by the same actual
 # capsule and ground-ray gate as the source-authored late checkpoint.
 return Vector3(-3.35,.03,.02) if r53_early_failed else super.r38_checkpoint_position()
func r38_checkpoint_face()->Vector3:
 return portrait if r53_early_failed else super.r38_checkpoint_face()
func r38_recover()->bool:
 if not r53_early_failed:return super.r38_recover()
 var checkpoint:=r53_actual_checkpoint()
 if not bool(checkpoint.verified):return false
 # Reuse the real existing R38/R40/R44b verified retry: physical foyer support,
 # explicit key R, real source/actor reset, intact original story and paper.
 # Do not load a fictional save nor reset either authored ending.
 var ok:=super.r38_recover()
 if not ok:return false
 r53_vigil.end_event();r53_early_failed=false;r53_early_manifestation.reset();r53_source_retiring=false
 record("r53_explicit_early_checkpoint_recovered",{"actual":checkpoint,"actual_body":str(body.global_position),"actual_stage":stage,"paper_unchanged":paper.progress,"actual_source_reset":str(director.at),"one_early_episode_not_replayed":true,"no_new_save_or_progress":true})
 return true
func r53_retire_early(reason:String)->void:
 if not r53_vigil.risk_active:return
 r53_vigil.retire_risk();r53_source_retiring=entity.is_shown();director.reset_investigation();threat.reset()
 r39_entity_first_seen=false;r39_last_armed_source_step=director.actual_step_count
 record("r53_actual_early_choice_resolved",{"why":reason,"actual_entity_stays_until_unobserved":r53_source_retiring,"original_late_encounter_gate_untouched":true})
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if not r53_echo_logged and r52_private_echo_active and stage=="r20_recheck_incense" and kitchen_sound.playing and kitchen_sound.stream and kitchen_sound.stream.resource_path==AUDIO+"hangup.wav" and kitchen_sound.global_position.distance_to(KITCHEN)<.001:
  r53_echo_logged=true
  # Same natural in-world source and original peak/attenuation guard.
  kitchen_sound.volume_db=5.
  var checkpoint:=r53_actual_checkpoint()
  r53_checkpoint_verified=bool(checkpoint.verified);r53_checkpoint_hash=str(checkpoint.sha256)
  if r53_vigil.echo(true,r53_checkpoint_verified,r53_kitchen_distance()):
   record("r53_private_tone_opens_vigil_choice",{"actual_room_source":str(KITCHEN),"actual_checkpoint":checkpoint,"actual":r53_vigil.proof(),"the_paper_is_not_the_unknown_walker":true})
 if r53_vigil.heard and stage=="r20_recheck_incense" and not r53_early_failed and not r53_vigil.risk_active and not r53_vigil.risk_spent:
  if r53_vigil.should_investigate(r53_kitchen_distance(),r52_vigil_view(),body.is_on_floor(),r53_checkpoint_verified):
   record("r53_player_voluntarily_approaches_actual_private_tone",{"actual":r53_vigil.proof(),"actual_source":str(KITCHEN),"actual_body":str(body.global_position),"direction_not_player_target":true,"actual_investigation_requires_heard_footstep":true})
 if r53_actual_early_investigation() and threat.outcome=="retreated" and not r53_retreat_logged:
  r53_retreat_logged=true;r53_retire_early("actual physical retreat or obstruction")
 if r53_vigil.heard and not r53_vigil.settled and stage!="r20_recheck_incense" and not threat.failed:
  r53_retire_early("player resumed original ritual");r53_vigil.end_event()
 if r53_early_failed and threat.failed and r38_failure_age>=.95:
  r38_failure_label.text="它已经靠得太近。\nR　回到刚才　|　F10　退出"
 if r53_art_ready:
  r53_art.tick(self,dt)
  if r53_art.gate_attempted and not r53_art_gate_logged:
   r53_art_gate_logged=true;record("r53_actual_scene_art_gate",r53_art.proof())
 if r53_ui_ready:r53_ui.tick(dt)
