extends "res://remake38b/slice.gd"
## Replace the old arbitrary bedside black silhouette with a grounded family
## vigil paper offering. It is NOT the separate unknown moving sound source.
## Always a real prop; one physical local pose changes only after its actual
## normal state can be seen and the entire pose envelope is unobserved.
const PAPER=preload("res://remake39b/paper_figure.gd")
const PAPER_FLOW=preload("res://remake39b/paper_flow.gd")
const BED_OIL=preload("res://remake39b/bedside_oil.gd")
const MOON=preload("res://remake39b/moon_cloud.gd")
var paper=PAPER.new()
var paper_flow=PAPER_FLOW.new()
var bedside_oil=BED_OIL.new()
var moon_cloud=MOON.new()
var moon_ready:=false
var r39b_qa_matched_moon_factor:=-1.
var paper_ready:=false
var paper_lamp_installed:=false
var lamp_validation_age:=0.
var paper_anchor:=Vector3.ZERO
var paper_saved_seen:=false
var paper_saved_progress:=0.
var paper_saved_discovered:=false
var paper_prev_phase:="steady"
var paper_seen_logged:=false
var paper_change_logged:=false
var paper_discovery_logged:=false
var paper_interruption_logged:=false
var paper_last_progress:=0.
var paper_observation_scan:=0.
var paper_readable_count:=0
var r39b_paper_trace:Dictionary={}
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r39b_first_night.cfg")
func restore()->void:
 super.restore()
 # Paper is authored in one fixed real spot, never inherit the old unknown
 # form's lateral-slide flag or its historical first sight as a paper sight.
 restored_form_seen=false;restored_form_changed=false;form_seen=false;form_changed=false
 var path:=portable_r28_path();var f:=ConfigFile.new()
 if not path.is_empty() and f.load(path)==OK:
  paper_saved_seen=bool(f.get_value("r39b_paper","normal_seen",false))
  paper_saved_progress=clampf(float(f.get_value("r39b_paper","actual_pose",0.)),0.,1.) if paper_saved_seen else 0.
  paper_saved_discovered=paper_saved_progress>0. and bool(f.get_value("r39b_paper","discovered",false))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if p.is_empty() or f.load(p)!=OK:return false
 f.set_value("r39b_paper","normal_seen",paper_flow.seen)
 f.set_value("r39b_paper","actual_pose",paper_flow.clock.motion_progress)
 f.set_value("r39b_paper","discovered",paper_flow.clock.object_discovered)
 return f.save(p)==OK
func _ready()->void:
 super._ready()
 if not active:return
 if not is_instance_valid(shadow_form):stop("R39b original supported bedside form unavailable");return
 paper_anchor=shadow_form.global_position
 if paper_anchor.distance_to(Vector3(1.75,.002,2.97))>.025:stop("R39b fixed original bedside anchor changed");return
 if not paper.install(self,shadow_form):stop("R39b actual bamboo and paper fixture installation failed");return
 paper_flow.reset(4057 if qa else int(Time.get_ticks_usec()),reduced_flicker)
 if paper_saved_seen:
  if not paper.restore_pose(paper_saved_progress):stop("R39b saved actual paper pose failed");return
  paper_flow.restore(true,paper_saved_progress,paper_saved_discovered)
 paper_seen_logged=paper_flow.seen;paper_change_logged=paper_flow.clock.motion_progress>0.;paper_discovery_logged=paper_flow.clock.object_discovered;paper_last_progress=paper_flow.clock.motion_progress
 # This handmade real vigil offering is an ordinary visible prop, even at
 # dawn. The separate unknown footsteps and window head remain unresolved.
 if dawn_installed:shadow_form.show();shadow_form.collision_layer=1;shadow_form.collision_mask=0
 paper_lamp_installed=bedside_oil.install(self)
 moon_ready=moon_cloud.install(self,7419 if qa else int(Time.get_ticks_usec()+1637),reduced_flicker)
 if not moon_ready:stop("R39b actual original window light sources unavailable");return
 paper_ready=true
 record("r39b_actual_family_vigil_paper_replaces_old_silhouette",{"actual_paper":paper.proof(),"actual_root":str(paper_anchor),"old_form_collision_unchanged":true,"known_family_vigil_context":true,"unknown_walking_source_is_separate":true,"physical_lamp_candidate":paper_lamp_installed,"actual_ordinary_moon":moon_cloud.proof(),"no_compulsory_theme_text":true})
func actual_entity_hidden()->bool:
 if not paper_ready:return super.actual_entity_hidden()
 # At dawn the actual paper offering stays. Only the separate original
 # apparition may not be observed during the handoff.
 return not (glimpse and is_instance_valid(glimpse.shape) and glimpse.shape.visible)
func begin_actual_dawn(restored_day:bool=false)->bool:
 var ok:=super.begin_actual_dawn(restored_day)
 if ok and paper_ready:
  shadow_form.show();shadow_form.collision_layer=1;shadow_form.collision_mask=0;bedside_oil.extinguish_at_dawn();moon_cloud.restore_base()
  record("r39b_actual_paper_offering_remains_after_dawn",{"actual_root":str(shadow_form.global_position),"paper":paper.proof(),"no_visible_disappearance":true})
 return ok
func form_visible_at(p:Vector3)->bool:
 if paper_ready:return paper.would_be_observed()
 return super.form_visible_at(p)
