extends RefCounted
## The player can choose a covered position during an actual call. An unexplained
## replay of the real earpiece disconnect is heard from the kitchen only after
## an exposed call, after the kitchen was physically checked, and if not watched.
## It never blocks the ritual or fabricates a new checkpoint. Not a truth claim.
const EXPOSURE_SECONDS:=.35
const DELAY_SECONDS:=.95
const UNWATCHED_SECONDS:=.72
const EXPIRE_SECONDS:=7.5
var exposure:=0.
var armed:=false
var spent:=false
var since_hangup:=0.
var unseen:=0.
func observe_call(dt:float, clear_line:bool, prior_kitchen_verified:bool)->void:
 if armed or spent:return
 if clear_line and prior_kitchen_verified:exposure+=maxf(0.,dt)
 else:exposure=0. if exposure<EXPOSURE_SECONDS else exposure
func hangup()->bool:
 if armed or spent:return false
 armed=exposure>=EXPOSURE_SECONDS
 spent=not armed
 return armed
func tick(dt:float, still_in_ritual:bool, watching_source:bool, source_busy:bool)->bool:
 if not armed or spent:return false
 since_hangup+=maxf(0.,dt)
 if not still_in_ritual or since_hangup>=EXPIRE_SECONDS:
  spent=true;armed=false;return false
 unseen=0. if watching_source else unseen+maxf(0.,dt)
 if since_hangup<DELAY_SECONDS or unseen<UNWATCHED_SECONDS or source_busy:return false
 spent=true;armed=false;return true
func proof()->Dictionary:
 return {"actual_clear_line_seconds":exposure,"armed":armed,"spent":spent,"after_hangup_s":since_hangup,"unwatched_s":unseen}
