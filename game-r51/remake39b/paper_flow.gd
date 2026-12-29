extends RefCounted
## The physical funerary prop is present from the start. A read baseline and
## rare genuine practical-light dim window make ONE local anomaly possible;
## no observation means no known comparison, no forced player attention.
const FLAME=preload("res://remake31/flame_event_clock.gd")
var clock=FLAME.new()
var seen:=false
var seen_dwell:=0.
var hidden_dwell:=0.
var after_dwell:=0.
func reset(seed_value:int,reduced:bool)->void:
 clock.reset(seed_value);clock.accessibility_mix=1. if reduced else 0.;seen=false;seen_dwell=0.;hidden_dwell=0.;after_dwell=0.
func restore(normal_seen:bool,progress:float,discovery:bool)->void:
 seen=normal_seen;seen_dwell=.24 if seen else 0.;hidden_dwell=0.;after_dwell=0.
 clock.motion_progress=clampf(progress,0.,1.) if seen else 0.
 if clock.motion_progress>0.:
  clock.motion_consumed=true;clock.object_events=1;clock.object_discovered=discovery
func refuse_pose(previous:float)->void:
 clock.motion_progress=clampf(previous,0.,1.);clock.motion_consumed=true;clock.motion_interrupted=true
 if previous<=0.:clock.object_discovered=false;clock.object_events=0
func step(dt:float,c:Dictionary)->Dictionary:
 var q:=clampf(dt,0.,.05)
 var known:=bool(c.get("actual_story_known",false))
 var readable:=bool(c.get("readable",false))
 var hidden:=bool(c.get("whole_sweep_unobserved",false))
 if not seen:
  seen_dwell=seen_dwell+q if known and readable and clock.motion_progress==0. else 0.
  if seen_dwell>=.24:seen=true
 hidden_dwell=hidden_dwell+q if seen and hidden else 0.
 after_dwell=after_dwell+q if seen and readable and clock.motion_progress>0. and clock.phase=="steady" else 0.
 return clock.step(q,{"near_lamp":bool(c.get("actual_lamp_near",false)),"event_kind":"object" if known and seen else "none","observed_before":seen,"swept_unseen":hidden and hidden_dwell>=.25,"motion_safe":bool(c.get("actual_pose_safe",false)),"observed_after":after_dwell>=.18,"head_clear":false,"reduced_flicker":bool(c.get("reduced",false))})
func proof()->Dictionary:
 return {"normal_seen":seen,"actual_normal_dwell_s":seen_dwell,"whole_unobserved_dwell_s":hidden_dwell,"actual_changed_visible_dwell_s":after_dwell,"actual_clock":clock.status(),"no_automatic_explanation_or_enemy":true}
