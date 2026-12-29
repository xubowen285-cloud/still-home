extends RefCounted
## A low-frequency, soft single-window practical flame director. This logic never
## moves geometry itself: callers provide actual prior observation, full swept
## visibility and support safety; actual prop application is independent.
## Ordinary pulses can happen without any event. Each narrative anomaly is
## independently consumed once, including interrupted partial object motion.
const DOWN:=.48
const HOLD:=.86
const UP:=.74
const MOVE:=.38
const NORMAL_FLOOR:=.29
const SOFT_FLOOR:=.84
var rng:=RandomNumberGenerator.new()
var time:=0.
var phase:="steady"
var phase_time:=0.
var wait_left:=0.
var dip_count:=0
var dip_kind:="none"
var motion_progress:=0.
var motion_consumed:=false
var motion_interrupted:=false
var object_discovered:=false
var object_events:=0
var head_events:=0
var head_active:=false
var head_visible:=false
var accessibility_mix:=0.
var last_period_active:=false
func reset(seed_value:int)->void:
 rng.seed=seed_value;time=0.;phase="steady";phase_time=0.;wait_left=rng.randf_range(2.8,5.0)
 dip_count=0;dip_kind="none";motion_progress=0.;motion_consumed=false;motion_interrupted=false;object_discovered=false;object_events=0;head_events=0;head_active=false;head_visible=false;accessibility_mix=0.;last_period_active=false
func smooth(x:float)->float:
 var t:=clampf(x,0.,1.)
 return t*t*(3.-2.*t)
func next_interval()->float:return rng.randf_range(7.1,13.9)
func step(delta:float,c:Dictionary)->Dictionary:
 # No fast-forwarding events across stalled frames. Display light evolves with
 # game physics delta, capped to avoid a one-frame jump after long suspension.
 var dt:=clampf(delta,0.,.05)
 time+=dt;phase_time+=dt
 var want_soft:=1. if bool(c.get("reduced_flicker",false)) else 0.
 accessibility_mix=move_toward(accessibility_mix,want_soft,dt*3.)
 var floor_factor:=lerpf(NORMAL_FLOOR,SOFT_FLOOR,accessibility_mix)
 var normal:=1.+.035*sin(time*TAU*.31)+.021*sin(time*TAU*.63+.83)+.012*sin(time*TAU*.17+1.91)
 normal=lerpf(normal,1.,accessibility_mix*.8)
 var movement_delta:=0.
 var near:=bool(c.get("near_lamp",false))
 var requested:=str(c.get("event_kind","none"))
 var source_eligible:=requested in ["object","head"] and near
 if phase=="steady":
  if object_events>0 and not object_discovered and bool(c.get("observed_after",false)):
   object_discovered=true
  if source_eligible:
   # Only eligible proximity spends randomized waiting time. No ritual forced
   # pause, no event before the normal family object has been presented.
   wait_left-=dt
   if wait_left<=0.:
    phase="fade";phase_time=0.;dip_count+=1;dip_kind=requested
    head_active=false
 elif phase=="fade" and phase_time>=DOWN:
  phase="dim";phase_time=0.
 elif phase=="dim":
  if dip_kind=="object" and not motion_consumed and not motion_interrupted and requested=="object":
   var eligible:=near and bool(c.get("observed_before",false)) and bool(c.get("swept_unseen",false)) and bool(c.get("motion_safe",false))
   if eligible and HOLD-phase_time>=.10:
    var prev:=motion_progress
    motion_progress=minf(1.,motion_progress+dt/MOVE);movement_delta=motion_progress-prev
    if prev==0. and movement_delta>0.:object_events+=1
    if motion_progress>=1.:motion_consumed=true
   elif motion_progress>0.:
    motion_interrupted=true;motion_consumed=true
  elif dip_kind=="head" and head_events==0 and requested=="head" and near and bool(c.get("head_clear",false)) and phase_time<=.20:
   head_events+=1;head_active=true
  if phase_time>=HOLD:
   # Preserve partial motion physically where witnessed; never snap to end.
   if dip_kind=="object" and motion_progress>0.:motion_consumed=true
   phase="recover";phase_time=0.;head_active=false
 elif phase=="recover" and phase_time>=UP:
  phase="steady";phase_time=0.;dip_kind="none";wait_left=next_interval()
 var factor:=normal
 match phase:
  "fade":factor=lerpf(normal,floor_factor,smooth(phase_time/DOWN))
  "dim":factor=floor_factor
  "recover":factor=lerpf(floor_factor,normal,smooth(phase_time/UP))
 # The brief physically placed head is separate from the object-change event.
 # It can be missed, never occupies the screen, and does not reappear in every
 # pulse. Its node/lighting is controlled by the actual world adapter.
 head_visible=head_active and phase=="dim" and phase_time>.12 and phase_time<.68
 return {"factor":factor,"phase":phase,"motion_delta":movement_delta,"motion_progress":motion_progress,"head_visible":head_visible}
func status()->Dictionary:
 return {"phase":phase,"dip_count":dip_count,"object_events":object_events,"object_discovered":object_discovered,"motion_progress":motion_progress,"interrupted":motion_interrupted,"head_events":head_events,"head_visible":head_visible,"reduced_mix":accessibility_mix}
