extends "entry_audible.gd"
## Original prefetch loaders, resources, references, original west-door
## handoff and eventual visual quality unchanged. The actual dawn pool is
## already gated by upstream prefetch_ready: defer both early unused queues.
var r76b_prefetch_released:=false
var r76b_prefetch_release_frame:=-1
var r76b_prefetch_release_stage:=""
func poll_prefetch()->bool:
 if not r76b_prefetch_released:
  # Real original re-lit memorial or genuine restored later state. Explicit
  # already-running/pending real VHS safety, never abort an in-flight request.
  if stage!="r20_end" and not dawn_installed and not day_enabled and not pending_play and not prefetch_inflight and prefetch_index==0:return false
  r76b_prefetch_released=true
  r76b_prefetch_release_frame=Engine.get_physics_frames()
  r76b_prefetch_release_stage=stage
 return super.poll_prefetch()
func _physics_process(dt:float)->void:
 var before:=r76b_prefetch_released
 super._physics_process(dt)
 if active and not before and r76b_prefetch_released:
  record("r76b_actual_later_asset_prefetch_released",{"stage":r76b_prefetch_release_stage,"physics_frame":r76b_prefetch_release_frame,"original_queue_length":EARLY_RESOURCES.size(),"original_dawn_queue_length":dawn_prefetch.paths.size(),"no_async_cancel_or_renderer_change":true})
func r76b_budget_proof()->Dictionary:
 var cache:Dictionary={}
 for p in EARLY_RESOURCES:cache[p]=ResourceLoader.has_cached(p)
 for p in dawn_prefetch.paths:cache[p]=ResourceLoader.has_cached(p)
 var west:=r60_doors.west as MeshInstance3D
 var hit:Dictionary={}
 var door_ok:=false
 if is_instance_valid(west) and is_instance_valid(body):
  var q:=PhysicsRayQueryParameters3D.create(Vector3(-3.50,1.08,.04),Vector3(-4.45,1.08,.04),1,[body.get_rid()])
  hit=body.get_world_3d().direct_space_state.intersect_ray(q)
  var collider=hit.get("collider")
  door_ok=is_instance_valid(collider) and (west.is_ancestor_of(collider) or collider==west.get_parent())
 var trees:Array=r53_art.window_depth.proof().get("actual_grounded_candidates",[]) if r53_art and r53_art.window_depth else []
 var good_trees:=0
 for candidate in trees:
  if candidate.get("installed",false):good_trees+=1
 var far_window:=bool(r68_art.window_art.proof().get("installed",false)) if r68_art and r68_art.window_art else false
 return {"stage":stage,"actual_deferred":not r76b_prefetch_released,"actual_release_frame":r76b_prefetch_release_frame,"actual_release_stage":r76b_prefetch_release_stage,"actual_prefetch_index":prefetch_index,"actual_prefetch_refs":prefetch_refs.size(),"actual_prefetch_ready":prefetch_ready,"actual_prefetch_inflight":prefetch_inflight,"actual_dawn_index":dawn_prefetch.index,"actual_dawn_refs":dawn_prefetch.refs.size(),"actual_dawn_inflight":dawn_prefetch.inflight,"actual_dawn_scene_installed":scene_assets_installed,"actual_dawn_outside_instance":is_instance_valid(day_world.outside),"actual_original_dawn_hinge_instance":is_instance_valid(day_world.hinge),"actual_existing_night_west_collider_ray":door_ok,"actual_west_hit_point":str(hit.get("position",Vector3.INF)),"actual_west_hit_collider":str(hit.get("collider","")),"actual_night_door_proof":r60_doors.proof(),"actual_grounded_night_trees":good_trees,"actual_r68_far_window":far_window,"actual_window_layer":bool(cam.cull_mask&(1<<16)),"actual_resource_cache_without_loading":cache}
