extends RefCounted
## Private exposed call -> actual echoed handset -> player may choose to look,
## retreat, or keep watch. Existing paper and real acoustic investigation are
## separate phenomena. Never supply an entity with a live player coordinate.
const APPROACH_M:=.35
const PAPER_RANGE:=4.40
var heard:=false
var settled:=false
var checkpoint_valid:=false
var distance_at_echo:=0.
var paper_armed:=false
var paper_start_pending:=false
var risk_active:=false
var risk_spent:=false
func echo(actual_spatial_original_tone:bool,verified_save:bool,kitchen_distance:float)->bool:
 if heard or settled or not actual_spatial_original_tone or not verified_save or not is_finite(kitchen_distance):return false
 heard=true;checkpoint_valid=true;distance_at_echo=kitchen_distance;return true
func paper_window(baseline:bool,whole_unobserved:bool,lamp_supported:bool,anchor_safe:bool,distance:float,progress:float)->bool:
 if not heard or settled or not baseline or not lamp_supported or not anchor_safe or distance>PAPER_RANGE:return false
 if paper_armed:return true
 if not whole_unobserved or progress>0.:return false
 paper_armed=true;paper_start_pending=true;return true
func take_paper_start()->bool:
 if not paper_start_pending:return false
 paper_start_pending=false;return true
func should_investigate(distance:float,looking_at_real_source:bool,on_floor:bool,verified_save:bool)->bool:
 if not heard or settled or risk_spent or not verified_save or not on_floor:return false
 if risk_active:return true
 if not looking_at_real_source or distance_at_echo-distance<APPROACH_M:return false
 risk_active=true;return true
func retire_risk()->void:
 risk_active=false;risk_spent=true
func end_event()->void:
 settled=true;retire_risk();paper_start_pending=false
func proof()->Dictionary:
 return {"heard_actual_private_tone":heard,"same_actual_checkpoint_valid":checkpoint_valid,"distance_at_echo_m":distance_at_echo,"paper_armed":paper_armed,"physical_investigation_chosen":risk_active,"episode_finished":settled,"no_paper_identity_or_forced_player_action":true}
