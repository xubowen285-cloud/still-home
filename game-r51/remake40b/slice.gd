extends "res://remake40/slice.gd"
## Only repairs the actual R40 observed missed-episode failure. Actual contact
## danger still gets blocked by the door; presentation may stay eligible only
## for the current genuine nearby investigation and never a stale sound.
const R40B_PRESENT=preload("res://remake40b/manifestation_gate.gd")
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r40b_first_night.cfg")
func _ready()->void:
 manifestation=R40B_PRESENT.new()
 super._ready()
func r39_record_visual(dt:float)->void:
 var near_evidence:Dictionary=director.last_investigative_step
 var memory=director.investigation
 var near_seq:=int(near_evidence.get("actual_source_step",0))
 var heard_seq:=int(near_evidence.get("actual_stimulus_sequence",0))
 var actual_step:Dictionary=near_evidence.get("source_step",{})
 var distance:float=director.distance_to_player(self,director.at)
 var recent:bool=not threat.failed and not dawn_installed and director.investigation_allowed(self) and memory.phase in ["investigate","search"] and near_seq>0 and heard_seq>0 and heard_seq==memory.accepted_sequence and not bool(actual_step.get("visible_at_emit",true)) and distance<=2.10
 manifestation.set_recent_search(recent,near_seq if recent else 0)
 super.r39_record_visual(dt)