func form_story_visible(p:Vector3)->bool:
 if paper_ready:return paper.readable_samples()>=2
 return super.form_story_visible(p)
func paper_motion_near_lamp(actual_local_proximity:bool)->bool:
 return actual_local_proximity
func tick_form(dt:float)->void:
 if not paper_ready:return super.tick_form(dt)
 if paper_lamp_installed and not bedside_oil.active and lamp_validation_age<.65:
  lamp_validation_age+=dt
  if bedside_oil.validate_floor():
   record("r39b_actual_bedside_low_wick_supported",{"lamp":bedside_oil.proof(),"actual_lamp_upright_grounded":true,"keeps_real_player_route":true})
  elif lamp_validation_age>=.65:
   record("r39b_actual_bedside_lamp_floor_refused",{"actual_lamp":bedside_oil.proof(),"no_fabricated_flicker_event":true})
 if dawn_installed:
  if bedside_oil.active:bedside_oil.extinguish_at_dawn()
  return
 if moon_ready:moon_cloud.step(dt,reduced_flicker,r39b_qa_matched_moon_factor if qa else -1.)
 var known:bool=verified_photo or stage in ["r19_phone","r20_recheck_incense","r20_end"] or (next_flow and next_flow.message_acknowledged)
 var near_lamp:bool=bedside_oil.active and cam.global_position.distance_to(bedside_oil.source.global_position)<2.55
 near_lamp=paper_motion_near_lamp(near_lamp)
 # Only the loose normal/after read dwell is sampled. Motion safety queries
 # actual whole sweeps on every tick where a pose can move, not a cached view.
 paper_observation_scan-=dt
 if paper_observation_scan<=0.:
  paper_observation_scan=.075;paper_readable_count=paper.readable_samples()
 var readable:bool=paper_readable_count>=2 and cam.global_position.distance_to(paper_anchor)<4.5
 var hidden:=false
 if near_lamp and paper_flow.seen and not paper_flow.clock.motion_consumed:
  hidden=not paper.would_be_observed()
 var safe:bool=shadow_form.global_position.distance_to(paper_anchor)<.004 and shadow_form.collision_layer==1
 var before:float=paper_flow.clock.motion_progress
 var q:Dictionary=paper_flow.step(dt,{"actual_story_known":known,"readable":readable,"whole_sweep_unobserved":hidden,"actual_pose_safe":safe,"actual_lamp_near":near_lamp,"reduced":reduced_flicker})
 if bedside_oil.active:bedside_oil.set_factor(float(q.factor))
 if paper_flow.seen and not paper_seen_logged:
  paper_seen_logged=true;form_seen=true
  record("r39b_actual_normal_paper_witnessed",{"physical":paper.proof(),"actual_readable_samples":paper_readable_count,"actual_prior_family_context":known,"no_claim_human_saw_specific_detail":true});save()
 if str(q.phase)!=paper_prev_phase:
  record("r39b_actual_bedside_low_wick_phase",{"phase":q.phase,"actual_lamp":bedside_oil.proof(),"actual_paper_pose":paper.progress,"actual_whole_unobserved":hidden,"same_clue_low_flicker":reduced_flicker})
  paper_prev_phase=str(q.phase)
 if float(q.motion_delta)>0.:
  if not hidden or not safe or not paper.set_pose(float(q.motion_progress)):
   paper_flow.refuse_pose(before)
   record("r39b_actual_pose_change_refused_physical_or_visibility",{"actual_paper":paper.proof(),"actual_pose_unchanged":paper.progress,"whole_unobserved":hidden,"physical_anchor_safe":safe})
  else:
   paper_last_progress=paper.progress;form_changed=paper.progress>0.
   if not paper_change_logged:
    paper_change_logged=true;record("r39b_actual_paper_pose_begins_while_unobserved",{"actual_paper":paper.proof(),"actual_native_camera":str(cam.global_position),"actual_wick_light":bedside_oil.proof(),"actual_independent_moon":moon_cloud.proof(),"whole_sweep_hidden":hidden,"actual_root_fixed":true,"not_a_moving_enemy":true})
   if paper_flow.clock.motion_consumed:record("r39b_actual_paper_pose_settles",{"actual_paper":paper.proof(),"root_unchanged":true});save()
 if paper_flow.clock.motion_interrupted and paper.progress>0. and not paper_interruption_logged:
  paper_interruption_logged=true;record("r39b_actual_paper_partial_pose_stopped_on_reobservation",{"physical":paper.proof(),"actual_progress":paper.progress,"no_snap_to_end":true});save()
 if paper_flow.clock.object_discovered and not paper_discovery_logged:
  paper_discovery_logged=true;form_reseen=true
  record("r39b_actual_player_reobserves_changed_paper_pose",{"actual_paper":paper.proof(),"visible_samples":paper_readable_count,"actual_lamp_restored":bedside_oil.proof(),"normal_baseline_witnessed":paper_flow.seen,"no_forced_camera_or_explanation":true});save()
 r39b_paper_trace={"paper":paper.proof(),"progress":paper.progress,"flow":paper_flow.proof(),"lamp":bedside_oil.proof(),"moon":moon_cloud.proof(),"actual_lamp_active":bedside_oil.active,"actual_sweep_unobserved":hidden,"actual_readable_samples":paper_readable_count,"actual_light_phase":q.phase,"root_position":str(shadow_form.global_position),"actual_root_fixed":safe,"reduced_flicker":reduced_flicker}
