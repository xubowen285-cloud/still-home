extends "../r80-bed-resume-budget/entry.gd"
## Independent R79 visual production candidate. Same real lamp, tray and stool;
## no scene-wide exposure, hand pose, source actor, controls or story changes.
const R79_FILE:="r80_first_night.cfg"
const R79_STOOL=preload("../r78-stool-lamp/art/stool_lamp.gd")
var r79_stool=R79_STOOL.new()
var r79_lamp_phase:="waiting"
var r79_lamp_move_frame:=-1
var r79_contact_optical:Dictionary={}
func _init()->void:
 super._init()
 r51_tx.target_filename=R79_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R79_FILE) or d.dir_exists(R79_FILE):return ""
 return safe.path_join("userdata").path_join(R79_FILE)
func begin_actual_dawn(restored_day:bool=false)->bool:
 var ok:=super.begin_actual_dawn(restored_day)
 if ok and r79_stool.moved:
  # At the true day ownership handoff the tested original positions return.
  # The inherited R52 light is inactive at day, not one warm flash on restoration.
  r79_stool.rollback();r52_atmos.set_enabled(false);r79_lamp_phase="restored_day"
  record("r79_actual_original_night_lamp_released_at_dawn",r79_stool.proof())
 return ok
func r79_try_lamp()->void:
 if r79_lamp_phase=="waiting":
  if not r53_art_ready or not r53_art.domestic_ready or not r52_atmos_ready or not r52_atmos.validated or not bedside_oil.active:return
  if not r79_stool.bind(self,r53_art,r52_atmos) or not r79_stool.relocate():
   r79_lamp_phase="refused";record("r79_actual_supported_stool_lamp_refused_retains_original",r79_stool.proof());return
  r79_lamp_phase="settling";r79_lamp_move_frame=Engine.get_physics_frames()
 elif r79_lamp_phase=="settling" and Engine.get_physics_frames()>=r79_lamp_move_frame+2:
  if r79_stool.validate_relocated():
   r79_lamp_phase="ready";record("r79_actual_supported_stool_lamp_installed",r79_stool.proof())
  else:
   r79_lamp_phase="refused";record("r79_actual_supported_stool_lamp_refused_retains_original",r79_stool.proof())
 elif r79_lamp_phase=="ready":r79_stool.tick(self)
func r79_contact_witness()->void:
 # Read only; the authored original contact itself still drives all consequences.
 if r79_lamp_phase!="ready" or not r79_contact_optical.is_empty() or not r50_branch.active():return
 var s=r50_branch.session
 if not s or not s.live.get("accepted",false) or not r47_hand.active or not body.is_on_floor():return
 var a:Vector3=s.live.actual_a;var b:Vector3=s.live.actual_b
 var p:Vector3=(a+b)*.5;var eye:=cam.global_position
 if cam.is_position_behind(p):return
 var size:=cam.get_viewport().get_visible_rect().size
 if size.x<2 or size.y<2:return
 var uv:=cam.unproject_position(p)/size
 if uv.x<.06 or uv.x>.94 or uv.y<.06 or uv.y>.94:return
 var world:=body.get_world_3d().direct_space_state
 var eye_hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(eye,p,1,[body.get_rid()]))
 if not eye_hit.is_empty() and Vector3(eye_hit.position).distance_to(p)>.02:return
 var wick:Vector3=bedside_oil.source.global_position
 var ex:Array[RID]=[body.get_rid(),bedside_oil.blocker.get_rid()]
 var light_hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(wick,p,1,ex))
 var lit_path:bool=light_hit.is_empty() or Vector3(light_hit.position).distance_to(p)<.02
 var normal_a:=Vector3.ZERO;var normal_b:=Vector3.ZERO
 for row in s.native.posed(s.p):
  if row.id==s.live.triangle_a:normal_a=row.n;break
 for row in s.native.posed(s.v):
  if row.id==s.live.triangle_b:normal_b=row.n;break
 r79_contact_optical={"actual_camera_eye":str(eye),"actual_camera_normalized_uv":uv,"actual_reachable_native_skin_point":str(p),"actual_signed_skin_gap_m":s.live.gap_m,"actual_camera_static_ray_clear":true,"actual_existing_low_wick":str(wick),"actual_real_low_wick_to_skin_ray_clear":lit_path,"actual_wick_to_contact_m":wick.distance_to(p),"actual_outward_triangle_normal_a":str(normal_a),"actual_outward_triangle_normal_b":str(normal_b),"actual_mesh_self_occlusion_not_claimed":true,"actual_free_camera_contact_in_view":true,"no_camera_lock_or_contact_change":true}
 record("r79_actual_player_can_glance_at_real_contact",r79_contact_optical)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or dawn_installed:return
 r79_try_lamp();r79_contact_witness()
func r79_integrated_proof()->Dictionary:
 return {"actual_lamp_phase":r79_lamp_phase,"actual_original_supported_lamp":r79_stool.proof(),"actual_real_contact_observed":r79_contact_optical.duplicate(true),"actual_budget":r80_resume_budget_proof()}