extends RefCounted
## An optional previously established object changes only while fully out of
## view and supported by its original surface; progress never leaps in view.
const WAIT:=.25
const DURATION:=.72
var armed:=false
var started:=false
var complete:=false
var discovered:=false
var progress:=0.
var hidden_age:=0.
var seen_age:=0.
func arm(baseline:bool,tone:bool,verified:bool)->bool:
 if armed or complete or not baseline or not tone or not verified:return false
 armed=true;return true
func tick(dt:float,visible:bool,supported:bool)->void:
 if complete:
  seen_age=seen_age+dt if visible else 0.
  if seen_age>=.18:discovered=true
  return
 if not armed:return
 if visible or not supported:
  hidden_age=0.;return
 hidden_age+=dt
 if not started and hidden_age<WAIT:return
 if not started:started=true
 progress=minf(1.,progress+maxf(0.,dt)/DURATION)
 complete=progress>=1.
func restore(saved:bool)->void:
 if saved:armed=true;started=true;complete=true;progress=1.
