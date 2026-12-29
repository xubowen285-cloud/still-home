extends RefCounted
## R52 one fixed local reflection candidate. The actual original low oil wick
## already lights a stone patch; its reflected light must not be an unexplained
## player's face fill. This is one local Lambertian approximation, not GI.
## No global exposure, room material, orientation, paper pose or player changes.
const PATCH:=Vector3(1.50,.035,2.40)
const SOURCE:=Vector3(.95,.12,2.50)
const AIM:=Vector3(1.61,.80,2.06)
const HEAD_WITNESS:=Vector3(1.61908675,.85464949,2.04522490)
const HAND_WITNESS:=Vector3(1.778336,.620558,2.066994)
const BASE_ENERGY:=.075
var game:Node3D
var lamp
var source:OmniLight3D
var bounce:SpotLight3D
var enabled:=true
var validated:=false
var attempted:=false
var actual_report:Dictionary={}
func install(host:Node3D)->bool:
 if game or not is_instance_valid(host):return false
 game=host
 lamp=game.get("bedside_oil")
 if not lamp:
  actual_report["refusal"]="original bedside lamp not installed"
  return false
 # Dawn restoration may not have a lit bedside lamp. Leave scene unchanged.
 if bool(game.get("dawn_installed")):
  actual_report["inactive_at_dawn"]=true
  return true
 if not is_instance_valid(lamp.source) or not is_instance_valid(lamp.blocker):
  actual_report["refusal"]="original real wick or floor footprint unavailable"
  return false
 source=lamp.source
 if source.global_position.distance_to(SOURCE)>.025:
  actual_report["refusal"]="unexpected original wick placement"
  return false
 bounce=SpotLight3D.new();bounce.name="R52_ActualOilLitStoneDiffuseReflection"
 game.add_child(bounce);bounce.global_position=PATCH;bounce.look_at(AIM,Vector3.UP)
 bounce.light_color=Color(.96,.74,.51);bounce.light_energy=0.;bounce.light_specular=0.;bounce.light_size=.18
 bounce.spot_range=1.42;bounce.spot_angle=38.;bounce.spot_attenuation=1.4;bounce.spot_angle_attenuation=1.
 bounce.shadow_enabled=true
 # Existing ordinary opaque geometry only. No glass/exterior/light-receiver
 # tricks, paper is outside the upward beam; no dedicated actor/camera layer.
 bounce.light_cull_mask=1;bounce.hide()
 actual_report={"scope":"local true source-coupled approximate stone reflection; render and visual inspection pending","actual_wick":source.global_position,"actual_patch":PATCH,"fixed_aim":AIM,"candidate_energy":BASE_ENERGY,"cone_degrees":38.,"range_m":1.42,"gaze_hint_only":AIM,"night_no_camera_drive":true,"no_global_exposure_change":true,"no_new_asset":true,"source_distance_proven_m":.565,"candidate_head_distance_m":.901,"candidate_actual_skin_point_distance_m":.729}
 return true
func patch_clear()->bool:
 var body:=game.get("body") as CharacterBody3D
 if not body or not is_instance_valid(lamp.blocker):return false
 var space:=body.get_world_3d().direct_space_state
 var excludes:Array[RID]=[body.get_rid(),lamp.blocker.get_rid()]
 # A real floor, not the paper body, exists at the origin and four neighbors.
 for offset in [Vector3.ZERO,Vector3(.045,0,0),Vector3(-.045,0,0),Vector3(0,0,.045),Vector3(0,0,-.045)]:
  var p:Vector3=PATCH+Vector3(offset)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.10,p-Vector3.UP*.12,1,excludes))
  if hit.is_empty() or absf(Vector3(hit.position).y)>.018 or Vector3(hit.normal).y<.85:return false
 var direct:=space.intersect_ray(PhysicsRayQueryParameters3D.create(source.global_position,PATCH,1,excludes))
 if not direct.is_empty():return false
 # Room/furniture must not obstruct this fixed source-to-candidate-side
 # path. Actor own skin/self-shadow remains a real GPU/optical effect.
 for target in [HEAD_WITNESS,HAND_WITNESS]:
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(PATCH,target,1,excludes))
  if not hit.is_empty() and Vector3(hit.position).distance_to(target)>.025:return false
 actual_report["actual_five_stone_support_rays"]=true
 actual_report["actual_wick_to_patch_clear"]=true
 actual_report["actual_patch_to_signed_head_hand_static_clear"]=true
 return true
func set_enabled(value:bool)->void:
 enabled=value
 if not enabled and is_instance_valid(bounce):bounce.light_energy=0.;bounce.hide()
func tick(host:Node3D,dt:float)->void:
 if host!=game or not is_instance_valid(bounce) or not is_instance_valid(source):return
 if not enabled or bool(game.get("dawn_installed")) or not lamp.active or not source.is_visible_in_tree() or source.light_energy<=0.:
  bounce.light_energy=0.;bounce.hide()
  return
 if not attempted:
  attempted=true;validated=patch_clear()
  actual_report["actual_physical_gate"]=validated
  if not validated:actual_report["refusal"]="actual supported stone/source path unavailable; original lighting retained"
 if not validated:return
 # Same actual wick (including the existing reduced-flicker option), no
 # independent flashing clock, no motion/identity/player detection trigger.
 var target:=BASE_ENERGY*clampf(source.light_energy/.28,0.,1.2)
 bounce.light_energy=move_toward(bounce.light_energy,target,clampf(dt,0.,.05)*.65)
 bounce.visible=bounce.light_energy>.0001
 actual_report["actual_wick_energy"]=source.light_energy
 actual_report["actual_bounce_energy"]=bounce.light_energy
 actual_report["actual_bounce_enabled"]=bounce.visible
func proof()->Dictionary:return actual_report.duplicate(true)
