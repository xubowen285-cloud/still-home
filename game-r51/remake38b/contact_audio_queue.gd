extends RefCounted
## A genuine completed prop action may produce an optional sound after a
## short audio gap. Moving the camera is not a reversal of that action.
const QUIET:=.22
const LIMIT:=1.8
var pending:=false
var accepted:Dictionary={}
var ready:Dictionary={}
var quiet_for:=0.
var age:=0.
var refusal:=""
func accept(actual_touch:bool,metrics:Dictionary)->bool:
 if not actual_touch or pending or not ready.is_empty():return false
 accepted=metrics.duplicate(true);pending=true;quiet_for=0.;age=0.;refusal="";return true
func step(dt:float,quiet:bool,player_still_in_physical_range:bool,actual_prop_unchanged:bool)->void:
 if not pending:return
 var step_dt:=clampf(dt,0.,.05);age+=step_dt
 if not player_still_in_physical_range or not actual_prop_unchanged or age>LIMIT:
  refusal="out_of_reach" if not player_still_in_physical_range else "changed_prop" if not actual_prop_unchanged else "no_actual_quiet_gap";pending=false;accepted={};return
 quiet_for=quiet_for+step_dt if quiet else 0.
 if quiet_for>=QUIET:
  ready=accepted;accepted={};pending=false
func take()->Dictionary:
 var result:=ready;ready={};return result
func cancel()->void:
 pending=false;accepted={};ready={};quiet_for=0.;age=0.;refusal="cancelled"
