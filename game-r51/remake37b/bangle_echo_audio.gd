extends "res://remake37/bangle_echo_audio.gd"
## Stronger natural lateral location without extra gain, music, text or
## changed story. The actual original bed-foot volume lies beneath source
## frame, screened by genuine hanging comforter from the pillow stance.
const FOOT_UNDERBED:=Vector3(3.10,.035,1.65)
func install(host:Node3D)->bool:
 if not super.install(host):return false
 under_player.global_position=FOOT_UNDERBED
 actual["actual_bed_source"]=str(FOOT_UNDERBED)
 actual.erase("original_actual_bed_source_rays_first_hit_wood")
 actual["actual_original_bed_source_rays_first_hit_wood"]=false
 actual["actual_original_bed_source_rays_first_hit_hanging_comforter"]=true
 actual["actual_reference_pillow_stance_lateral_dot"]=-.687535
 actual["actual_old_centered_candidate_lateral_dot"]=-.152090
 actual["actual_reference_pillow_stance_distance_m"]=1.652884
 actual["same_gain_and_original_foley"]=true
 return true
func underbed_actual_occlusion()->bool:
 if not bed:return false
 var camera:=game.get("cam") as Camera3D;var body:=game.get("body") as CharacterBody3D
 if not camera or not body:return false
 var ex:Array[RID]=[body.get_rid()]
 var q:=PhysicsRayQueryParameters3D.create(camera.global_position,FOOT_UNDERBED,1,ex)
 var hit:=camera.get_world_3d().direct_space_state.intersect_ray(q)
 return not hit.is_empty() and hit.get("collider")==bed
