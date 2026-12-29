extends RefCounted
## The actual in-world tape has a continuous timebase; expensive original
## 3D pose/viewport updates are requested only for visible 25fps tape frames.
## Hidden playback still advances, so a turn back does not replay stale time.
const RATE:=25.
const END:=19.50
var seconds:=0.
var playing:=false
var reversing:=false
var last_frame:=-1
var was_visible:=false
var visible_requests:=0
var hidden_ticks:=0
var all_ticks:=0
var gesture_visible_seconds:=0.
var second_hand_visible_seconds:=0.
var ending_visible_seconds:=0.
func insert()->void:
 seconds=0.;playing=true;reversing=false;last_frame=-1;was_visible=false
func toggle()->void:
 if seconds>=END:
  seconds=0.;last_frame=-1;playing=true;reversing=false
 else:playing=not playing;reversing=false
func rewind(active:bool)->void:
 reversing=active
 if active:playing=true
func advance(dt:float,visible:bool,meaningful:bool=true)->Dictionary:
 dt=maxf(dt,0.);all_ticks+=1
 if playing:
  seconds=clampf(seconds+dt*(-3.25 if reversing else 1.),0.,END)
  if seconds>=END and not reversing:playing=false
 if visible:
  if meaningful and playing and not reversing:
   if seconds>=3.78 and seconds<=6.10:gesture_visible_seconds+=dt
   if seconds>=13.48 and seconds<=16.40:second_hand_visible_seconds+=dt
   if seconds>=17.83 and seconds<=19.42:ending_visible_seconds+=dt
 else:hidden_ticks+=1
 var frame:=int(floor(seconds*RATE+.00001))
 var request:=visible and (frame!=last_frame or not was_visible)
 if request:
  last_frame=frame;visible_requests+=1
 was_visible=visible
 return {"request":request,"frame":frame,"tape_time":float(frame)/RATE,"actual_seconds":seconds,"visible":visible,"playing":playing,"reversing":reversing}
func evidence()->Dictionary:
 return {"gesture_visible_s":gesture_visible_seconds,"second_hand_visible_s":second_hand_visible_seconds,"ending_visible_s":ending_visible_seconds,"actual_requested_viewport_frames":visible_requests,"hidden_ticks_no_request":hidden_ticks,"all_native_ticks":all_ticks,"playhead_s":seconds,"gesture_observed":gesture_visible_seconds>=.65,"second_hand_observed":second_hand_visible_seconds>=.65,"ending_observed":ending_visible_seconds>=.35}
