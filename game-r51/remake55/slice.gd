extends "res://remake54/slice.gd"
const R55_FILE:="r55_first_night.cfg"
const HEARING55=preload("res://remake55/vigil_hearing.gd")
var r55_acoustic
func _init()->void:
 super._init()
 r55_acoustic=HEARING55.new();r53_vigil=r55_acoustic;r51_tx.target_filename=R55_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R55_FILE) or d.dir_exists(R55_FILE):return ""
 return safe.path_join("userdata").path_join(R55_FILE)
func r53_actual_early_investigation()->bool:
 # This opens only the original listener's opportunity to actually model a
 # freshly emitted real footstep. It is not a capture/camera predicate.
 return r55_acoustic!=null and r55_acoustic.listening_window() and r53_checkpoint_verified and stage=="r20_recheck_incense" and not dawn_installed
func _physics_process(dt:float)->void:
 var previous:=0
 if r39_ready:previous=director.investigation.accepted_sequence
 super._physics_process(dt)
 if not active or not r39_ready or not r53_actual_early_investigation():return
 var accepted:int=director.investigation.accepted_sequence
 if accepted<=previous:return
 var actual:Dictionary=r39_last_stimulus
 var heard_point:Vector3=director.investigation.heard_position
 if r55_acoustic.activate_from_actual_hearing(actual,accepted,heard_point):
  record("r55_actual_heard_step_arms_investigation",{"accepted_sequence":accepted,"actual_old_sequence":previous,"actual_listener_snapshot":actual.duplicate(true),"actual_last_heard_point":str(heard_point),"actual_source":str(director.at),"actual_player_looking_at_kitchen":r52_vigil_view(),"actual_checkpoint":r53_actual_checkpoint(),"actual":r55_acoustic.proof(),"no_view_or_distance_only_trigger":true,"no_live_player_target":true})
