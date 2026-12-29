extends "res://remake25/slice.gd"
## R26 composition: threshold_warm selected from actual two-grade native
## visual study. Full normal native game routes still required.
const R26_SAVE:="r26_first_watch.cfg"
const ART=preload("res://remake26/art_layers.gd")
const SHOES=preload("res://remake26/bedside_shoes.gd")
const PLACEMENT=preload("res://remake26/window_form_placement.gd")
const R26_GRADE:="threshold_warm"
var art=ART.new()
var shoes=SHOES.new()
var placement=PLACEMENT.new()
var r26_trace_state:Dictionary={}
var r26_actual_form_capsule:CollisionShape3D
func portable_r26_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join(R26_SAVE)
func _ready()->void:
 super._ready()
 if not active:return
 save_path=portable_r26_path()
 if save_path.is_empty():stop("R26 requires portable game directory");return
 if not placement.apply(self):stop("R26 actual window form placement failed");return
 for n in shadow_form.get_children():
  if n is CollisionShape3D:r26_actual_form_capsule=n as CollisionShape3D
 if not r26_actual_form_capsule or not r26_actual_form_capsule.shape is CapsuleShape3D:stop("R26 actual form collider missing");return
 if not shoes.apply(self):stop("R26 original real bedside shoes failed");return
 if not art.install(self) or not art.set_grade(self,R26_GRADE):stop("R26 native art layer gate failed");return
 record("r26_actual_art_and_window_form_installed",{"placement":placement.actual_report,"ordinary_shoes":shoes.actual_report,"art":art.actual_report,"grade":R26_GRADE,"no_extra_unreal_occluding_wall":true})
 print("R26 game root save ",save_path)
func restore()->void:
 var path:=portable_r26_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)==OK:
  var s:=str(f.get_value("progress","stage","r19_memorial"))
  if s in ["r19_memorial","r19_phone","r20_recheck_incense","r20_end"]:
   restored=true;stage=s
   restored_lights_out=bool(f.get_value("r22","lights_out",false))
   restored_form_seen=bool(f.get_value("r22","form_seen",false))
   restored_form_changed=bool(f.get_value("r22","form_changed",false))
func save()->bool:
 if qa:return true
 var path:=portable_r26_path()
 if path.is_empty():say("保存失败，请确认游戏目录可写。",6.);return false
 var stable:=stage
 if stable in ["r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen"]:stable="r19_memorial"
 elif stable=="r19_call":stable="r19_phone"
 var f:=ConfigFile.new();f.set_value("progress","stage",stable)
 f.set_value("r22","lights_out",lights_out);f.set_value("r22","form_seen",form_seen);f.set_value("r22","form_changed",form_changed)
 if f.save(path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true
func actual_form_shape_clear(candidate:Vector3)->bool:
 if not r26_actual_form_capsule:return false
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=r26_actual_form_capsule.shape
 query.transform=Transform3D(Basis.IDENTITY,candidate+r26_actual_form_capsule.position)
 query.collision_mask=1;query.collide_with_areas=false;query.collide_with_bodies=true;query.margin=.001
 var exceptions:Array[RID]=[shadow_form.get_rid()];query.exclude=exceptions
 return body.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func tick_form(dt:float)->void:
 if not shadow_form or placement.actual_report.is_empty():return
 var pos:=shadow_form.global_position
 var visible:=form_visible_at(pos)
 if lights_out and form_story_visible(pos) and not form_seen:
  form_seen=true;form_out_time=0.
  record("r22_player_observes_moonlit_unknown_form",{"actual_form_position":[pos.x,pos.y,pos.z],"camera_rear_relative_to_form":shadow_form.global_basis.z.dot((cam.global_position-pos).normalized())<-.25,"actual_player_camera":[cam.global_position.x,cam.global_position.y,cam.global_position.z],"actual_overhead_energy":warm_lamp.light_energy,"r26_true_window_placement":true})
 if form_seen and lights_out and form_story_visible(pos) and form_changed and not form_reseen:
  form_reseen=true
  record("r22_player_reobserves_changed_unknown_form",{"actual_form_position":[pos.x,pos.y,pos.z],"actual_displacement_m":pos.distance_to(PLACEMENT.START),"r26_actual_lateral":true})
 if not form_seen or form_changed or not lights_out:return
 if visible:form_out_time=0.
 else:form_out_time+=dt
 if not form_moving and form_out_time>1.42 and not visible and body.global_position.distance_to(pos)>1.20:
  form_moving=true;form_hold_logged=false
  record("r22_form_begins_unseen_change",{"actual_before":[pos.x,pos.y,pos.z],"unobserved_duration_s":form_out_time,"r26_actual_lateral":true})
 if form_moving:
  var next:=pos.move_toward(PLACEMENT.END,.24*dt)
  var candidate_visible:=form_visible_at(next)
  var player_too_close:=body.global_position.distance_to(next)<1.20
  var physical_clear:=actual_form_shape_clear(next)
  if visible or candidate_visible or player_too_close or not physical_clear:
   if not form_hold_logged:
    form_hold_logged=true
    record("r22_form_holds_while_observed",{"actual_position":[pos.x,pos.y,pos.z],"r26_visible_now":visible,"r26_candidate_visible":candidate_visible,"r26_player_too_close":player_too_close,"r26_actual_physical_shape_clear":physical_clear})
   return
  shadow_form.global_position=next;shadow_form.rotation.y=0.
  if next.distance_to(PLACEMENT.END)<.001:
   form_moving=false;form_changed=true
   record("r22_actual_unseen_form_changes_position",{"actual_after":[next.x,next.y,next.z],"actual_shift_m":next.distance_to(PLACEMENT.START),"visible_when_moved":false,"r26_actual_lateral":true})
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or art.actual_report.is_empty():return
 art.tick(self,dt)
 r26_trace_state={"base_actual":r25_trace_state.duplicate(true),"art_grade":art.grade,"actual_phone_tail_s":art.tail_remaining,"actual_phone_energy":phone_light.light_energy,"actual_phone_visible":phone_light.visible,"actual_corridor_bounce":art.corridor_bounce.light_energy,"actual_dining_bounce":art.dining_bounce.light_energy,"actual_form_yaw":shadow_form.rotation.y,"actual_physical_shape_query_enabled":true}
