extends "res://remake53/vigil_director.gd"
## Do not convert looking or approaching into certain danger. Reuse the
## original actual hearing model's accepted snapshot; never live coordinates.
var accepted_sound_sequence:=0
var accepted_footpoint:=Vector3.ZERO
func should_investigate(_distance:float,_looking_at_source:bool,_on_floor:bool,_verified_save:bool)->bool:return false
func activate_from_actual_hearing(evidence:Dictionary,accepted:int,actual_memory_position:Vector3)->bool:
 if not heard or not checkpoint_valid or settled or risk_active or risk_spent:return false
 if accepted<=0 or int(evidence.get("sequence",0))!=accepted:return false
 if not bool(evidence.get("real_player_step",false)) or not bool(evidence.get("audio_played",false)) or not bool(evidence.get("actual_audible",false)) or not bool(evidence.get("actual_occlusion_clear",false)):return false
 var actual:Variant=evidence.get("position")
 if not actual is Vector3 or not actual.is_finite() or not actual_memory_position.is_finite() or actual.distance_to(actual_memory_position)>.0001:return false
 accepted_sound_sequence=accepted;accepted_footpoint=actual_memory_position;risk_active=true;return true
func listening_window()->bool:return heard and checkpoint_valid and not settled and not risk_spent
func proof()->Dictionary:
 var d:=super.proof();d.merge({"actual_sound_only_opening":true,"actual_accepted_sequence":accepted_sound_sequence,"actual_accepted_footpoint":str(accepted_footpoint),"actual_listening_window":listening_window(),"live_player_tracking":false});return d
